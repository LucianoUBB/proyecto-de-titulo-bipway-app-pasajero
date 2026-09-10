# BipWay Frontend

Aplicación móvil del pasajero para el sistema de transporte BipWay.

**Paradigma:** El pasajero **emite** QR y NFC — el validador del chofer **lee** y el backend procesa el cobro.

## Stack

- **Flutter 3.44+** — Framework multiplataforma
- **Dart 3.12+** — Lenguaje de programación
- **Material 3** — Sistema de diseño UI
- **SQLite (sqflite)** — Persistencia local offline
- **nfc_manager** — Emisión NFC HCE (Host Card Emulation)
- **qr_flutter** — Generación de códigos QR
- **geolocator** — GPS en tiempo real
- **workmanager** — Sincronización en segundo plano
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

## Estructura del proyecto

```
frontend/
├── lib/
│   ├── main.dart                    # Entry point de la app
│   ├── config/
│   │   └── api_config.dart          # URL del backend
│   ├── screens/
│   │   ├── login_screen.dart        # Login
│   │   ├── register_screen.dart     # Registro de pasajero
│   │   ├── main_screen.dart         # Router por tipo de usuario + activación NFC automática
│   │   ├── home_screen.dart         # Home del pasajero (saldo, movimientos)
│   │   ├── mi_qr_screen.dart        # QR y NFC del pasajero (emisión)
│   │   ├── simulacion_screen.dart   # Simulación con 2 pestañas (subida/bajada)
│   │   ├── saldo_screen.dart        # Recarga de saldo (Fintoc + test)
│   │   ├── scanner_screen.dart      # Escaneo QR/NFC legacy
│   │   ├── viaje_activo_screen.dart # Estado del viaje en curso
│   │   ├── historial_screen.dart    # Historial de viajes
│   │   ├── estadisticas_screen.dart # Estadísticas del usuario
│   │   ├── deuda_screen.dart        # Alerta y pago de deuda
│   │   ├── movimientos_screen.dart  # Movimientos de saldo
│   │   ├── onboarding_screen.dart   # Tutorial de primera vez
│   │   ├── permisos_screen.dart     # Solicitud de permisos (cámara, NFC, GPS)
│   │   ├── admin_screen.dart        # Panel de administración
│   │   ├── reportes_screen.dart     # Reportes diarios
│   │   ├── configuracion_chofer_screen.dart
│   │   ├── tablet_chofer_screen.dart # Pantalla del chofer (landscape)
│   │   └── nfc_test_screen.dart     # Prueba NFC (reader + payment)
│   ├── services/
│   │   ├── auth_service.dart        # Login, registro, JWT
│   │   ├── saldo_service.dart       # Consulta de saldo
│   │   ├── recarga_service.dart     # Recarga (Fintoc + test)
│   │   ├── viaje_service.dart       # Subida, bajada, historial
│   │   ├── nfc_service.dart         # Lectura/escritura NFC (tags físicos)
│   │   ├── nfc_hce_pasajero_service.dart  # Emisión NFC HCE del pasajero ★ NUEVO
│   │   ├── nfc_test_service.dart    # Servicio de prueba NFC
│   │   ├── gps_service.dart         # Ubicación GPS
│   │   ├── tablet_service.dart      # Comunicación con tablet
│   │   ├── chofer_service.dart      # Jornadas del chofer
│   │   ├── deuda_service.dart       # Gestión de deudas
│   │   ├── reportes_service.dart    # Reportes admin
│   │   ├── movimiento_service.dart  # Historial de movimientos
│   │   ├── offline_service.dart     # Cola offline
│   │   ├── local_database_service.dart # SQLite local
│   │   ├── background_sync_service.dart # Sync automática
│   │   └── audit_local_service.dart # Auditoría local
│   ├── models/                      # Dataclasses (viaje, usuario, transaction)
│   ├── widgets/                     # Componentes reutilizables (balance_card, transaction_tile)
│   ├── data/
│   │   └── mock_data.dart           # Datos mock para pruebas
│   └── formatters/
│       └── rut_formatter.dart       # Formateo de RUT chileno
├── android/                         # Configuración Android (permisos NFC + HCE)
├── web/                             # Build web
├── pubspec.yaml                     # Dependencias Flutter
└── test/                            # Tests
```

## Pantallas por rol

### Pasajero (Bottom Navigation: 4 pestañas)

| Pestaña | Pantalla | Descripción |
|---------|----------|-------------|
| Billetera | `HomeScreen` | Saldo actual, botón recargar, movimientos recientes, alerta de deuda |
| Mi QR | `MiQrScreen` | QR con RUT que se renueva cada 30s + NFC HCE activado automáticamente |
| Historial | `HistorialScreen` | Lista de viajes realizados |
| Simular | `SimulacionScreen` | 2 pestañas (Subida/Bajada) con QR y NFC de prueba |

