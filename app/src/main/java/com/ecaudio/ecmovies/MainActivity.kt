package com.ecaudio.ecmovies

import android.app.Activity
import android.app.DownloadManager
import android.content.Context
import android.net.Uri
import android.os.Bundle
import android.webkit.DownloadListener
import android.webkit.JavascriptInterface
import android.webkit.WebChromeClient
import android.webkit.WebView
import android.webkit.WebViewClient
import java.net.HttpURLConnection
import java.net.URL
import kotlin.concurrent.thread
import org.json.JSONObject

class MainActivity : Activity() {
    private lateinit var web: WebView
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        web = WebView(this)
        web.settings.javaScriptEnabled = true
        web.settings.domStorageEnabled = true
        web.settings.mediaPlaybackRequiresUserGesture = true
        web.webChromeClient = WebChromeClient()
        web.webViewClient = WebViewClient()
        web.addJavascriptInterface(ArchiveBridge(web), "ECNative")
        web.setDownloadListener(DownloadListener { url, userAgent, disposition, mime, _ ->
            if (url.startsWith("https://archive.org/")) {
                val request = DownloadManager.Request(Uri.parse(url))
                    .setTitle(disposition.ifBlank { "EC Movies - película" })
                    .setDescription("Descargando desde Internet Archive")
                    .setMimeType(mime ?: "video/mp4")
                    .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                    .setAllowedOverMetered(true).setAllowedOverRoaming(false)
                (getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager).enqueue(request)
            }
        })
        setContentView(web)
        web.loadUrl("file:///android_asset/index.html")
    }
    override fun onBackPressed() {
        if (::web.isInitialized && web.canGoBack()) web.goBack() else super.onBackPressed()
    }
    private class ArchiveBridge(private val web: WebView) {
        @JavascriptInterface fun fetch(url: String, requestId: String) {
            if (!url.startsWith("https://archive.org/")) {
                deliver(requestId, "{\"error\":\"Solo se permiten fuentes de archive.org\"}")
                return
            }
            thread {
                val body = try {
                    val connection = URL(url).openConnection() as HttpURLConnection
                    connection.connectTimeout = 15000
                    connection.readTimeout = 20000
                    connection.setRequestProperty("User-Agent", "ECMoviesAndroid/1.0")
                    connection.inputStream.bufferedReader().use { it.readText() }.also { connection.disconnect() }
                } catch (e: Exception) {
                    JSONObject().put("error", e.message ?: "No se pudo conectar").toString()
                }
                deliver(requestId, body)
            }
        }
        private fun deliver(id: String, body: String) {
            web.post {
                web.evaluateJavascript("window.onNativeResponse(" + JSONObject.quote(id) + "," + JSONObject.quote(body) + ");", null)
            }
        }
    }
}
