# BipWay Frontend

Aplicación móvil del pasajero para el sistema de transporte BipWay. **Versión 1.1.0** (nombre en el celular: **BipWay**).

**Paradigma:** El pasajero **emite** QR y NFC — el validador del chofer **lee** y el backend procesa el cobro.

Esta app es **exclusiva de pasajeros**. Chofer y admin usan la app dedicada `validador_flutter` (BipWay Empresas); si existe una sesión persistida legada de chofer/admin, se descarta al arrancar.

## Novedades 1.1.0

- Manejo correcto de 401: "Tu sesión expiró. Inicia sesión nuevamente." al vencer el token y redirect siempre al login.
- Versión visible en pantalla de información de la app (1.1.0).
- Limpieza de código legado: eliminado el modo chofer/admin de esta app (pantallas y servicios); el frontend queda solo pasajero.
- Rediseño del sistema de deuda: tope de **$12.000** (deuda ≤ tope puede seguir viajando; al superarlo se bloquea el abordaje hasta pagar la totalidad). El login nunca se bloquea por deuda.
- Navegación simplificada a **3 pestañas** (se eliminó la pestaña Historial; los movimientos viven en Billetera).

## Stack

- **Flutter 3.44+** — Framework multiplataforma
- **Dart 3.12+** — Lenguaje de programación
- **Material 3** — Sistema de diseño UI
- **SQLite (sqflite)** — Persistencia local (cola NFC)
- **NFC nativo Kotlin** — Emisión NFC HCE vía MethodChannel
- **qr_flutter** — Generación de códigos QR
- **geolocator** — GPS
- **permission_handler** — Gestión de permisos (cámara, NFC, ubicación)

## Requisitos previos

- Flutter SDK 3.44 o superior
- Android Studio (para emuladores)
- Un dispositivo físico con NFC (para pruebas NFC)

## Instalación

```bash
cd frontend
flutter pub get
```

## Ejecución

```bash
# Emulador Android
flutter run

# Dispositivo físico
flutter run --release

# Web (solo para pruebas de UI)
flutter run -d chrome
```

## Configuración de red

Editar `lib/config/api_config.dart`:

```dart
class ApiConfig {
  // Emulador Android
  static const String baseUrl = 'http://10.0.2.2:5000';

  // Windows/Web
  static const String baseUrl = 'http://localhost:5000';

  // Dispositivo físico (reemplazar con tu IP)
  static const String baseUrl = 'http://192.168.1.100:5000';
}
```

## Login

La app Frontend usa el endpoint `/api/login/pasajero` que solo busca en la tabla `usuarios` y exige correo verificado. Esto asegura que solo pasajeros puedan autenticarse en esta app.

## Deuda (tope $12.000)

- El saldo puede quedar negativo (= deuda) si el viaje no se escanea al bajar.
- **Deuda ≤ $12.000:** el pasajero puede seguir abordando; home muestra una alerta ámbar con el monto y acceso al detalle (`DeudaScreen`).
- **Deuda > $12.000:** la cuenta queda suspendida para abordar (alerta roja); solo se reactiva al pagar **la totalidad** (saldo ≥ 0) mediante recargas Fintoc.
- El login **nunca** se bloquea por deuda: el pasajero siempre puede entrar a la app para recargar.

## Estructura del proyecto

