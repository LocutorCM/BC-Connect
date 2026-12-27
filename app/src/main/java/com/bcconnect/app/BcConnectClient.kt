package com.bcconnect.app

import android.content.Context
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import okhttp3.WebSocket
import okhttp3.WebSocketListener
import org.json.JSONArray
import org.json.JSONObject
import java.io.IOException
import java.util.UUID
import java.util.concurrent.TimeUnit
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlinx.coroutines.suspendCancellableCoroutine

/**
 * Cliente de red BC Connect. La identidad es el número declarado + UUID de instalación;
 * no demuestra que el número pertenezca al usuario.
 */
class BcConnectClient(context: Context, private val baseUrl: String) {
    private val prefs = context.getSharedPreferences("bc_connect_identity", Context.MODE_PRIVATE)
    private val http = OkHttpClient.Builder()
        .connectTimeout(15, TimeUnit.SECONDS)
        .readTimeout(30, TimeUnit.SECONDS)
        .writeTimeout(30, TimeUnit.SECONDS)
        .build()

    var token: String?
        get() = prefs.getString("token", null)
        private set(value) { prefs.edit().putString("token", value).apply() }

    val phone: String? get() = prefs.getString("phone", null)

    private fun url(path: String) = baseUrl.trimEnd('/') + path
    private fun auth(builder: Request.Builder) { token?.let { builder.header("Authorization", "Bearer $it") } }

    suspend fun register(phoneNumber: String): JSONObject {
        val deviceId = prefs.getString("device_id", null) ?: UUID.randomUUID().toString().also {
            prefs.edit().putString("device_id", it).apply()
        }
        val body = JSONObject().put("phone", phoneNumber).put("deviceId", deviceId)
        val result = request("POST", "/v1/register", body.toString())
        token = result.getString("token")
        prefs.edit().putString("phone", result.getString("phone")).apply()
        return result
    }

    suspend fun addContact(phoneNumber: String): JSONObject =
        request("POST", "/v1/contacts", JSONObject().put("phone", phoneNumber).toString())

    suspend fun contacts(): JSONArray = request("GET", "/v1/contacts").getJSONArray("contacts")

    suspend fun messages(withPhone: String): JSONArray =
        request("GET", "/v1/messages?with=" + java.net.URLEncoder.encode(withPhone, "UTF-8")).getJSONArray("messages")

    suspend fun sendText(to: String, text: String): JSONObject =
        request("POST", "/v1/messages", JSONObject().put("to", to).put("type", "text").put("text", text).toString())
            .getJSONObject("message")

    suspend fun uploadMedia(bytes: ByteArray, mimeType: String): String {
        val builder = Request.Builder().url(url("/v1/media"))
            .post(bytes.toRequestBody(mimeType.toMediaType()))
        auth(builder)
        val result = execute(builder.build())
        return result.getString("mediaId")
    }

    suspend fun sendMedia(to: String, bytes: ByteArray, mimeType: String, type: String): JSONObject {
        require(type in setOf("image", "video", "audio"))
        val mediaId = uploadMedia(bytes, mimeType)
        return request("POST", "/v1/messages", JSONObject().put("to", to).put("type", type).put("mediaId", mediaId).toString())
            .getJSONObject("message")
    }

    fun connectSocket(listener: WebSocketListener): WebSocket? {
        val currentToken = token ?: return null
        val socketUrl = url("/v1/socket?token=" + java.net.URLEncoder.encode(currentToken, "UTF-8"))
            .replaceFirst("https://", "wss://").replaceFirst("http://", "ws://")
        return http.newWebSocket(Request.Builder().url(socketUrl).build(), listener)
    }

    private suspend fun request(method: String, path: String, json: String? = null): JSONObject =
        suspendCancellableCoroutine { continuation ->
            val builder = Request.Builder().url(url(path))
            auth(builder)
            when (method) {
                "POST" -> builder.post((json ?: "{}").toRequestBody("application/json; charset=utf-8".toMediaType()))
                else -> builder.get()
            }
            val call = http.newCall(builder.build())
            continuation.invokeOnCancellation { call.cancel() }
            call.enqueue(object : okhttp3.Callback {
                override fun onFailure(call: okhttp3.Call, e: IOException) {
                    if (continuation.isActive) continuation.resumeWithException(e)
                }
                override fun onResponse(call: okhttp3.Call, response: okhttp3.Response) {
                    response.use {
                        val text = it.body?.string().orEmpty()
                        if (!it.isSuccessful) {
                            val message = try { JSONObject(text).optString("error", "Error HTTP ${it.code}") }
                            catch (_: Exception) { "Error HTTP ${it.code}" }
                            if (continuation.isActive) continuation.resumeWithException(IOException(message))
                        } else if (continuation.isActive) {
                            continuation.resume(JSONObject(text))
                        }
                    }
                }
            })
        }

    private suspend fun execute(request: Request): JSONObject =
        suspendCancellableCoroutine { continuation ->
            val call = http.newCall(request)
            continuation.invokeOnCancellation { call.cancel() }
            call.enqueue(object : okhttp3.Callback {
                override fun onFailure(call: okhttp3.Call, e: IOException) {
                    if (continuation.isActive) continuation.resumeWithException(e)
                }
                override fun onResponse(call: okhttp3.Call, response: okhttp3.Response) {
                    response.use {
                        val text = it.body?.string().orEmpty()
                        if (!it.isSuccessful) {
                            val message = try { JSONObject(text).optString("error", "Error HTTP ${it.code}") }
                            catch (_: Exception) { "Error HTTP ${it.code}" }
                            if (continuation.isActive) continuation.resumeWithException(IOException(message))
                        } else if (continuation.isActive) continuation.resume(JSONObject(text))
                    }
                }
            })
        }
}
