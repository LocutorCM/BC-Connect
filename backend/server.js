import http from "node:http";
import { WebSocketServer } from "ws";
import { randomBytes, timingSafeEqual } from "node:crypto";
import { mkdir, readFile, rename, writeFile } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = path.dirname(fileURLToPath(import.meta.url));
const DATA = process.env.BC_DATA_DIR || path.join(ROOT, "data");
const PORT = Number(process.env.PORT || 8787);
const MAX_BODY = 12 * 1024 * 1024;
const MAX_MEDIA = 25 * 1024 * 1024;
const PHONE = /^\+[1-9]\d{7,14}$/;
const clients = new Map();
let db = { users: {}, messages: [], media: {} };
let writeQueue = Promise.resolve();

async function load() {
  await mkdir(path.join(DATA, "media"), { recursive: true });
  try { db = JSON.parse(await readFile(path.join(DATA, "db.json"), "utf8")); }
  catch { await persist(); }
}
function persist() {
  writeQueue = writeQueue.then(async () => {
    const tmp = path.join(DATA, "db.tmp");
    await writeFile(tmp, JSON.stringify(db), { mode: 0o600 });
    await rename(tmp, path.join(DATA, "db.json"));
  });
  return writeQueue;
}
function json(res, status, value) {
  res.writeHead(status, { "content-type":"application/json; charset=utf-8", "cache-control":"no-store", "access-control-allow-origin":"*" });
  res.end(JSON.stringify(value));
}
async function body(req, limit = MAX_BODY) {
  const chunks=[]; let size=0;
  for await (const chunk of req) { size += chunk.length; if (size > limit) throw Object.assign(new Error("Cuerpo demasiado grande"), {status:413}); chunks.push(chunk); }
  return Buffer.concat(chunks);
}
function auth(req) {
  const token = (req.headers.authorization || "").replace(/^Bearer\s+/i, "");
  if (!token) return null;
  return Object.values(db.users).find(u => safeEqual(u.token, token)) || null;
}
function safeEqual(a,b) {
  if (typeof a !== "string" || typeof b !== "string") return false;
  const x=Buffer.from(a), y=Buffer.from(b);
  return x.length===y.length && timingSafeEqual(x,y);
}
function cleanMessage(m) { return {id:m.id,from:m.from,to:m.to,type:m.type,text:m.text||"",mediaId:m.mediaId||null,createdAt:m.createdAt}; }
function notify(number, payload) {
  for (const ws of clients.get(number) || []) if (ws.readyState===1) ws.send(JSON.stringify(payload));
}
function route(req,res) { return handle(req,res).catch(e=>json(res,e.status||500,{error:e.message||"Error interno"})); }
async function handle(req,res) {
  const url=new URL(req.url,"http://localhost");
  if (req.method==="OPTIONS") { res.writeHead(204,{"access-control-allow-origin":"*","access-control-allow-methods":"GET,POST,OPTIONS","access-control-allow-headers":"content-type,authorization"}); return res.end(); }
  if (req.method==="GET" && url.pathname==="/health") return json(res,200,{ok:true,service:"BC Connect",version:1});
  if (req.method==="POST" && url.pathname==="/v1/register") {
    const data=JSON.parse((await body(req,4096)).toString("utf8"));
    const phone=String(data.phone||"").trim();
    if (!PHONE.test(phone)) return json(res,400,{error:"Usa formato internacional, por ejemplo +526461234567"});
    const deviceId=String(data.deviceId||"");
    if (!/^[a-f0-9-]{20,80}$/i.test(deviceId)) return json(res,400,{error:"Identificador de dispositivo no válido"});
    let user=db.users[phone];
    if (user && user.deviceId!==deviceId) return json(res,409,{error:"Ese número ya está registrado en otro dispositivo. Sin verificación no se puede recuperar ni reclamar de forma segura."});
    if (!user) user=db.users[phone]={phone,deviceId,token:randomBytes(32).toString("hex"),createdAt:Date.now(),contacts:[]};
    await persist();
    return json(res,200,{phone:user.phone,token:user.token,contacts:user.contacts});
  }
  const user=auth(req);
  if (!user) return json(res,401,{error:"Registra este dispositivo primero"});
  if (req.method==="GET" && url.pathname==="/v1/me") return json(res,200,{phone:user.phone,contacts:user.contacts});
  if (req.method==="POST" && url.pathname==="/v1/contacts") {
    const data=JSON.parse((await body(req,4096)).toString("utf8"));
    const phone=String(data.phone||"").trim();
    if (!PHONE.test(phone) || phone===user.phone) return json(res,400,{error:"Número no válido"});
    if (!db.users[phone]) return json(res,404,{error:"Ese número todavía no está registrado en BC Connect"});
    if (!user.contacts.includes(phone)) user.contacts.push(phone);
    await persist(); return json(res,200,{contacts:user.contacts});
  }
  if (req.method==="GET" && url.pathname==="/v1/contacts") return json(res,200,{contacts:user.contacts.map(phone=>({phone,registered:!!db.users[phone]}))});
  if (req.method==="GET" && url.pathname==="/v1/messages") {
    const peer=url.searchParams.get("with");
    if (!user.contacts.includes(peer)) return json(res,403,{error:"Agrega el contacto primero"});
    return json(res,200,{messages:db.messages.filter(m=>(m.from===user.phone&&m.to===peer)||(m.from===peer&&m.to===user.phone)).slice(-300).map(cleanMessage)});
  }
  if (req.method==="POST" && url.pathname==="/v1/messages") {
    const data=JSON.parse((await body(req)).toString("utf8"));
    const to=String(data.to||"");
    if (!user.contacts.includes(to) || !db.users[to]) return json(res,403,{error:"El destinatario debe estar registrado y agregado como contacto"});
    const type=["text","image","video","audio"].includes(data.type)?data.type:"text";
    const text=String(data.text||"").slice(0,8000);
    if (type==="text" && !text.trim()) return json(res,400,{error:"Mensaje vacío"});
    if (type!=="text" && (!data.mediaId || !db.media[data.mediaId] || db.media[data.mediaId].owner!==user.phone)) return json(res,400,{error:"Adjunto no válido"});
    const msg={id:randomBytes(12).toString("hex"),from:user.phone,to,type,text,mediaId:data.mediaId||null,createdAt:Date.now()};
    db.messages.push(msg); if(db.messages.length>10000) db.messages=db.messages.slice(-10000);
    await persist(); notify(to,{kind:"message",message:cleanMessage(msg)});
    return json(res,201,{message:cleanMessage(msg)});
  }
  if (req.method==="POST" && url.pathname==="/v1/media") {
    const contentType=String(req.headers["content-type"]||"application/octet-stream").slice(0,100);
    const allowed=["image/jpeg","image/png","image/webp","video/mp4","audio/mp4","audio/mpeg","audio/ogg","audio/webm","audio/aac","audio/wav"];
    if (!allowed.includes(contentType)) return json(res,415,{error:"Formato no permitido"});
    const bytes=await body(req,MAX_MEDIA);
    if (!bytes.length) return json(res,400,{error:"Archivo vacío"});
    const id=randomBytes(16).toString("hex");
    await writeFile(path.join(DATA,"media",id),bytes,{mode:0o600});
    db.media[id]={owner:user.phone,contentType,size:bytes.length,createdAt:Date.now()};
    await persist(); return json(res,201,{mediaId:id,size:bytes.length});
  }
  const mediaMatch=url.pathname.match(/^\/v1\/media\/([a-f0-9]{32})$/);
  if (req.method==="GET" && mediaMatch) {
    const meta=db.media[mediaMatch[1]];
    if(!meta) return json(res,404,{error:"Archivo no encontrado"});
    const allowed=db.messages.some(m=>m.mediaId===mediaMatch[1]&&(m.from===user.phone||m.to===user.phone));
    if(meta.owner!==user.phone&&!allowed) return json(res,403,{error:"Sin acceso"});
    const bytes=await readFile(path.join(DATA,"media",mediaMatch[1]));
    res.writeHead(200,{"content-type":meta.contentType,"content-length":bytes.length,"cache-control":"private, max-age=3600","x-content-type-options":"nosniff"});
    return res.end(bytes);
  }
  return json(res,404,{error:"Ruta no encontrada"});
}
const server=http.createServer(route);
const wss=new WebSocketServer({noServer:true,maxPayload:64*1024});
server.on("upgrade",(req,socket,head)=>{
  const url=new URL(req.url,"http://localhost");
  if(url.pathname!=="/v1/socket"){socket.destroy();return;}
  const token=url.searchParams.get("token");
  const user=Object.values(db.users).find(u=>safeEqual(u.token,token));
  if(!user){socket.destroy();return;}
  wss.handleUpgrade(req,socket,head,ws=>wss.emit("connection",ws,user));
});
wss.on("connection",(ws,user)=>{
  if(!clients.has(user.phone))clients.set(user.phone,new Set());
  clients.get(user.phone).add(ws);
  ws.send(JSON.stringify({kind:"ready",phone:user.phone}));
  ws.on("message",raw=>{
    try {
      const data=JSON.parse(raw.toString());
      if(!["call-offer","call-answer","ice-candidate","call-end","call-reject"].includes(data.kind)) return;
      const to=String(data.to||"");
      if(!user.contacts.includes(to)||!db.users[to]) return ws.send(JSON.stringify({kind:"error",message:"Destinatario no disponible o no agregado"}));
      notify(to,{...data,from:user.phone});
    } catch { ws.send(JSON.stringify({kind:"error",message:"Señal no válida"})); }
  });
  ws.on("close",()=>{clients.get(user.phone)?.delete(ws);if(!clients.get(user.phone)?.size)clients.delete(user.phone);});
});
await load();
server.listen(PORT,"0.0.0.0",()=>console.log(`BC Connect server listening on :${PORT}`));
