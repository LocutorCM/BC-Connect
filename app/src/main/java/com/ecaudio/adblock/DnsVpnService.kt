package com.ecaudio.adblock

import android.app.*
import android.content.Intent
import android.net.ConnectivityManager
import android.net.VpnService
import android.os.Build
import android.os.ParcelFileDescriptor
import java.io.FileInputStream
import java.io.FileOutputStream
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetAddress
import java.util.Locale
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread

class DnsVpnService : VpnService() {
 companion object {
  const val PREFS="ec_adblock_settings"; const val KEY_ENABLED="enabled"; const val KEY_BLOCKED="blocked"; const val KEY_TOTAL="total"
  const val ACTION_START="com.ecaudio.adblock.START"; const val ACTION_STOP="com.ecaudio.adblock.STOP"
  @Volatile var isRunning=false
 }
 private var tunnel:ParcelFileDescriptor?=null
 private val alive=AtomicBoolean(false)
 private var worker:Thread?=null
 private val prefs by lazy { getSharedPreferences(PREFS,MODE_PRIVATE) }
 @Volatile private var consecutiveDnsFailures=0
 @Volatile private var stopping=false
 private val blockedDomains: Set<String> by lazy {
  val result=HashSet<String>(100000)
  result.addAll(BUILTIN_BLOCKED)
  try {
   assets.open("hosts.txt").bufferedReader().useLines { lines ->
    lines.forEach { raw ->
     val line=raw.substringBefore('#').trim()
     if(line.isNotEmpty()) {
      val parts=line.split(Regex("\\s+"))
      if(parts.size>=2 && (parts[0]=="0.0.0.0" || parts[0]=="127.0.0.1" || parts[0]=="::")) {
       parts.drop(1).forEach { host ->
        val d=host.trim().trimEnd('.').lowercase(Locale.ROOT)
        if(d.contains('.') && d!="localhost" && !d.endsWith(".localhost") && !d.endsWith(".local")) result.add(d)
       }
      }
     }
    }
   }
  } catch(_:Exception) {}
  result
 }
 override fun onStartCommand(intent:Intent?,flags:Int,startId:Int):Int {
  if(intent?.action==ACTION_STOP){prefs.edit().putBoolean(KEY_ENABLED,false).apply();stopTunnel();stopForeground(STOP_FOREGROUND_REMOVE);stopSelf();return START_NOT_STICKY}
  startForeground(71,makeNotification()); if(!alive.get())establishTunnel(); return START_STICKY
 }
 private fun makeNotification():Notification {
  val channel="ec_adblock_protection"
  if(Build.VERSION.SDK_INT>=26)getSystemService(NotificationManager::class.java).createNotificationChannel(NotificationChannel(channel,"EC AdBlock",NotificationManager.IMPORTANCE_LOW))
  val open=PendingIntent.getActivity(this,1,Intent(this,MainActivity::class.java),PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
  val stop=PendingIntent.getService(this,2,Intent(this,DnsVpnService::class.java).setAction(ACTION_STOP),PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
  val b=if(Build.VERSION.SDK_INT>=26)Notification.Builder(this,channel) else Notification.Builder(this)
  return b.setSmallIcon(android.R.drawable.ic_lock_lock).setContentTitle("EC AdBlock está activo").setContentText("Filtro DNS local · salida segura si falla DNS").setContentIntent(open).setOngoing(true).addAction(android.R.drawable.ic_media_pause,"Pausar",stop).build()
 }
 private fun establishTunnel(){
  try {
   tunnel=Builder().setSession("EC AdBlock · DNS local").setMtu(1500).addAddress("10.111.0.1",32).addDnsServer("10.111.0.2").addRoute("10.111.0.2",32).establish()
   val fd=tunnel?:throw IllegalStateException("No se pudo crear VPN")
   alive.set(true);stopping=false;consecutiveDnsFailures=0;isRunning=true
   worker=thread(name="EC-AdBlock-DNS",priority=Thread.NORM_PRIORITY) {
    val input=FileInputStream(fd.fileDescriptor);val output=FileOutputStream(fd.fileDescriptor);val buf=ByteArray(32767)
    try {
     while(alive.get()) {
      val n=input.read(buf)
      if(n>0) {
       val reply=handlePacket(buf.copyOf(n))
       if(reply!=null&&alive.get()) synchronized(output){output.write(reply)}
      }
     }
    } catch(_:Exception) {
     if(alive.get()) failOpen()
    } finally { try{input.close()}catch(_:Exception){};try{output.close()}catch(_:Exception){} }
   }
  } catch(_:Exception) { failOpen() }
 }
 private fun handlePacket(p:ByteArray):ByteArray? {
  if(p.size<28||(p[0].toInt() ushr 4 and 15)!=4)return null
  val ihl=(p[0].toInt() and 15)*4
  if(ihl<20||p.size<ihl+8||(p[9].toInt() and 255)!=17)return null
  if(u16(p,ihl+2)!=53)return null
  val len=u16(p,ihl+4)-8;if(len<12||p.size<ihl+8+len)return null
  val dns=p.copyOfRange(ihl+8,ihl+8+len)
  prefs.edit().putLong(KEY_TOTAL,prefs.getLong(KEY_TOTAL,0)+1).apply()
  val domain=readName(dns)?.lowercase(Locale.ROOT)?:return packetReply(p,errorDns(dns,1))
  val blocked=isBlockedDomain(domain)
  if(blocked) {
   prefs.edit().putLong(KEY_BLOCKED,prefs.getLong(KEY_BLOCKED,0)+1).apply()
   consecutiveDnsFailures=0
   return packetReply(p,errorDns(dns,3))
  }
  val response=forward(dns)
  if(response==null) {
   consecutiveDnsFailures++
   // Do not trap the phone behind a broken DNS tunnel. Closing the VPN restores
   // Android's normal resolver and lets apps retry without the filter.
   if(consecutiveDnsFailures>=1) failOpen()
   return null
  }
  consecutiveDnsFailures=0
  return packetReply(p,response)
 }
 private fun isBlockedDomain(domain:String):Boolean {
  var candidate=domain
  while(true) {
   if(blockedDomains.contains(candidate))return true
   val dot=candidate.indexOf('.')
   if(dot<0)return false
   candidate=candidate.substring(dot+1)
  }
 }
 private fun dnsServers():List<String> {
  val found=LinkedHashSet<String>()
  try {
   val cm=getSystemService(ConnectivityManager::class.java)
   val network=cm.activeNetwork
   val lp=if(network!=null)cm.getLinkProperties(network) else null
   lp?.dnsServers?.forEach { if(it is java.net.Inet4Address) found.add(it.hostAddress ?: "") }
  } catch(_:Exception) {}
  found.addAll(listOf("1.1.1.1","8.8.8.8","9.9.9.9"))
  return found.filter{it.isNotBlank()}
 }
 private fun forward(query:ByteArray):ByteArray? {
  for(server in dnsServers()) {
   var s:DatagramSocket?=null
   try {
    s=DatagramSocket()
    if(!protect(s))continue
    s.soTimeout=2200
    val addr=InetAddress.getByName(server)
    s.send(DatagramPacket(query,query.size,addr,53))
    val b=ByteArray(4096);val dp=DatagramPacket(b,b.size);s.receive(dp)
    if(dp.length>=12) return dp.data.copyOf(dp.length)
   } catch(_:Exception) {} finally {s?.close()}
  }
  return null
 }
 private fun failOpen() {
  if(!stopping) {
   stopping=true;alive.set(false);isRunning=false
   prefs.edit().putBoolean(KEY_ENABLED,false).apply()
   try{tunnel?.close()}catch(_:Exception){}
   tunnel=null
   try{stopForeground(STOP_FOREGROUND_REMOVE)}catch(_:Exception){}
   stopSelf()
  }
 }
 private fun packetReply(req:ByteArray,dns:ByteArray):ByteArray {
  val h=(req[0].toInt() and 15)*4;val udp=8+dns.size;val out=ByteArray(20+udp)
  out[0]=0x45;put16(out,2,out.size);put16(out,4,0xECAD);put16(out,6,0x4000);out[8]=64;out[9]=17
  System.arraycopy(req,16,out,12,4);System.arraycopy(req,12,out,16,4)
  put16(out,10,checksum(out,0,20))
  put16(out,20,u16(req,h+2));put16(out,22,u16(req,h));put16(out,24,udp);System.arraycopy(dns,0,out,28,dns.size)
  return out
 }
 private fun readName(d:ByteArray):String? {
  if(d.size<17)return null;var p=12;val labels=ArrayList<String>()
  while(p<d.size) {
   val n=d[p++].toInt() and 255
   if(n==0)break
   if(n>63||p+n>d.size)return null
   labels.add(String(d,p,n,Charsets.US_ASCII));p+=n
  }
  return labels.joinToString(".").takeIf{it.isNotBlank()}
 }
 private fun errorDns(q:ByteArray,rcode:Int):ByteArray {
  if(q.size<12)return q;var p=12
  while(p<q.size) {
   val n=q[p++].toInt() and 255
   if(n==0)break
   if((n and 0xC0)==0xC0){p++;break}
   if(n>63||p+n>q.size)return q
   p+=n
  }
  if(p+4>q.size)return q
  val out=q.copyOfRange(0,p+4);put16(out,2,(u16(q,2) or 0x8080) and 0xFFF0 or rcode)
  put16(out,4,1);put16(out,6,0);put16(out,8,0);put16(out,10,0);return out
 }
 private fun checksum(b:ByteArray,o:Int,n:Int):Int {
  var sum=0L;var i=o
  while(i<o+n-1){sum+=(((b[i].toInt() and 255) shl 8) or (b[i+1].toInt() and 255)).toLong();i+=2}
  if(i<o+n)sum+=(b[i].toInt() and 255).toLong() shl 8
  while(sum shr 16!=0L)sum=(sum and 65535)+(sum shr 16)
  return sum.inv().toInt() and 65535
 }
 private fun u16(b:ByteArray,i:Int)=((b[i].toInt() and 255) shl 8) or (b[i+1].toInt() and 255)
 private fun put16(b:ByteArray,i:Int,v:Int){b[i]=(v ushr 8).toByte();b[i+1]=v.toByte()}
 private fun stopTunnel(){alive.set(false);isRunning=false;stopping=true;try{tunnel?.close()}catch(_:Exception){};tunnel=null;worker?.interrupt();worker=null}
 override fun onRevoke(){prefs.edit().putBoolean(KEY_ENABLED,false).apply();stopTunnel();stopSelf()}
 override fun onDestroy(){stopTunnel();super.onDestroy()}
 private val BUILTIN_BLOCKED=setOf(
  "doubleclick.net","googlesyndication.com","googleadservices.com","adservice.google.com","adnxs.com","adsrvr.org",
  "adform.net","scorecardresearch.com","taboola.com","outbrain.com","unityads.unity3d.com","applovin.com","vungle.com",
  "app-measurement.com","amazon-adsystem.com","adcolony.com","inmobi.com","ironsrc.com","chartboost.com",
  " moloco.com".trim(),"criteo.com","pubmatic.com","openx.net","rubiconproject.com","smartadserver.com"," lijit.com".trim(),
  "bidswitch.net","casalemedia.com","contextweb.com","media.net","quantserve.com","quantcount.com","zedo.com",
  "advertising.com"," serving-sys.com".trim(),"adnxs-simple.com","adroll.com","adroll.mgr.consensu.org","moatads.com",
  "adsafeprotected.com"," branch.io".trim(),"adjust.com","appsflyer.com","flurry.com","kochava.com","heapanalytics.com",
  "mixpanel.com","launchdarkly.com","analytics.yahoo.com","analytics.twitter.com","ads-twitter.com","ads-api.twitter.com",
  "facebook.com/tr","connect.facebook.net","an.facebook.com","pixel.facebook.com","analytics.google.com","stats.g.doubleclick.net"
 )
}