```
frontend/
├── lib/
│   ├── main.dart                    # Entry point (arranca sync NFC + app)
│   ├── config/
│   │   └── api_config.dart          # URL del backend
│   ├── screens/
│   │   ├── login_screen.dart        # Login de pasajero
│   │   ├── register_screen.dart     # Registro de pasajero
│   │   ├── verificacion_email_screen.dart # Verificación de correo post-registro
│   │   ├── cuenta_suspendida_screen.dart  # Cuenta suspendida
│   │   ├── onboarding_screen.dart   # Tutorial de primera vez
│   │   ├── permisos_screen.dart     # Permisos (cámara, NFC, GPS)
│   │   ├── main_screen.dart         # Shell con 3 pestañas (solo pasajero)
│   │   ├── home_screen.dart         # Billetera: saldo, movimientos, alerta deuda
│   │   ├── movimientos_screen.dart  # Historial de movimientos de saldo
│   │   ├── saldo_screen.dart        # Recarga de saldo (Fintoc + test)
│   │   ├── deuda_screen.dart        # Detalle de deuda y explicación
│   │   ├── estadisticas_screen.dart # Estadísticas del usuario
│   │   ├── mi_qr_screen.dart        # QR y NFC del pasajero (emisión)
│   │   ├── simulacion_screen.dart   # Simulación con 2 pestañas (subida/bajada)
│   │   └── nfc_test_screen.dart     # Prueba NFC (lector + cobro)
│   ├── services/
│   │   ├── auth_service.dart        # Login, registro, JWT, logout por rol legado
│   │   ├── api_client.dart          # HTTP con token
│   │   ├── saldo_service.dart       # Consulta de saldo
│   │   ├── recarga_service.dart     # Recarga (Fintoc + test)
│   │   ├── movimiento_service.dart  # Movimientos de saldo
│   │   ├── deuda_service.dart       # Consulta de deuda (shape suspension_deuda)
│   │   ├── qr_security.dart         # Firma HMAC del QR
│   │   ├── gps_service.dart         # Ubicación GPS
│   │   ├── scan_notification_service.dart # Notificación de escaneo
│   │   ├── nfc_service.dart         # NFC nativo (MethodChannel)
│   │   ├── nfc_hce_pasajero_service.dart  # Emisión NFC HCE (dormido, futuro)
│   │   ├── nfc_test_service.dart    # Servicio de prueba NFC
│   │   ├── nfc_bajada_api.dart      # Bajada directa para prueba NFC
│   │   ├── offline_service.dart     # Cola NFC local (dormida)
│   │   ├── local_database_service.dart # SQLite local (nfc_transactions + sync_log)
│   │   └── background_sync_service.dart # Sync de cola NFC (connectivity + timer)
│   ├── models/
│   │   └── usuario.dart             # Modelo de pasajero
│   ├── widgets/
│   │   ├── balance_card.dart        # Card de saldo
│   │   └── password_requirements.dart # Requisitos de contraseña
│   ├── utils/
│   │   ├── rut_validator.dart       # Validación de RUT (módulo 11)
│   │   └── password_validator.dart  # Validación de contraseña
│   └── formatters/
│       └── rut_formatter.dart       # Formateo de RUT chileno
├── android/                         # Configuración Android (permisos NFC + HCE)
├── web/                             # Build web
├── pubspec.yaml                     # Dependencias Flutter
└── test/                            # Tests (rut_validator + widget smoke)
```

## Pantallas

### Bottom Navigation: 3 pestañas

| Pestaña | Pantalla | Descripción |
|---------|----------|-------------|
| Billetera | `HomeScreen` | Saldo actual, botón recargar, movimientos recientes, alerta de deuda (con enlace a `DeudaScreen`) |
| Mi QR | `MiQrScreen` | QR del pasajero que se renueva periódicamente + NFC HCE (oculto, para futuro) |
| Simular | `SimulacionScreen` | 2 pestañas (Subida/Bajada) con QR y NFC de prueba |

**Nota sobre Historial:** antes existía una pestaña "Historial" de viajes; se eliminó por decisión de diseño. El historial de movimientos de saldo vive en Billetera (`MovimientosScreen`, accesible desde el home).

#### Mi QR (emisión del pasajero)
- Genera QR firmado con formato `BipWay|{user_id}|T{timestamp_iso8601_utc}|{hmac_firma}`
- **FLAG_SECURE** bloquea screenshots del QR
- El pasajero solo necesita mostrar el QR o acercar el teléfono al validador

