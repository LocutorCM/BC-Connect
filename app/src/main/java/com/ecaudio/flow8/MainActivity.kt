package com.ecaudio.flow8

import android.Manifest
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothManager
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat

private val Navy = Color(0xFF071321)
private val Panel = Color(0xFF12263A)
private val Cyan = Color(0xFF35C8E8)

class MainActivity : ComponentActivity() {
    private val found = mutableStateListOf<String>()
    private var scanMessage by mutableStateOf("Desconectado")
    private val permissionLauncher = registerForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) { grants ->
        if (grants.values.all { it }) startBleScan() else scanMessage = "Permisos Bluetooth denegados"
    }
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent { Flow8Screen(found, scanMessage, ::requestAndScan) }
    }
    private fun requestAndScan() {
        val permissions = if (Build.VERSION.SDK_INT >= 31)
            arrayOf(Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT)
        else arrayOf(Manifest.permission.ACCESS_FINE_LOCATION)
        if (permissions.all { ContextCompat.checkSelfPermission(this, it) == PackageManager.PERMISSION_GRANTED }) startBleScan()
        else permissionLauncher.launch(permissions)
    }
    @Suppress("MissingPermission")
    private fun startBleScan() {
        val manager = getSystemService(Context.BLUETOOTH_SERVICE) as BluetoothManager
        val adapter: BluetoothAdapter? = manager.adapter
        if (adapter == null || !adapter.isEnabled) { scanMessage = "Activa Bluetooth para buscar la FLOW 8"; return }
        found.clear()
        scanMessage = "Buscando dispositivos BLE…"
        val scanner = adapter.bluetoothLeScanner ?: run { scanMessage = "Escáner BLE no disponible"; return }
        val callback = object : ScanCallback() {
            override fun onScanResult(callbackType: Int, result: ScanResult) {
                val name = result.device.name ?: result.scanRecord?.deviceName ?: "Dispositivo BLE"
                if (name.contains("FLOW", true) || name.contains("BEHRINGER", true)) {
                    val entry = "$name • ${result.device.address}"
                    if (!found.contains(entry)) found.add(entry)
                    scanMessage = "Dispositivo compatible detectado; conexión aún no establecida"
                }
            }
            override fun onScanFailed(errorCode: Int) { scanMessage = "Error de escaneo BLE: $errorCode" }
        }
        scanner.startScan(null, ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build(), callback)
        window.decorView.postDelayed({ runCatching { scanner.stopScan(callback) }; if (found.isEmpty()) scanMessage = "No se encontró FLOW 8. Comprueba BLE y proximidad." }, 12000)
    }
}

@Composable
private fun Flow8Screen(devices: List<String>, status: String, onScan: () -> Unit) {
    MaterialTheme(colorScheme = darkColorScheme(primary = Cyan, background = Navy, surface = Panel)) {
        Scaffold(containerColor = Navy) { padding ->
            LazyColumn(Modifier.fillMaxSize().padding(padding).padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                item {
                    Text("EC AUDIO", color = Cyan, style = MaterialTheme.typography.labelLarge)
                    Text("FLOW 8 CONTROL", color = Color.White, style = MaterialTheme.typography.headlineMedium)
                    Text("Control remoto BLE MIDI • Android", color = Color.LightGray)
                }
                item {
                    Card(colors = CardDefaults.cardColors(containerColor = Panel)) {
                        Column(Modifier.fillMaxWidth().padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            Text("CONEXIÓN", color = Cyan)
                            Text(status, color = Color.White)
                            Button(onClick = onScan, modifier = Modifier.fillMaxWidth()) { Text("Buscar FLOW 8 por Bluetooth") }
                            Text("La detección no significa que el enlace MIDI esté conectado.", color = Color.LightGray, style = MaterialTheme.typography.bodySmall)
                        }
                    }
                }
                item { Text("CHANNEL STRIPS", color = Cyan, style = MaterialTheme.typography.titleMedium) }
                items(listOf("MIC 1", "MIC 2", "MIC 3", "MIC 4", "5 / 6", "7 / 8")) { channel ->
                    ChannelCard(channel)
                }
                item {
                    Card(colors = CardDefaults.cardColors(containerColor = Panel)) {
                        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                            Text("MASTER & MONITORS", color = Cyan)
                            Text("MAIN L/R  •  MON 1  •  MON 2  •  PHONES", color = Color.White)
                            Text("Controles visuales en preparación; el envío MIDI requiere confirmar el mapa de mensajes de la FLOW 8.", color = Color.LightGray, style = MaterialTheme.typography.bodySmall)
                        }
                    }
                }
                items(devices) { Text(it, color = Color.White) }
            }
        }
    }
}

@Composable
private fun ChannelCard(name: String) {
    var level by remember { mutableFloatStateOf(0.72f) }
    var muted by remember { mutableStateOf(false) }
    Card(shape = RoundedCornerShape(14.dp), colors = CardDefaults.cardColors(containerColor = Panel)) {
        Column(Modifier.fillMaxWidth().padding(14.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(name, color = Color.White, modifier = Modifier.weight(1f))
                FilterChip(selected = muted, onClick = { muted = !muted }, label = { Text(if (muted) "MUTED" else "MUTE") })
            }
            Slider(value = level, onValueChange = { level = it }, enabled = !muted)
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                Text("LEVEL", color = Color.LightGray, style = MaterialTheme.typography.labelSmall)
                Text("${(level * 100).toInt()}%", color = Cyan)
            }
        }
    }
}
