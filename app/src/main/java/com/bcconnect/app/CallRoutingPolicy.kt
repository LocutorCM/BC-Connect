package com.bcconnect.app

/**
 * Política central de enrutamiento.
 *
 * BC_USER_CALLS se podrán conectar por WebRTC cuando exista backend de señalización.
 * PSTN se mantiene cerrado salvo que un proveedor demuestre una ruta gratuita y compatible.
 * Esta política evita que un número convencional termine accidentalmente en un proveedor de pago.
 */
sealed interface CallDestination {
    data class BCConnectUser(val username: String) : CallDestination
    data class PhoneNumber(val e164: String) : CallDestination
}

enum class CallRouteStatus {
    READY_FOR_WEBRTC,
    FREE_ROUTE_NOT_AVAILABLE,
    INVALID_DESTINATION
}

data class CallRouteDecision(
    val status: CallRouteStatus,
    val explanation: String
)

object CallRoutingPolicy {
    fun evaluate(destination: CallDestination, verifiedFreePstnRouteAvailable: Boolean = false): CallRouteDecision {
        return when (destination) {
            is CallDestination.BCConnectUser -> {
                if (destination.username.isBlank()) {
                    CallRouteDecision(CallRouteStatus.INVALID_DESTINATION, "Escribe el nombre de usuario de BC Connect.")
                } else {
                    CallRouteDecision(
                        CallRouteStatus.READY_FOR_WEBRTC,
                        "La llamada entre usuarios usará WebRTC cuando el servicio de señalización esté configurado."
                    )
                }
            }
            is CallDestination.PhoneNumber -> {
                if (!destination.e164.matches(Regex("^\\+[1-9]\\d{7,14}$"))) {
                    CallRouteDecision(CallRouteStatus.INVALID_DESTINATION, "El número debe estar en formato internacional, por ejemplo +526461234567.")
                } else if (!verifiedFreePstnRouteAvailable) {
                    CallRouteDecision(
                        CallRouteStatus.FREE_ROUTE_NOT_AVAILABLE,
                        "No hay una ruta gratuita verificada. No se iniciará la llamada ni se generará ningún cargo."
                    )
                } else {
                    CallRouteDecision(
                        CallRouteStatus.READY_FOR_WEBRTC,
                        "Existe una ruta gratuita verificada; falta que el proveedor se integre y autorice esta llamada."
                    )
                }
            }
        }
    }
}
