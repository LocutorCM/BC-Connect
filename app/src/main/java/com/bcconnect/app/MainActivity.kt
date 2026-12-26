package com.bcconnect.app

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Backspace
import androidx.compose.material.icons.filled.Call
import androidx.compose.material.icons.filled.Chat
import androidx.compose.material.icons.filled.Contacts
import androidx.compose.material.icons.filled.Dialpad
import androidx.compose.material.icons.filled.History
import androidx.compose.material.icons.filled.Person
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

private val Navy = Color(0xFF071321)
private val Panel = Color(0xFF102338)
private val Panel2 = Color(0xFF162D43)
private val Cyan = Color(0xFF31D6E8)
private val Muted = Color(0xFF91A8BA)
private val White = Color(0xFFF3F8FC)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = android.graphics.Color.rgb(7, 19, 33)
        window.navigationBarColor = android.graphics.Color.rgb(7, 19, 33)
        setContent { BCConnectApp() }
    }
}

private enum class AppTab(val label: String) {
    CALLS("Llamar"), CHATS("Mensajes"), CONTACTS("Contactos"), HISTORY("Actividad")
}

@Composable
private fun BCConnectApp() {
    var selected by remember { mutableStateOf(AppTab.CALLS) }
    var number by remember { mutableStateOf("") }
    var showCallInfo by remember { mutableStateOf(false) }

    MaterialTheme(colorScheme = darkColorScheme(
        primary = Cyan, background = Navy, surface = Panel,
        onPrimary = Navy, onBackground = White, onSurface = White
    )) {
        Scaffold(
            containerColor = Navy,
            bottomBar = {
                NavigationBar(containerColor = Color(0xFF0B1B2B)) {
                    val tabs = listOf(
                        AppTab.CALLS to Icons.Default.Dialpad,
                        AppTab.CHATS to Icons.Default.Chat,
                        AppTab.CONTACTS to Icons.Default.Contacts,
                        AppTab.HISTORY to Icons.Default.History
                    )
                    tabs.forEach { (tab, icon) ->
                        NavigationBarItem(
                            selected = selected == tab,
                            onClick = { selected = tab },
                            icon = { Icon(icon, contentDescription = tab.label) },
                            label = { Text(tab.label, fontSize = 10.sp) },
                            colors = NavigationBarItemDefaults.colors(
                                selectedIconColor = Cyan, selectedTextColor = Cyan,
                                indicatorColor = Panel2, unselectedIconColor = Muted,
                                unselectedTextColor = Muted
                            )
                        )
                    }
                }
            }
        ) { padding ->
            Column(
                Modifier.fillMaxSize().padding(padding)
                    .background(Brush.verticalGradient(listOf(Color(0xFF0B1C2D), Navy)))
                    .padding(horizontal = 20.dp)
            ) {
                Header()
                when (selected) {
                    AppTab.CALLS -> DialerScreen(number, { number = it }, { showCallInfo = true })
                    AppTab.CHATS -> ChatsScreen()
                    AppTab.CONTACTS -> ContactsScreen { selected = AppTab.CALLS }
                    AppTab.HISTORY -> HistoryScreen()
                }
            }
        }
        if (showCallInfo) {
            AlertDialog(
                onDismissRequest = { showCallInfo = false },
                containerColor = Panel,
                title = { Text("Llamadas BC Connect", color = White) },
                text = {
                    Text(
                        "La aplicación todavía no puede completar llamadas ni mensajes reales. Se está preparando el transporte de audio WebRTC, pero falta configurar el servicio de cuentas, la señalización y las notificaciones. Las llamadas a números convencionales permanecerán bloqueadas mientras no exista una ruta gratuita verificada; nunca se generarán cargos.",
                        color = Muted
                    )
                },
                confirmButton = {
                    TextButton(onClick = { showCallInfo = false }) {
                        Text("Entendido", color = Cyan)
                    }
                }
            )
        }
    }
}

