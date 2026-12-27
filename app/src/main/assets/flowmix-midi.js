/* FLOW Mix · Behringer FLOW 8 USB-MIDI bridge
 * Output-only. Routing is guarded by the documented FLOW 8 map.
 * No BLE control, MIDI feedback, meter readback or undocumented SysEx.
 */
(() => {
  'use strict';
  const CC={FADER:7,MUTE:5,SOLO:6,GAIN:8,LOWCUT:9,COMP:11,PAN:10,
    EQ:[1,2,3,4],SEND:{mon1:14,mon2:15,fx1:16,fx2:17},PHANTOM:12,
    FX_PARAM:1,LIMITER:8,BALANCE:10};
  const BUS={main:8,mon1:9,mon2:10,fx1:11,fx2:12};
  const FX={fx1:14,fx2:15},SNAPSHOT=16;
  let access=null,output=null,ui=null,phantomTimer=null,phantomPress=null,suppressPhantomClick=false;
  const bleLocalAt=new Map();

  const clamp=(v,a,b)=>Math.max(a,Math.min(b,v));
  const raw=(v,max=100)=>Math.round(clamp(Number(v)||0,0,max)*127/max);
  const setStatus=(msg)=>{
    const s=document.getElementById('usbMidiStatus');
    if(s)s.textContent=msg;
    const b=document.getElementById('usbMidiBtn');
    if(b){b.classList.toggle('connected',!!output||!!window.Flow8BLE?.connected);if(window.Flow8BLE?.connected)b.textContent='ᛒ Bluetooth LE conectado';}
  };
  const routeAllowed=(cc,ch)=>{
    if(!Number.isInteger(cc)||cc<0||cc>127||!Number.isInteger(ch)||ch<1||ch>16)return false;
    if(cc===CC.FADER)return ch>=1&&ch<=12;
    if(cc===CC.MUTE||cc===CC.SOLO)return ch>=1&&ch<=7;
    if(cc===CC.GAIN||cc===CC.LOWCUT||cc===CC.COMP)return ch>=1&&ch<=6;
    if(cc===CC.PAN)return ch>=1&&ch<=8;
    if(cc===CC.FX_PARAM)return ch===FX.fx1||ch===FX.fx2;
    if(CC.EQ.includes(cc))return ch>=1&&ch<=6;
    if(Object.values(CC.SEND).includes(cc))return ch>=1&&ch<=7;
    if(cc===CC.PHANTOM)return ch===1||ch===2;
    if(cc===CC.LIMITER)return ch>=8&&ch<=12;
    if(cc>=11&&cc<=19)return ch>=8&&ch<=10;
    if(cc===CC.BALANCE)return ch===BUS.main;
    return false;
  };
  const sendCC=(cc,value,ch)=>{
    if(!routeAllowed(cc,ch)){setStatus('Bloqueado: CC '+cc+' no permitido en canal MIDI '+ch);return false;}
    if(!Number.isFinite(Number(value))){setStatus('Valor MIDI no válido');return false;}
    if(window.Flow8BLE?.connected){bleLocalAt.set(ch+':'+cc,Date.now());const ok=window.Flow8BLE.sendCC(cc,value,ch);if(!ok)setStatus('BLE: parámetro sin mapeo; no se envió.');return ok;}
    if(!output){setStatus('Conecta la FLOW 8 por USB MIDI o Bluetooth LE');return false;}
    output.send([0xB0|(ch-1),cc,clamp(Math.round(value),0,127)]);
    return true;
  };
  const sendPC=(program,ch)=>{
    if(window.Flow8BLE?.connected){bleLocalAt.set(ch+':pc',Date.now());return window.Flow8BLE.sendPC(program,ch);}
    if(!output)return false;
    if(![FX.fx1,FX.fx2,SNAPSHOT].includes(ch)||!Number.isInteger(program)||program<1||program>16){
      setStatus('Cambio de programa bloqueado por destino no válido');return false;
    }
    output.send([0xC0|(ch-1),program-1]);return true;
  };
  const inputChannel=i=>Number.isInteger(i)&&i>=0&&i<=6?i+1:null;
  const sendInputFader=(i,value)=>{
    const ch=inputChannel(i);if(!ch)return;
    if(currentLayer==='main')sendCC(CC.FADER,raw(value),ch);
    else if(CC.SEND[currentLayer])sendCC(CC.SEND[currentLayer],raw(value),ch);
  };
  const sendMasterFader=(layer,value)=>{
    const ch=BUS[layer];if(ch)sendCC(CC.FADER,raw(value),ch);
  };
  const sendInputBool=(i,kind,on)=>{
    const ch=inputChannel(i);if(!ch)return;
    if(kind==='mute'||kind==='solo')sendCC(kind==='mute'?CC.MUTE:CC.SOLO,on?127:0,ch);
  };
  const sendGain=(i,value)=>{if(i>=0&&i<=5)sendCC(CC.GAIN,Math.round((clamp(Number(value),0,60)+20)/80*127),i+1);};
  const sendPan=(i,value)=>{if(i>=0&&i<=6)sendCC(CC.PAN,raw(Number(value)+50,100),i+1);};
  const sendLowCut=(i,on)=>{if(i>=0&&i<=5)sendCC(CC.LOWCUT,on?52:0,i+1);};
  const sendComp=(i,value)=>{if(i>=0&&i<=5)sendCC(CC.COMP,raw(value),i+1);};
  const sendEQ=(i,band,value)=>{if(i>=0&&i<=5&&band>=0&&band<4)sendCC(CC.EQ[band],Math.round((clamp(Number(value),-12,12)+15)/30*127),i+1);};
  const sendSend=(i,id,value)=>{const ch=inputChannel(i),cc=CC.SEND[id];if(ch&&cc)sendCC(cc,raw(value),ch);};
  const sendLimiter=(id,on)=>{setStatus('Limitador: la interfaz solo ofrece ON/OFF; FLOW 8 espera un umbral continuo. No se envió un valor inventado.');};
  const sendFXPreset=(id,index)=>{if(FX[id])sendPC(index+1,FX[id]);};
  // A local snapshot is not a hardware scene, but its supported mixer values can be
  // applied individually through the documented CC/PC map. Never recall phantom,
  // low-cut, limiter, routing, or undocumented parameters automatically.
  function syncChannelToHardware(i){
    const ch=channels?.[i];if(!ch||(!output&&!window.Flow8BLE?.connected))return;
    const midiCh=i+1;
    if(ch.levels){
      sendCC(CC.FADER,raw(ch.levels.main),midiCh);
      sendSend(i,'mon1',ch.levels.mon1);
      sendSend(i,'mon2',ch.levels.mon2);
      sendSend(i,'fx1',ch.levels.fx1);
      sendSend(i,'fx2',ch.levels.fx2);
    }
    sendInputBool(i,'mute',!!ch.mute);
    sendInputBool(i,'solo',!!ch.solo);
    sendPan(i,ch.pan);
    if(i<=5){
      sendGain(i,ch.gain);
      sendComp(i,ch.comp);
      sendLowCut(i,ch.lowCut);
      (ch.eq||[]).slice(0,4).forEach((v,band)=>sendEQ(i,band,v));
    }
  }
  function syncMastersToHardware(){
    if(!output&&!window.Flow8BLE?.connected)return;
    ['main','mon1','mon2','fx1','fx2'].forEach(id=>{
      const m=masters?.[id];if(m)sendMasterFader(id,m.level);
      if(m?.eq9&&['main','mon1','mon2'].includes(id))m.eq9.forEach((v,band)=>sendCC(11+band,Math.round((clamp(Number(v),-15,15)+15)/30*127),BUS[id]));
    });
    if(masters?.main)sendCC(CC.BALANCE,raw(Number(masters.main.balance)+50,100),BUS.main);
    const fxParam=document.getElementById('fx1Param');if(fxParam)sendCC(CC.FX_PARAM,raw(+fxParam.value),FX.fx1);
  }
  function syncSupportedStateToHardware(){
    if(!output&&!window.Flow8BLE?.connected)return;
    channels?.forEach((_,i)=>syncChannelToHardware(i));
    syncMastersToHardware();
    if(Number.isInteger(fx1Preset))sendFXPreset('fx1',fx1Preset);
    if(Number.isInteger(fx2Preset))sendFXPreset('fx2',fx2Preset);
    setStatus('Controles compatibles enviados a FLOW 8. Phantom y controles sin mapeo no se alteraron.');
  }

  const channelIndexFrom=(el)=>{
    const strip=el?.closest?.('.strip:not(.master)');
    return strip&&strip.dataset.channelIndex!==undefined?Number(strip.dataset.channelIndex):null;
  };

  function buildUI(){
    const head=document.querySelector('.headBtns');
    if(head&&!document.getElementById('usbMidiBtn')){
      const b=document.createElement('button');b.id='usbMidiBtn';b.className='btBtn';
      b.textContent='♫ USB MIDI';b.addEventListener('click',openMidi);
      head.insertBefore(b,head.firstChild);
    }
    const status=document.querySelector('.btStatus');
    if(status&&!document.getElementById('usbMidiStatus')){
      const s=document.createElement('span');s.id='usbMidiStatus';s.textContent='USB MIDI sin conectar';
      status.appendChild(document.createElement('br'));status.appendChild(s);
    }
    if(!document.getElementById('midiSheet')){
      const w=document.createElement('div');w.id='midiSheet';w.className='sheetWrap';
      w.innerHTML='<div class="sheet"><div class="sheetHead"><div><h2>♫ USB MIDI · FLOW 8</h2><div class="sub">Control por USB · solo salida MIDI</div></div><button class="iconBtn" id="midiClose">✕</button></div><div class="card"><p class="sub">Conecta la FLOW 8 por USB. BLE funciona en Chrome Android/Chromium por HTTPS; USB MIDI es alternativa.</p><label>Dispositivo MIDI de salida</label><select id="midiOutputSelect"></select><div class="row" style="margin-top:14px;flex-wrap:wrap"><button class="btn primary" id="midiRefresh">Buscar dispositivos</button><button class="btn primary" id="midiChoose">Conectar salida</button><button class="btn danger" id="midiDisconnect">Desconectar</button><button class="btn" id="midiSyncAll">Enviar mezcla de la app</button></div><p class="sub" id="midiHelp" style="margin-top:12px">No hay conexión MIDI.</p></div><h2 style="margin:16px 0 9px">Registro</h2><div class="log" id="midiLog">Listo para buscar dispositivos MIDI.</div><p class="sub" style="margin-top:11px">USB MIDI es unidireccional. Si BLE está conectado, los controles compatibles se envían por BLE; la decodificación completa del estado físico y medidores aún requiere validación.</p></div>';
      document.body.appendChild(w);
      w.addEventListener('click',e=>{if(e.target===w)w.classList.remove('open');});
      document.getElementById('midiClose').onclick=()=>w.classList.remove('open');
      document.getElementById('midiRefresh').onclick=refreshOutputs;
      document.getElementById('midiChoose').onclick=chooseOutput;
      document.getElementById('midiDisconnect').onclick=disconnect;
      document.getElementById('midiSyncAll').onclick=()=>{if(window.Flow8BLE?.connected||output)syncSupportedStateToHardware();else setStatus('Conecta FLOW 8 antes de enviar la mezcla.');};
    }
  }
  function log(msg){
    const el=document.getElementById('midiLog');if(!el)return;
    el.textContent+='\n['+new Date().toLocaleTimeString()+'] '+msg;el.scrollTop=el.scrollHeight;
  }
  async function openMidi(){
    buildUI();document.getElementById('midiSheet').classList.add('open');
    if(!navigator.requestMIDIAccess){setStatus('Web MIDI no disponible en este navegador');log('Usa Chrome o Edge en un equipo con soporte Web MIDI.');return;}
    if(!window.isSecureContext){setStatus('Requiere HTTPS o localhost');log('Abre la página por HTTPS o localhost.');return;}
    if(!access){
      try{
        access=await navigator.requestMIDIAccess({sysex:false});
        access.onstatechange=refreshOutputs;
        log('Permiso MIDI concedido.');await refreshOutputs();
      }catch(e){setStatus('No se pudo acceder a MIDI');log(e.name+' · '+e.message);return;}
    }else await refreshOutputs();
    const outputs=[...access.outputs.values()];
    const match=outputs.find(o=>/FLOW\s*8|BEHRINGER.*FLOW/i.test(o.name||''));
    if(match){selectOutput(match.id);log('Salida FLOW 8 seleccionada automáticamente: '+match.name);}
    else if(outputs.length){log('Elige manualmente la salida MIDI correspondiente a FLOW 8.');}
    else{setStatus('No se detectó salida MIDI USB');log('Conecta la FLOW 8 por USB y pulsa Buscar dispositivos.');}
  }
  async function refreshOutputs(){
    const sel=document.getElementById('midiOutputSelect');if(!sel)return;
    if(!access){try{access=await navigator.requestMIDIAccess({sysex:false});access.onstatechange=refreshOutputs;}catch(e){log('MIDI: '+e.message);return;}}
    const keep=output?.id;sel.innerHTML='';
    [...access.outputs.values()].forEach(o=>{const op=document.createElement('option');op.value=o.id;op.textContent=o.name||'MIDI Output';sel.appendChild(op);});
    if(keep&&[...sel.options].some(o=>o.value===keep))sel.value=keep;
    const help=document.getElementById('midiHelp');
    if(help)help.textContent=sel.options.length?sel.options.length+' salida(s) MIDI disponibles. Selecciona FLOW 8.':'No se detectaron salidas MIDI.';
    log('Salidas disponibles: '+sel.options.length);
  }
  function chooseOutput(){
    const id=document.getElementById('midiOutputSelect')?.value;
    if(!id){log('No hay una salida seleccionada.');return;}
    selectOutput(id);
  }
  function selectOutput(id){
    output=access?.outputs.get(id)||null;
    if(output){setStatus('USB MIDI conectado: '+output.name);log('Salida activa: '+output.name);document.getElementById('midiHelp').textContent='Conectado. Los controles compatibles enviarán MIDI.';}
    else setStatus('Salida MIDI desconectada');
  }
  function disconnect(){
    output=null;setStatus('USB MIDI desconectado');
    const h=document.getElementById('midiHelp');if(h)h.textContent='Desconectado.';
    log('Salida MIDI desconectada.'); 
  }

  // EQ editor rebuilds its controls on every input; capture the band before that DOM replacement.
  document.addEventListener('input',e=>{
    const el=e.target;
    if(!el.closest?.('#eqControls .control input'))return;
    const i=Number(document.getElementById('editPhantom')?.dataset.channelIndex);
    const band=[...document.querySelectorAll('#eqControls .control')].indexOf(el.closest('.control'));
    setTimeout(()=>sendEQ(i,band,channels[i]?.eq?.[band]),0);
  },true);

  // Range controls: target handlers in FLOW Mix update app state before this listener runs.
  document.addEventListener('input',e=>{
    const el=e.target;if(!(el instanceof HTMLInputElement))return;
    const id=el.id;
    let m=id.match(/^fader(\d+)$/);
    if(m){sendInputFader(+m[1],+el.value);return;}
    if(id==='editGain'){const i=Number(document.getElementById('editPhantom')?.dataset.channelIndex);sendGain(i,+el.value);sendInputFader(i,channels[i]?.levels[currentLayer]??0);return;}
    if(id==='editPan'){const i=Number(document.getElementById('editPhantom')?.dataset.channelIndex);sendPan(i,+el.value);return;}
    if(id==='editComp'){const i=Number(document.getElementById('editPhantom')?.dataset.channelIndex);sendComp(i,+el.value);return;}
    if(id==='mLevel'){sendMasterFader(document.getElementById('masterTitle')?.textContent?.includes('MON 1')?'mon1':document.getElementById('masterTitle')?.textContent?.includes('MON 2')?'mon2':document.getElementById('masterTitle')?.textContent?.includes('FX 1')?'fx1':document.getElementById('masterTitle')?.textContent?.includes('FX 2')?'fx2':'main',+el.value);return;}
    if(id==='mBalance'){
      const title=document.getElementById('masterTitle')?.textContent||'';
      if(title.includes('MAIN'))sendCC(CC.BALANCE,raw(+el.value+50),BUS.main);
      else setStatus('Balance MIDI solo disponible para MAIN OUT');return;
    }
    if(id==='fx1Param'){sendCC(CC.FX_PARAM,raw(+el.value),FX.fx1);return;}
    if(id==='tempo'){if(window.Flow8BLE?.connected)window.Flow8BLE.setTempo(+el.value);else setStatus('El tempo del hardware requiere Bluetooth LE conectado.');return;}
    if(el.dataset.send){const i=Number(document.getElementById('editPhantom')?.dataset.channelIndex),layer=el.dataset.send;if(layer==='main'){const ch=inputChannel(i);if(ch)sendCC(CC.FADER,raw(+el.value),ch);}else sendSend(i,layer,+el.value);return;}
    if(el.dataset.fxsend){const row=el.closest('#fxChannelSends .card');const idx=[...document.querySelectorAll('#fxChannelSends .card')].indexOf(row);if(idx>=0)sendSend(idx,el.dataset.fxsend,+el.value);return;}
    if(el.closest('#eqControls')){
      const i=Number(document.getElementById('editPhantom')?.dataset.channelIndex);
      const controls=[...document.querySelectorAll('#eqControls .control')],band=controls.indexOf(el.closest('.control'));
      sendEQ(i,band,+el.value);return;
    }
    if(el.closest('#mEqControls')){const title=document.getElementById('masterTitle')?.textContent||'';const id=title.includes('MON 1')?'mon1':title.includes('MON 2')?'mon2':'main';const band=[...document.querySelectorAll('#mEqControls input')].indexOf(el);if(band>=0&&band<9){const v=Math.round((clamp(Number(el.value),-15,15)+15)/30*127);sendCC(11+band,v,BUS[id]);}}
    if(el.closest('.strip.master .fader'))sendMasterFader(currentLayer,+el.value);
  });

  // Capture the identity before click handlers rebuild the corresponding DOM.
  document.addEventListener('click',e=>{
    const t=e.target;
    const stripMute=t.closest?.('.msBtns button');
    if(stripMute){
      const i=channelIndexFrom(stripMute),kind=[...stripMute.parentElement.children].indexOf(stripMute)===0?'mute':'solo';
      if(i!==null)setTimeout(()=>sendInputBool(i,kind,channels[i]?.[kind]),0);
      return;
    }
    if(t.id==='editMute'||t.id==='editSolo'){
      const i=Number(t.dataset.channelIndex),kind=t.id==='editMute'?'mute':'solo';
      setTimeout(()=>sendInputBool(i,kind,channels[i]?.[kind]),0);return;
    }
    if(t.id==='editLowCut'){
      const i=Number(t.dataset.channelIndex);setTimeout(()=>sendLowCut(i,channels[i]?.lowCut),0);return;
    }
    if(t.id==='mLimiter'){
      const title=document.getElementById('masterTitle')?.textContent||'';
      const layer=title.includes('MON 1')?'mon1':title.includes('MON 2')?'mon2':title.includes('FX 1')?'fx1':title.includes('FX 2')?'fx2':'main';
      setTimeout(()=>sendLimiter(layer,masters[layer]?.limiter),0);return;
    }
    const fxList=t.closest?.('#fx1List button, #fx2List button');
    if(fxList){const list=fxList.parentElement,id=list.id==='fx1List'?'fx1':'fx2',index=[...list.children].indexOf(fxList);setTimeout(()=>sendFXPreset(id,index),0);return;}
    if(t.closest?.('#fx1List,#fx2List')===null&&t.textContent?.trim()==='TAP TEMPO'){
      if(window.Flow8BLE?.connected)window.Flow8BLE.setTempo(Number(document.getElementById('tempo')?.value)||120);else if(output){const ch=SNAPSHOT-1;output.send([0x90|ch,60,100]);setTimeout(()=>output?.send([0x80|ch,60,0]),120);}
      return;
    }
    const snap=t.closest?.('.snapshot .primary');
    if(snap){const card=snap.closest('.snapshot'),index=[...card.parentElement.children].filter(x=>x.classList.contains('snapshot')).indexOf(card);if(index>=0){if(window.Flow8BLE?.connected)window.Flow8BLE.loadSnapshot(index);else setTimeout(syncSupportedStateToHardware,80);setStatus(window.Flow8BLE?.connected?'Snapshot enviado a FLOW 8 por BLE.':'Snapshot local cargado; aplicando solo controles MIDI compatibles.');}return;}
    const masterMute=t.id==='masterMute'||t.id==='mMute';
    if(masterMute)setStatus('Mute de bus no tiene un mensaje MIDI documentado en este mapa.');
  },true);

  // FX Mute is a local preview control; no verified hardware bus-mute CC exists.
  document.addEventListener('click',e=>{
    if(e.target.closest?.('#fxMuteBtn')){if(window.Flow8BLE?.connected){setTimeout(()=>window.Flow8BLE.setFxMute(!!document.getElementById('fxMuteBtn')?.classList.contains('on')),0);setStatus('FX Mute enviado por BLE.');}else setStatus('FX Mute local; conecta por BLE para controlar los retornos FX.');}
  },true);

  // Stage double-click mute is also an input mute command.
  document.addEventListener('dblclick',e=>{
    const item=e.target.closest?.('.stageItem');if(!item)return;
    const idx=item.dataset.channelIndex;if(idx!==undefined)setTimeout(()=>sendInputBool(Number(idx),'mute',channels[Number(idx)]?.mute),0);
  },true);

  // Phantom power: activate only after a deliberate 2-second hold; tap deactivates.
  function phantomButton(t){return t?.closest?.('#editPhantom,#phantom1,#phantom2')||null;}
  document.addEventListener('pointerdown',e=>{
    const b=phantomButton(e.target);if(!b)return;
    const i=b.id==='phantom1'?0:b.id==='phantom2'?1:Number(b.dataset.channelIndex);
    if(!Number.isInteger(i)||i<0||i>1||channels[i]?.phantom)return;
    clearTimeout(phantomTimer);phantomPress={button:b,index:i,activated:false};
    phantomTimer=setTimeout(()=>{
      channels[i].phantom=true;phantomPress.activated=true;sendCC(CC.PHANTOM,127,i+1);
      if(b.id==='editPhantom'){b.classList.add('on');b.textContent='ON';}
      else syncPhantom();
      setStatus('48 V activado en MIC '+(i+1)+' · confirma en la mezcladora');
      suppressPhantomClick=true;setTimeout(()=>suppressPhantomClick=false,800);
    },2000);
  },true);
  document.addEventListener('pointerup',()=>{
    if(!phantomPress)return;
    clearTimeout(phantomTimer);
    if(!phantomPress.activated){suppressPhantomClick=true;setTimeout(()=>suppressPhantomClick=false,800);if(!channels[phantomPress.index]?.phantom)toast('Mantén pulsado 2 segundos para activar 48 V.');}
    phantomPress=null;
  },true);
  document.addEventListener('pointercancel',()=>{clearTimeout(phantomTimer);phantomPress=null;suppressPhantomClick=true;setTimeout(()=>suppressPhantomClick=false,800);},true);
  document.addEventListener('click',e=>{
    const b=phantomButton(e.target);if(!b)return;
    if(suppressPhantomClick){e.preventDefault();e.stopImmediatePropagation();suppressPhantomClick=false;return;}
    const i=b.id==='phantom1'?0:b.id==='phantom2'?1:Number(b.dataset.channelIndex);
    if(!Number.isInteger(i)||i<0||i>1)return;
    // The editor button has no inline handler: a normal tap while 48 V is active
    // must explicitly turn it off. Top-menu buttons keep their original toggle.
    if(b.id==='editPhantom'&&channels[i]?.phantom){
      channels[i].phantom=false;b.classList.remove('on');b.textContent='OFF';syncPhantom();
      sendCC(CC.PHANTOM,0,i+1);setStatus('48 V desactivado en MIC '+(i+1));return;
    }
    setTimeout(()=>sendCC(CC.PHANTOM,channels[i]?.phantom?127:0,i+1),0);
  },true);

  // Gain/pan knobs are pointer-driven rather than range inputs.
  document.addEventListener('pointerup',e=>{
    const knob=e.target.closest?.('.knob');if(!knob)return;
    const gain=knob.id.match(/^gainKnob(\d+)$/);
    if(gain){const i=+gain[1];sendGain(i,channels[i]?.gain);sendInputFader(i,channels[i]?.levels[currentLayer]??0);return;}
    const strip=knob.closest('.strip:not(.master)');
    if(strip&&strip.dataset.channelIndex!==undefined){
      const i=Number(strip.dataset.channelIndex);
      if(knob.parentElement?.textContent?.includes('PAN'))sendPan(i,channels[i]?.pan);
    }
    if(knob.id==='masterKnob'&&currentLayer==='main')sendCC(CC.BALANCE,raw(masters.main.balance+50),BUS.main);
  });

  // The current EQ/FX labels include demo-only controls; never fabricate hardware data.
  document.addEventListener('click',e=>{
    if(e.target.closest?.('#masterEqBtn')||e.target.closest?.('#eqReset'))setStatus('EQ gráfico de salida no está mapeado a MIDI en el motor original.');
  },true);

  // Assisted Setup changes local channel state; transmit only its documented subset.
  if(typeof window.wizardApply==='function'){
    const originalWizardApply=window.wizardApply;
    window.wizardApply=function(){originalWizardApply();setTimeout(syncSupportedStateToHardware,80);};
  }


  function applyBlePairs(pairs,fromDump){
    let changed=false;
    for(const [key,v0] of pairs){
      if(Date.now()-(bleLocalAt.get(key)||0)<650)continue;
      const [cs,ccs]=key.split(':'),ch=Number(cs),cc=ccs==='pc'?'pc':Number(ccs),v=Number(v0);
      if(cs==='routing'){const routeId=Number(ccs),el=document.getElementById(routeId===9?'source56':'source78');if(el)el.value=v?'usb':'line';changed=true;continue;}
      if(ch>=1&&ch<=7){const c=channels[ch-1];if(!c)continue;
        if(cc===7){c.levels.main=v/127*100;changed=true;}
        else if([14,15,16,17].includes(cc)){c.levels[({14:'mon1',15:'mon2',16:'fx1',17:'fx2'})[cc]]=v/127*100;changed=true;}
        else if(cc===5){c.mute=v>0;changed=true;}
        else if(cc===6){c.solo=v>0;changed=true;}
        else if(cc===10){c.pan=clamp(v/127*100-50,-50,50);changed=true;}
        else if(cc===8){c.gain=clamp(v/127*80-20,0,60);changed=true;}
        else if(cc===9){c.lowCut=v>0;c.lowCutValue=v;changed=true;}
        else if(cc===11){c.comp=v/127*100;changed=true;}
        else if(cc>=1&&cc<=4){c.eq[cc-1]=clamp(v/127*30-15,-12,12);changed=true;}
        else if(cc===12){c.phantom=v>0;changed=true;}
      }else{
        const id=({8:'main',9:'mon1',10:'mon2',11:'fx1',12:'fx2'})[ch];
        if(id&&cc===7){masters[id].level=v/127*100;changed=true;}
        else if(ch===8&&cc===10){masters.main.balance=clamp(v/127*100-50,-50,50);changed=true;}
        else if(id&&cc===8){masters[id].limiter=v>0;changed=true;}
        else if(id&&cc>=11&&cc<=19){masters[id].eq9[cc-11]=clamp(v/127*30-15,-15,15);changed=true;}
        else if((ch===14||ch===15)&&cc===1){window['fx'+(ch===14?1:2)+'ParamValue']=v/127*100;const el=document.getElementById(ch===14?'fx1Param':'fx2Param');if(el)el.value=v/127*100;const label=document.getElementById(ch===14?'fx1ParamVal':'fx2ParamVal');if(label)label.textContent=Math.round(v/127*100)+'%';changed=true;}
        else if((ch===14||ch===15)&&cc===2){window['fx'+(ch===14?1:2)+'Param2Value']=v>0;changed=true;}
        else if((ch===14||ch===15)&&cc==='pc'){if(ch===14)fx1Preset=Math.max(0,v-1);else fx2Preset=Math.max(0,v-1);changed=true;}
        else if(ch===16&&cc===1){const b=document.getElementById('fxMuteBtn');if(b)b.classList.toggle('on',v>0);changed=true;}
      }
    }
    if(changed){
      if(typeof renderMixer==='function')renderMixer();
      if(typeof renderStage==='function'&&document.getElementById('view-stage')?.classList.contains('active'))renderStage();
      if(typeof renderFxChannelSends==='function'&&document.getElementById('view-fx')?.classList.contains('active'))renderFxChannelSends();
      const ci=document.getElementById('editPhantom')?.dataset.channelIndex;
      if(ci!==undefined&&ci!==null&&document.getElementById('channelSheet')?.classList.contains('open')&&typeof openChannel==='function')openChannel(Number(ci));
      const title=document.getElementById('masterTitle')?.textContent||'';
      if(document.getElementById('masterSheet')?.classList.contains('open')&&typeof openMaster==='function'){
        const id=title.includes('MON 1')?'mon1':title.includes('MON 2')?'mon2':title.includes('FX 1')?'fx1':title.includes('FX 2')?'fx2':'main';openMaster(id);
      }
      if(fromDump)setStatus('Sincronización BLE recibida desde la mezcladora.');
    }
  }
  window.Flow8BLE?.onParams?.(applyBlePairs);
  window.addEventListener('flow8:meters',e=>{window.flow8MeterData=e.detail;});
  window.addEventListener('flow8:snapshots',e=>{window.flow8SnapshotNames=e.detail;});

  buildUI();
  document.addEventListener('DOMContentLoaded',buildUI);
  setStatus('USB MIDI sin conectar');
})();