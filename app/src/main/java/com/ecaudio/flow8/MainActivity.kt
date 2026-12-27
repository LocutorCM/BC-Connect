package com.ecaudio.flow8

import android.Manifest
import android.app.Activity
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothGattCharacteristic
import android.bluetooth.BluetoothGattDescriptor
import android.bluetooth.BluetoothManager
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.webkit.JavascriptInterface
import android.webkit.WebChromeClient
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.ContextCompat
import java.util.ArrayDeque
import java.util.UUID

class MainActivity : ComponentActivity() {
    private lateinit var web: WebView
    private lateinit var ble: Flow8NativeBridge
    private val permissionLauncher = registerForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) { grants ->
        if (grants.values.all { it }) ble.startScan() else toast("Permisos Bluetooth necesarios para conectar FLOW 8")
    }
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        web = WebView(this)
        web.settings.javaScriptEnabled = true
        web.settings.domStorageEnabled = true
        web.settings.mediaPlaybackRequiresUserGesture = true
        web.webViewClient = WebViewClient()
        web.webChromeClient = WebChromeClient()
        ble = Flow8NativeBridge(this, web)
        web.addJavascriptInterface(ble, "AndroidFlow8")
        setContentView(web)
        web.loadUrl("file:///android_asset/index.html")
    }
    fun requestBlePermissions() {
        val permissions = if (Build.VERSION.SDK_INT >= 31) arrayOf(
            Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT
        ) else arrayOf(Manifest.permission.ACCESS_FINE_LOCATION)
        if (permissions.all { ContextCompat.checkSelfPermission(this, it) == PackageManager.PERMISSION_GRANTED }) ble.startScan()
        else permissionLauncher.launch(permissions)
    }
    fun toast(message: String) = runOnUiThread { Toast.makeText(this, message, Toast.LENGTH_SHORT).show() }
    override fun onDestroy() {
        if (::ble.isInitialized) ble.close()
        if (::web.isInitialized) web.destroy()
        super.onDestroy()
    }
}

private class Flow8NativeBridge(private val activity: MainActivity, private val web: WebView) {
    private val serviceId = UUID.fromString("14839ad4-8d7e-415c-9a42-167340cf2339")
    private val characteristicId = UUID.fromString("0034594a-a8e7-4b1a-a6b1-cd5243059a57")
    private val cccdId = UUID.fromString("00002902-0000-1000-8000-00805f9b34fb")
    private var adapter: BluetoothAdapter? = null
    private var scannerCallback: ScanCallback? = null
    private var gatt: BluetoothGatt? = null
    private var characteristic: BluetoothGattCharacteristic? = null
    private var notifyAvailable = false
    private val writes = ArrayDeque<ByteArray>()
    private var writing = false

    @JavascriptInterface fun connect() { activity.runOnUiThread { activity.requestBlePermissions() } }
    @JavascriptInterface fun disconnect() {
        activity.runOnUiThread {
            closeGatt()
            js("window.onAndroidFlow8Disconnected&&window.onAndroidFlow8Disconnected();")
        }
    }

    @Suppress("MissingPermission")
    fun startScan() {
        val manager = activity.getSystemService(Context.BLUETOOTH_SERVICE) as BluetoothManager
        adapter = manager.adapter
        val a = adapter
        if (a == null || !a.isEnabled) { activity.toast("Activa Bluetooth para buscar FLOW 8"); return }
        closeGatt()
        val scanner = a.bluetoothLeScanner ?: run { activity.toast("Bluetooth LE no disponible"); return }
        activity.toast("Buscando FLOW 8 LE…")
        val callback = object : ScanCallback() {
            override fun onScanResult(callbackType: Int, result: ScanResult) {
                val name = result.scanRecord?.deviceName ?: runCatching { result.device.name }.getOrNull().orEmpty()
                if (name.contains("FLOW 8", true)) {
                    scanner.stopScan(this)
                    scannerCallback = null
                    activity.runOnUiThread { activity.toast("FLOW 8 detectada · conectando…") }
                    gatt = result.device.connectGatt(activity, false, gattCallback, BluetoothDevice.TRANSPORT_LE)
                }
            }
            override fun onScanFailed(errorCode: Int) { activity.toast("Error de escaneo BLE: $errorCode") }
        }
        scannerCallback = callback
        scanner.startScan(null, ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build(), callback)
        activity.window.decorView.postDelayed({
            if (gatt == null) {
                runCatching { scanner.stopScan(callback) }
                activity.toast("No se encontró FLOW 8 LE")
            }
        }, 15000)
    }

