package com.ecaudio.adblock

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.VpnService
import android.net.wifi.WifiManager
import android.os.Bundle
import android.provider.Settings
import android.widget.*
import androidx.core.content.ContextCompat
import java.net.HttpURLConnection
import java.net.URL
import java.util.Locale
import kotlin.concurrent.thread

class MainActivity : Activity() {
 private val prefs by lazy { getSharedPreferences(DnsVpnService.PREFS, MODE_PRIVATE) }
 private lateinit var status: TextView
 private lateinit var stats: TextView
 private lateinit var wifiInfo: TextView
 private lateinit var speedResult: TextView
 private lateinit var toggle: Button
 private lateinit var speedButton: Button

 override fun onCreate(savedInstanceState: Bundle?) {
  super.onCreate(savedInstanceState)
  buildUi()
  refresh()
  if (android.os.Build.VERSION.SDK_INT >= 33 && checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) != android.content.pm.PackageManager.PERMISSION_GRANTED)
   requestPermissions(arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), 40)
 }

 private fun buildUi() {
  val blue=0xFF35B8FF.toInt(); val white=0xFFF1F7FF.toInt(); val muted=0xFF9DB2C8.toInt()
  val root=LinearLayout(this).apply { orientation=1; setPadding(24,30,24,24); setBackgroundColor(0xFF071321.toInt()) }
  val scroll=ScrollView(this)
  val col=LinearLayout(this).apply { orientation=1 }
  col.addView(TextView(this).apply { text="EC  /  ADBLOCK"; textSize=14f; setTextColor(blue) })
  col.addView(TextView(this).apply { text="Tu conexión.\nSin interrupciones."; textSize=30f; typeface=android.graphics.Typeface.DEFAULT_BOLD; setTextColor(white); setPadding(0,20,0,12) })
  status=TextView(this).apply { textSize=17f; setTextColor(white); setPadding(0,14,0,10) }; col.addView(status)
  col.addView(TextView(this).apply { text="Filtro DNS con AdGuard y lista de bloqueo. El tráfico normal sigue usando tu Wi-Fi o tus datos móviles."; textSize=14f; setTextColor(muted); setPadding(0,0,0,18) })
  toggle=Button(this).apply { text="ACTIVAR PROTECCIÓN"; isAllCaps=false; setOnClickListener { enableProtection() } }; col.addView(toggle)

  val adCard=card()
  adCard.addView(sectionTitle("PROTECCIÓN DNS", blue))
  stats=TextView(this).apply { textSize=15f; setTextColor(white); setPadding(0,12,0,0) }; adCard.addView(stats)
  col.addView(adCard,LinearLayout.LayoutParams(-1,-2).apply { topMargin=18 })
  col.addView(Button(this).apply { text="Pausar protección"; isAllCaps=false; setOnClickListener { stopProtection() } })

  val wifiCard=card()
  wifiCard.addView(sectionTitle("EC WIFI OPTIMIZER", blue))
  wifiCard.addView(TextView(this).apply { text="Diagnóstico de señal y velocidad. No cambia ajustes ocultos ni promete aumentar la capacidad del router."; textSize=13f; setTextColor(muted); setPadding(0,8,0,12) })
  wifiInfo=TextView(this).apply { textSize=14f; setTextColor(white); setLineSpacing(5f,1f) }; wifiCard.addView(wifiInfo)
  wifiCard.addView(Button(this).apply { text="Actualizar diagnóstico"; isAllCaps=false; setOnClickListener { refreshWifiInfo() } })
  wifiCard.addView(Button(this).apply { text="Abrir ajustes Wi-Fi"; isAllCaps=false; setOnClickListener { startActivity(Intent(Settings.ACTION_WIFI_SETTINGS)) } })
  speedResult=TextView(this).apply { text="Prueba de descarga: aún no realizada."; textSize=14f; setTextColor(white); setPadding(0,12,0,8) }; wifiCard.addView(speedResult)
  speedButton=Button(this).apply { text="MEDIR DESCARGA (5 MB)"; isAllCaps=false; setOnClickListener { runDownloadTest() } }; wifiCard.addView(speedButton)
  col.addView(wifiCard,LinearLayout.LayoutParams(-1,-2).apply { topMargin=18 })

  col.addView(TextView(this).apply {
   text="NOTAS\n• EC AdBlock usa DNS de AdGuard para bloquear anuncios y rastreadores conocidos. Ningún DNS bloquea absolutamente todos los anuncios.\n• El filtro solo enruta consultas DNS; no limita la velocidad del resto del tráfico.\n• La prueba descarga 5 MB únicamente por Wi-Fi y no consume datos móviles.\n• Android permite una VPN activa a la vez."
   textSize=13f; setTextColor(muted); setPadding(0,20,0,8)
  })
  scroll.addView(col); root.addView(scroll); setContentView(root)
 }

 private fun card()=LinearLayout(this).apply { orientation=1; setPadding(18,18,18,18); setBackgroundColor(0xFF10243A.toInt()) }
 private fun sectionTitle(value:String,color:Int)=TextView(this).apply { text=value; textSize=12f; setTextColor(color) }

 private fun enableProtection() {
  val consent=VpnService.prepare(this)
  if(consent!=null) { @Suppress("DEPRECATION") startActivityForResult(consent,100) } else startVpn()
 }
 @Deprecated("Legacy result callback for compatibility")
 override fun onActivityResult(requestCode:Int,resultCode:Int,data:Intent?) {
  super.onActivityResult(requestCode,resultCode,data)
  if(requestCode==100 && resultCode==RESULT_OK) startVpn()
  else Toast.makeText(this,"Se necesita permiso VPN para filtrar DNS.",Toast.LENGTH_LONG).show()
 }
 private fun startVpn() {
  prefs.edit().putBoolean(DnsVpnService.KEY_ENABLED,true).apply()
  ContextCompat.startForegroundService(this,Intent(this,DnsVpnService::class.java).setAction(DnsVpnService.ACTION_START))
  Toast.makeText(this,"EC AdBlock está iniciando.",Toast.LENGTH_SHORT).show()
  window.decorView.postDelayed({refresh()},900)
 }
 private fun stopProtection() {
  prefs.edit().putBoolean(DnsVpnService.KEY_ENABLED,false).apply()
  startService(Intent(this,DnsVpnService::class.java).setAction(DnsVpnService.ACTION_STOP))
  refresh()
 }
 private fun refresh() {
  val on=DnsVpnService.isRunning
  status.text=if(on) "● Protección activa en segundo plano" else "○ Protección desactivada"
  toggle.text=if(on) "PROTECCIÓN ACTIVA" else "ACTIVAR PROTECCIÓN"
  stats.text="Solicitudes bloqueadas: "+prefs.getLong(DnsVpnService.KEY_BLOCKED,0)+
   "\nConsultas DNS procesadas: "+prefs.getLong(DnsVpnService.KEY_TOTAL,0)+
   "\nServidor: AdGuard DNS · Wi-Fi + datos móviles"
  refreshWifiInfo()
 }
 @Suppress("DEPRECATION")
 private fun refreshWifiInfo() {
  try {
   val cm=getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
   val network=cm.activeNetwork
   val caps=network?.let { cm.getNetworkCapabilities(it) }
   val wifi=caps?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)==true
   val mobile=caps?.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)==true
   val connection=when { wifi -> "Wi-Fi conectado"; mobile -> "Datos móviles"; else -> "Sin conexión o red desconocida" }
   val wm=applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
   val info=wm.connectionInfo
   val link=if(wifi && info.linkSpeed>0) "${info.linkSpeed} Mbps" else "No disponible"
   val rssi=if(wifi && info.rssi>-127) "${info.rssi} dBm (señal ${WifiManager.calculateSignalLevel(info.rssi,5)}/4)" else "No disponible"
   val frequency=if(wifi && info.frequency>0) "${info.frequency} MHz" else "No disponible"
   val band=if(wifi && info.frequency>0) when { info.frequency in 2400..2500 -> "2.4 GHz"; info.frequency in 4900..5900 -> "5 GHz"; else -> "otra banda" } else "No disponible"
   wifiInfo.text="Red: $connection\nBanda: $band\nVelocidad de enlace: $link\nIntensidad: $rssi\nFrecuencia: $frequency\n\nConsejo: compara la velocidad de enlace y la señal junto al router."
  } catch(e:Exception) { wifiInfo.text="No se pudo leer el diagnóstico Wi-Fi: ${e.message ?: "dato no disponible"}" }
 }

 private fun runDownloadTest() {
  val cm=getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
  val network=cm.activeNetwork
  val caps=network?.let { cm.getNetworkCapabilities(it) }
  if(caps?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)!=true) {
   speedResult.text="Conecta el teléfono a Wi-Fi para medir. La prueba no utiliza datos móviles."
   return
  }
  speedButton.isEnabled=false
  speedResult.text="Midiendo descarga de prueba de 5 MB por Wi-Fi…"
  thread(name="EC-WiFi-Speed-Test") {
   var connection:HttpURLConnection?=null
   try {
    val url=URL("https://speed.cloudflare.com/__down?bytes=5000000")
    connection=network.openConnection(url) as HttpURLConnection
    connection.connectTimeout=10000
    connection.readTimeout=20000
    connection.useCaches=false
    connection.setRequestProperty("Cache-Control","no-cache")
    val start=System.nanoTime()
    var bytes=0L
    connection.inputStream.use { input ->
     val buffer=ByteArray(32768)
     while(true) { val count=input.read(buffer); if(count<0) break; bytes+=count }
    }
    val seconds=((System.nanoTime()-start).coerceAtLeast(1L))/1_000_000_000.0
    val mbps=(bytes*8.0/1_000_000.0)/seconds
    val megabytes=(bytes/1_000_000.0)/seconds
    runOnUiThread {
     speedResult.text=String.format(Locale.US,"Descarga medida: %.2f MB/s (%.1f Mbps)\nDatos recibidos: %.2f MB · Tiempo: %.1f s\nResultado aproximado; puede variar según el servidor.",megabytes,mbps,bytes/1_000_000.0,seconds)
    }
   } catch(e:Exception) {
    runOnUiThread { speedResult.text="No se pudo completar la prueba: ${e.message ?: "error de conexión"}" }
   } finally {
    connection?.disconnect()
    runOnUiThread { speedButton.isEnabled=true }
   }
  }
 }

 override fun onResume() { super.onResume(); if(::status.isInitialized) refresh() }
}