@Composable
private fun Header() {
    Row(
        Modifier.fillMaxWidth().padding(top = 22.dp, bottom = 24.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Box(
            Modifier.size(48.dp).background(
                Brush.linearGradient(listOf(Color(0xFF087BFF), Color(0xFF20D7D7))),
                RoundedCornerShape(15.dp)
            ),
            contentAlignment = Alignment.Center
        ) {
            Text("BC", color = Color.White, fontSize = 21.sp, fontWeight = FontWeight.Black)
        }
        Spacer(Modifier.width(12.dp))
        Column(Modifier.weight(1f)) {
            Text("BC Connect", color = White, fontSize = 23.sp, fontWeight = FontWeight.Bold)
            Text("CONECTA  •  HABLA  •  COMUNICA", color = Muted, fontSize = 9.sp, letterSpacing = 1.1.sp)
        }
        Box(Modifier.size(9.dp).background(Cyan, CircleShape))
        Spacer(Modifier.width(6.dp))
        Text("EN LÍNEA", color = Cyan, fontSize = 9.sp, fontWeight = FontWeight.Bold)
    }
}

@Composable
private fun DialerScreen(number: String, onNumber: (String) -> Unit, onCall: () -> Unit) {
    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
        Surface(color = Panel, shape = RoundedCornerShape(22.dp), modifier = Modifier.fillMaxWidth()) {
            Column(Modifier.padding(18.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                Text("LLAMADAS POR INTERNET", color = Cyan, fontSize = 10.sp, fontWeight = FontWeight.Bold, letterSpacing = 1.2.sp)
                Spacer(Modifier.height(10.dp))
                Text("Marca y conecta", color = White, fontSize = 22.sp, fontWeight = FontWeight.SemiBold)
                Text("Con otros usuarios de BC Connect", color = Muted, fontSize = 12.sp)
                Spacer(Modifier.height(22.dp))
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(
                        if (number.isBlank()) "Introduce un usuario" else number,
                        modifier = Modifier.weight(1f), color = if (number.isBlank()) Muted else White,
                        fontSize = 23.sp, textAlign = TextAlign.Center
                    )
                    IconButton(onClick = { if (number.isNotEmpty()) onNumber(number.dropLast(1)) }) {
                        Icon(Icons.Default.Backspace, contentDescription = "Borrar", tint = Muted)
                    }
                }
                HorizontalDivider(color = Panel2)
                Spacer(Modifier.height(10.dp))
                val keys = listOf(
                    "1" to "", "2" to "ABC", "3" to "DEF",
                    "4" to "GHI", "5" to "JKL", "6" to "MNO",
                    "7" to "PQRS", "8" to "TUV", "9" to "WXYZ",
                    "*" to "", "0" to "+", "#" to ""
                )
                keys.chunked(3).forEach { row ->
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceEvenly) {
                        row.forEach { (key, letters) ->
                            Column(
                                Modifier.weight(1f).clickable { onNumber(number + key) }.padding(vertical = 8.dp),
                                horizontalAlignment = Alignment.CenterHorizontally
                            ) {
                                Text(key, color = White, fontSize = 25.sp, fontWeight = FontWeight.Medium)
                                Text(letters, color = Muted, fontSize = 9.sp, letterSpacing = 1.sp)
                            }
                        }
                    }
                }
                Spacer(Modifier.height(8.dp))
                Box(
                    Modifier.size(62.dp).background(
                        Brush.linearGradient(listOf(Color(0xFF1CE0B2), Color(0xFF13A887))),
                        CircleShape
                    ).clickable { onCall() },
                    contentAlignment = Alignment.Center
                ) {
                    Icon(Icons.Default.Call, contentDescription = "Llamar", tint = Navy, modifier = Modifier.size(26.dp))
                }
                Spacer(Modifier.height(8.dp))
                Text("Solo podrás llamar a usuarios registrados", color = Muted, fontSize = 10.sp, textAlign = TextAlign.Center)
            }
        }
        Spacer(Modifier.height(16.dp))
        Row(
            Modifier.fillMaxWidth().background(Panel2, RoundedCornerShape(16.dp)).padding(14.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Icon(Icons.Default.Call, contentDescription = null, tint = Cyan)
            Spacer(Modifier.width(10.dp))
            Column {
                Text("Sin saldo telefónico", color = White, fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
                Text("Llamadas entre usuarios a través de Internet", color = Muted, fontSize = 11.sp)
            }
        }
    }
}

@Composable
private fun ChatsScreen() {
    var query by remember { mutableStateOf("") }
    Column {
        Text("Mensajes", color = White, fontSize = 25.sp, fontWeight = FontWeight.Bold)
        Text("Tus conversaciones aparecerán aquí", color = Muted, fontSize = 13.sp)
        Spacer(Modifier.height(18.dp))
        Surface(color = Panel, shape = RoundedCornerShape(16.dp), modifier = Modifier.fillMaxWidth()) {
            BasicTextField(
                value = query, onValueChange = { query = it },
                modifier = Modifier.fillMaxWidth().padding(16.dp),
                singleLine = true,
                decorationBox = { inner ->
                    if (query.isEmpty()) Text("Buscar conversaciones", color = Muted)
                    inner()
                },
                textStyle = TextStyle(color = White, fontSize = 14.sp)
            )
        }
        EmptyState("Aún no hay mensajes", "Cuando inicies una conversación con otro usuario BC Connect, aparecerá aquí.", Icons.Default.Chat)
    }
}

@Composable
private fun ContactsScreen(onOpenDialer: () -> Unit) {
    Column {
        Text("Contactos", color = White, fontSize = 25.sp, fontWeight = FontWeight.Bold)
        Text("Encuentra a otros usuarios de BC Connect", color = Muted, fontSize = 13.sp)
        EmptyState("Tu agenda está lista", "La búsqueda de usuarios y sincronización de contactos se activará al conectar el servicio de cuentas.", Icons.Default.Person)
        Spacer(Modifier.height(12.dp))
        OutlinedButton(onClick = onOpenDialer, modifier = Modifier.fillMaxWidth()) {
            Text("Abrir teclado telefónico", color = Cyan)
        }
    }
}

@Composable
private fun HistoryScreen() {
    Column {
        Text("Actividad", color = White, fontSize = 25.sp, fontWeight = FontWeight.Bold)
        Text("Llamadas y mensajes recientes", color = Muted, fontSize = 13.sp)
        EmptyState("Sin actividad todavía", "Aquí aparecerán tus llamadas y conversaciones cuando el servicio esté conectado.", Icons.Default.History)
    }
}

@Composable
private fun EmptyState(title: String, body: String, icon: androidx.compose.ui.graphics.vector.ImageVector) {
    Column(Modifier.fillMaxWidth().padding(top = 48.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        Box(Modifier.size(76.dp).background(Panel2, CircleShape), contentAlignment = Alignment.Center) {
            Icon(icon, contentDescription = null, tint = Cyan, modifier = Modifier.size(32.dp))
        }
        Spacer(Modifier.height(16.dp))
        Text(title, color = White, fontSize = 17.sp, fontWeight = FontWeight.SemiBold)
        Spacer(Modifier.height(7.dp))
        Text(body, color = Muted, fontSize = 12.sp, textAlign = TextAlign.Center, lineHeight = 18.sp)
    }
}