    private val gattCallback = object : BluetoothGattCallback() {
        @Suppress("MissingPermission")
        override fun onConnectionStateChange(g: BluetoothGatt, status: Int, newState: Int) {
            if (status == BluetoothGatt.GATT_SUCCESS && newState == BluetoothGatt.STATE_CONNECTED) g.discoverServices()
            else if (newState == BluetoothGatt.STATE_DISCONNECTED) {
                characteristic = null; gatt = null; notifyAvailable = false
                activity.runOnUiThread { js("window.onAndroidFlow8Disconnected&&window.onAndroidFlow8Disconnected();") }
                g.close()
            }
        }
        @Suppress("MissingPermission")
        override fun onServicesDiscovered(g: BluetoothGatt, status: Int) {
            if (status != BluetoothGatt.GATT_SUCCESS) { activity.toast("No se pudieron leer los servicios BLE"); return }
            val c = g.getService(serviceId)?.getCharacteristic(characteristicId)
            if (c == null) { activity.toast("No se encontró el servicio BLE de FLOW 8"); g.disconnect(); return }
            characteristic = c
            notifyAvailable = c.properties and BluetoothGattCharacteristic.PROPERTY_NOTIFY != 0
            if (notifyAvailable) {
                g.setCharacteristicNotification(c, true)
                val descriptor = c.getDescriptor(cccdId)
                if (descriptor != null) {
                    if (Build.VERSION.SDK_INT >= 33) g.writeDescriptor(descriptor, BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE)
                    else {
                        @Suppress("DEPRECATION")
                        descriptor.value = BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE
                        @Suppress("DEPRECATION")
                        g.writeDescriptor(descriptor)
                    }
                    return
                }
                notifyAvailable = false
            }
            ready()
        }
        override fun onDescriptorWrite(g: BluetoothGatt, descriptor: BluetoothGattDescriptor, status: Int) { ready() }
        @Deprecated("Android 13 legacy callback")
        override fun onCharacteristicChanged(g: BluetoothGatt, c: BluetoothGattCharacteristic) {
            val bytes = c.value ?: return
            deliver(bytes)
        }
        override fun onCharacteristicChanged(g: BluetoothGatt, c: BluetoothGattCharacteristic, value: ByteArray) { deliver(value) }
        override fun onCharacteristicWrite(g: BluetoothGatt, c: BluetoothGattCharacteristic, status: Int) {
            synchronized(writes) { writing = false }
            writeNext()
        }
    }

    private fun deliver(bytes: ByteArray) {
        val csv = bytes.joinToString(",") { (it.toInt() and 255).toString() }
        js("window.onAndroidFlow8Notify&&window.onAndroidFlow8Notify('$csv');")
    }
    private fun ready() {
        val name = runCatching { gatt?.device?.name }.getOrNull() ?: "FLOW 8 LE"
        js("window.onAndroidFlow8Connected&&window.onAndroidFlow8Connected('$name',$notifyAvailable);")
        activity.toast("Bluetooth LE conectado")
    }

    @JavascriptInterface fun write(csv: String): Boolean {
        val bytes = csv.split(",").mapNotNull { it.trim().toIntOrNull()?.takeIf { n -> n in 0..255 }?.toByte() }.toByteArray()
        if (bytes.isEmpty()) return false
        synchronized(writes) { writes.add(bytes) }
        activity.runOnUiThread { writeNext() }
        return true
    }

    @Suppress("MissingPermission", "DEPRECATION")
    private fun writeNext() {
        val g = gatt ?: return
        val c = characteristic ?: return
        val next: ByteArray
        synchronized(writes) {
            if (writing || writes.isEmpty()) return
            writing = true
            next = writes.removeFirst()
        }
        c.writeType = BluetoothGattCharacteristic.WRITE_TYPE_DEFAULT
        c.value = next
        if (!g.writeCharacteristic(c)) {
            synchronized(writes) { writes.addFirst(next); writing = false }
            activity.toast("No se pudo enviar el comando BLE")
        }
    }

    private fun js(script: String) { web.post { web.evaluateJavascript(script, null) } }
    @Suppress("MissingPermission")
    private fun closeGatt() {
        scannerCallback?.let { runCatching { adapter?.bluetoothLeScanner?.stopScan(it) } }
        scannerCallback = null
        synchronized(writes) { writes.clear(); writing = false }
        characteristic = null; notifyAvailable = false
        gatt?.disconnect(); gatt?.close(); gatt = null
    }
    fun close() = closeGatt()
}
