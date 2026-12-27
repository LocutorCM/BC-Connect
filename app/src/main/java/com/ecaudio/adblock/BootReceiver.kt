package com.ecaudio.adblock
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.content.ContextCompat
class BootReceiver:BroadcastReceiver(){
 override fun onReceive(context:Context,intent:Intent?){
  if(intent?.action!=Intent.ACTION_BOOT_COMPLETED)return
  val p=context.getSharedPreferences(DnsVpnService.PREFS,Context.MODE_PRIVATE)
  if(p.getBoolean(DnsVpnService.KEY_ENABLED,false)){
   try{ContextCompat.startForegroundService(context,Intent(context,DnsVpnService::class.java).setAction(DnsVpnService.ACTION_START))}
   catch(_:Exception){p.edit().putBoolean(DnsVpnService.KEY_ENABLED,false).apply()}
  }
 }
}