#### Simulación (2 pestañas)
- **Subida**: Genera QR/NFC con nodo aleatorio (1–500). El chofer lee para crear viaje simulado.
- **Bajada**: Genera QR/NFC con nodo superior al de subida. El chofer lee para cerrar el viaje y cobrar.
- NFC se activa automáticamente según la pestaña activa.

### Chofer y Admin

No usan el frontend — usan la app `validador_flutter` (BipWay Empresas). El admin gestiona personal, **reportes diarios (JSON + PDF)** y **buses/patentes** desde el validador.

## Flujo del paradigma

```
┌──────────────┐      ┌──────────────┐      ┌──────────────┐
│   PASAJERO   │      │   VALIDADOR  │      │   BACKEND    │
│  (frontend)  │      │  (validador) │      │   (API)      │
└──────┬───────┘      └──────┬───────┘      └──────┬───────┘
       │                     │                     │
       │  1. Login           │                     │
       │────────────────────►│                     │
       │                     │                     │
       │  2. Emite QR/NFC    │                     │
       │   (BipWay|user|T)   │                     │
       │─ ─ ─ ─ ─ ─ ─ ─ ─ ►│                     │
       │                     │  3. Lee QR/NFC      │
       │                     │  Extrae user_id     │
       │                     │                     │
       │                     │  4. POST /viaje/    │
       │                     │     subida o bajada │
       │                     │────────────────────►│
       │                     │                     │
       │                     │  5. Calcula tarifa  │
       │                     │  Procesa cobro      │
       │                     │◄────────────────────│
       │                     │                     │
       │  6. Saldo actualizado│                    │
       │◄────────────────────│                     │
```

## NFC — Cómo funciona

- El código NFC del pasajero (HCE nativo Kotlin vía MethodChannel) está **conservado pero dormido** a propósito: la activación automática al login está comentada hasta que se implemente el flujo completo.
- El validador es el que **lee** NFC en el bus (lector ACR1552U); el cobro real lo calcula el backend/validador.
- La cola local NFC (`nfc_transactions` en SQLite) existe para futuras mejoras offline del pasajero.

## Funcionalidades clave

### Cobro por nodos
~180 checkpoints GPS con densidad variable (ciudad vs ruta abierta):
```
Viaje real: suma acumulada (ciudad $7.27 / abierto $58.18 por nodo)
Simulación: nodos × $58.18
siempre: tarifa = max(total, $800)
```

### Offline (cola NFC, dormida)
- Solo persiste eventos NFC locales (`nfc_transactions`) + log de sync.
- `background_sync_service` reintenta al recuperar red (connectivity listener + timer de 5 min), sin workmanager.
- El endpoint de sync es `POST /api/viaje/bajada`. No existe cola de viajes ni recargas offline (Fintoc requiere internet).

### Permisos
- La app solicita permisos de cámara, NFC y ubicación en `PermisosScreen`.
- Los permisos se verifican antes de navegar al `MainScreen`.

## Dependencias principales

| Paquete | Versión | Uso |
|---------|---------|-----|
| `http` | ^1.2.0 | Comunicación con backend |
| `geolocator` | ^11.0.0 | GPS |
| `sqflite` | ^2.3.0 | SQLite local (cola NFC) |
| `shared_preferences` | ^2.2.0 | Persistencia de sesión |
| `intl` | ^0.20.2 | Formateo de moneda CLP |
| `qr_flutter` | ^4.1.0 | Generación de QR |
| `connectivity_plus` | ^6.0.3 | Detección de red (sync NFC) |
| `permission_handler` | ^11.0.0 | Gestión de permisos |
| `url_launcher` | ^6.2.0 | Enlaces externos (Fintoc) |
| `crypto` | ^3.0.3 | Firma HMAC del QR |

## Tests

```bash
cd frontend

# Análisis estático
flutter analyze

# Tests unitarios
flutter test
```

## Generar APK

```bash
cd frontend
flutter build apk --release
```

El APK se genera en `build/app/outputs/flutter-apk/app-release.apk`.

## Licencia

Proyecto de tesis — Universidad del Bío-Bío, 2026.
