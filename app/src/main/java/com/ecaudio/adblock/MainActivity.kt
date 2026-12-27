package com.ecaudio.adblock

import android.app.Activity
import android.content.Intent
import android.net.VpnService
import android.os.Bundle
import android.widget.*
import androidx.core.content.ContextCompat

class MainActivity : Activity() {
 private val prefs by lazy { getSharedPreferences(DnsVpnService.PREFS, MODE_PRIVATE) }
 private lateinit var status: TextView
 private lateinit var stats: TextView
 private lateinit var toggle: Button
 override fun onCreate(savedInstanceState: Bundle?) { super.onCreate(savedInstanceState); buildUi(); refresh()
  if (android.os.Build.VERSION.SDK_INT >= 33 && checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) != android.content.pm.PackageManager.PERMISSION_GRANTED)
   requestPermissions(arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), 40)
 }
 private fun buildUi() {
  val blue=0xFF35B8FF.toInt(); val white=0xFFF1F7FF.toInt(); val muted=0xFF9DB2C8.toInt()
  val root=LinearLayout(this).apply { orientation=1; setPadding(24,30,24,24); setBackgroundColor(0xFF071321.toInt()) }
  val scroll=ScrollView(this); val col=LinearLayout(this).apply { orientation=1 }
  col.addView(TextView(this).apply { text="EC  /  ADBLOCK"; textSize=14f; setTextColor(blue) })
  col.addView(TextView(this).apply { text="Tu conexión.\nSin interrupciones."; textSize=30f; typeface=android.graphics.Typeface.DEFAULT_BOLD; setTextColor(white); setPadding(0,20,0,12) })
  status=TextView(this).apply { textSize=17f; setTextColor(white); setPadding(0,14,0,10) }; col.addView(status)
  col.addView(TextView(this).apply { text="Filtro DNS local: solo revisa dominios publicitarios. El resto del tráfico continúa por tu Wi-Fi o datos móviles."; textSize=14f; setTextColor(muted); setPadding(0,0,0,18) })
  toggle=Button(this).apply { text="ACTIVAR PROTECCIÓN"; isAllCaps=false; setOnClickListener { enableProtection() } }; col.addView(toggle)
  val card=LinearLayout(this).apply { orientation=1; setPadding(18,18,18,18); setBackgroundColor(0xFF10243A.toInt()) }
  card.addView(TextView(this).apply { text="ESTADÍSTICAS"; textSize=12f; setTextColor(blue) })
  stats=TextView(this).apply { textSize=15f; setTextColor(white); setPadding(0,12,0,0) }; card.addView(stats)
  col.addView(card,LinearLayout.LayoutParams(-1,-2).apply { topMargin=18 })
  col.addView(Button(this).apply { text="Pausar protección"; isAllCaps=false; setOnClickListener { stopProtection() } })
  col.addView(TextView(this).apply { text="IMPORTANTE\n• No requiere root ni VPN externa.\n• Solo se enrutan consultas DNS; Wi-Fi y datos siguen por su red normal.\n• YouTube puede seguir mostrando anuncios desde dominios compartidos con el video.\n• Android permite una VPN activa a la vez."; textSize=13f; setTextColor(muted); setPadding(0,20,0,8) })
  scroll.addView(col); root.addView(scroll); setContentView(root)
 }
 private fun enableProtection() { val consent=VpnService.prepare(this); if(consent!=null) { @Suppress("DEPRECATION") startActivityForResult(consent,100) } else startVpn() }
 @Deprecated("Legacy result callback for compatibility")
 override fun onActivityResult(requestCode:Int,resultCode:Int,data:Intent?) { super.onActivityResult(requestCode,resultCode,data); if(requestCode==100 && resultCode==RESULT_OK) startVpn() else Toast.makeText(this,"Se necesita permiso VPN para filtrar DNS.",Toast.LENGTH_LONG).show() }
 private fun startVpn() { prefs.edit().putBoolean(DnsVpnService.KEY_ENABLED,true).apply(); ContextCompat.startForegroundService(this,Intent(this,DnsVpnService::class.java).setAction(DnsVpnService.ACTION_START)); Toast.makeText(this,"EC AdBlock está iniciando.",Toast.LENGTH_SHORT).show(); window.decorView.postDelayed({refresh()},900) }
 private fun stopProtection() { prefs.edit().putBoolean(DnsVpnService.KEY_ENABLED,false).apply(); startService(Intent(this,DnsVpnService::class.java).setAction(DnsVpnService.ACTION_STOP)); refresh() }
 private fun refresh() { val on=DnsVpnService.isRunning; status.text=if(on) "● Protección activa en segundo plano" else "○ Protección desactivada"; toggle.text=if(on) "PROTECCIÓN ACTIVA" else "ACTIVAR PROTECCIÓN"; stats.text="Solicitudes bloqueadas: "+prefs.getLong(DnsVpnService.KEY_BLOCKED,0)+"\nConsultas DNS procesadas: "+prefs.getLong(DnsVpnService.KEY_TOTAL,0)+"\nModo: DNS local · Wi-Fi + datos móviles" }
 override fun onResume(){super.onResume();if(::status.isInitialized)refresh()}
}