#### Mi QR (emisión del pasajero)
- Genera QR con formato `BipWay|{RUT}|T{timestamp}`
- NFC HCE se activa automáticamente al entrar a la pantalla
- El pasajero solo necesita mostrar el QR o acercar el teléfono al validador

#### Simulación (2 pestañas)
- **Subida**: Genera QR/NFC con nodo aleatorio (1–500). El chofer lee para crear viaje simulado.
- **Bajada**: Genera QR/NFC con nodo superior al de subida. El chofer lee para cerrar el viaje y cobrar.
- NFC se activa automáticamente según la pestaña activa.

### Chofer (tablet del validador)

No usa el frontend — usa la app `validador_flutter` dedicada.

### Admin

| Tab | Pantalla | Descripción |
|-----|----------|-------------|
| Admin | `AdminScreen` | Gestión de choferes, limpieza de datos |
| Reportes | `ReportesScreen` | Reportes diarios JSON y PDF |

## Flujo del paradigma

```
┌──────────────┐      ┌──────────────┐      ┌──────────────┐
│   PASAJERO   │      │   VALIDADOR  │      │   BACKEND    │
│  (frontend)  │      │  (validador) │      │   (API)      │
└──────┬───────┘      └──────┬───────┘      └──────┬───────┘
       │                     │                     │
       │  1. Login + auto NFC│                     │
       │────────────────────►│                     │
       │                     │                     │
       │  2. Emite QR/NFC    │                     │
       │   (BipWay|RUT|T)   │                     │
       │─ ─ ─ ─ ─ ─ ─ ─ ─ ►│                     │
       │                     │  3. Lee QR/NFC      │
       │                     │  Extrae RUT         │
       │                     │                     │
       │                     │  4. POST /viaje/    │
       │                     │     subida o bajada │
       │                     │     {rut_pasajero}  │
       │                     │────────────────────►│
       │                     │                     │
       │                     │  5. Auto-detecta    │
       │                     │  subida/bajada      │
       │                     │  Calcula tarifa     │
       │                     │  Procesa cobro      │
       │                     │◄────────────────────│
       │                     │                     │
       │  6. Saldo actualizado│                    │
       │◄────────────────────│                     │
```

## NFC — Cómo funciona

### Emisión NFC HCE (pasajero → validador)

1. **`NfcHcePasajeroService`** controla la emisión vía `MethodChannel` (`cl.luciano.frontend/nfc_hce_pasajero`).
2. Se activa automáticamente al hacer login (`MainScreen._activarNfcAutomatico()`).
3. Emite los datos formateados como `BipWay|{RUT}|T{timestamp}`.
4. El validador lee estos datos con su lector Kotlin nativo vía `IsoDep` y protocolo AID.

### NFC con el validador
- El pasajero **no necesita hacer nada** — solo mantener NFC activo.
- Al acercar el teléfono al validador, el lector Kotlin nativo detecta el tag y procesa el cobro.

## Funcionalidades clave

### Cobro por nodos
El sistema cobra por checkpoints GPS recorridos (1529 nodos en la ruta Chillán–Yungay):
```
tarifa = nodos_recorridos × $3.14
si nodos < 255 → tarifa = max(calculada, $800)
```

### NFC
- **Emisión HCE:** Emula un tag NFC con datos del pasajero (RUT).
- **Activación automática:** Se activa al login y al entrar a "Mi QR".
- **Formato:** `BipWay|{RUT}|T{timestamp}`

### Offline
- Las transacciones se guardan localmente en SQLite.
- `background_sync_service` sincroniza cada 15 minutos.
- Endpoints de sync: `POST /api/sync/subir`, `POST /api/sync/bajar`

### Permisos
- La app solicita permisos de cámara, NFC y ubicación en `PermisosScreen`.
- Los permisos se verifican antes de navegar al `MainScreen`.

## Dependencias principales

| Paquete | Versión | Uso |
|---------|---------|-----|
| `http` | ^1.2.0 | Comunicación con backend |
| `mobile_scanner` | ^7.2.0 | Escaneo QR |
| `nfc_manager` | ^3.5.0 | Emisión NFC HCE |
| `geolocator` | ^11.0.0 | GPS |
| `sqflite` | ^2.3.0 | SQLite local |
| `workmanager` | ^0.5.2 | Sync en segundo plano |
| `shared_preferences` | ^2.2.0 | Persistencia de sesión |
| `intl` | ^0.20.2 | Formateo de moneda CLP |
| `qr_flutter` | ^4.1.0 | Generación de QR |
| `connectivity_plus` | ^6.0.3 | Detección de red |
| `permission_handler` | ^11.0.0 | Gestión de permisos |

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
