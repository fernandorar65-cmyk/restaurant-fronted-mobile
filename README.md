# restaurant-fronted-mobile

Versión móvil (Flutter) de `vue-projects/restaurant-frontend`, con interfaces para el comensal y el personal del restaurante. La integración con NestJS está en curso. Consulta la [cobertura de endpoints](docs/COBERTURA-ENDPOINTS.md).

## Requisitos

- Flutter 3.47+ (`brew install --cask flutter`)
- Android: Android Studio + SDK (`flutter doctor --android-licenses`)
- iOS: Xcode completo + CocoaPods (`brew install cocoapods`)

## Correr

```sh
flutter pub get
cp .env.example .env   # solo la primera vez
flutter run
```

La app lee su configuración de `.env`. Sin ese archivo no compila. Al cambiarlo, reinicia la app (`R` en la terminal).

| Variable | Valores |
| --- | --- |
| `API_ENV` | `mock` (datos de ejemplo, sin servidor), `local` (API NestJS en tu máquina, `npm run start:dev`) o `production` |
| `API_BASE_URL` | Opcional. Origen del servidor, por ejemplo `http://192.168.1.20:3000` para un teléfono físico. No se usa en `mock` |
| `PUBLIC_WEB_URL` | Opcional. Origen de los enlaces de los QR de mesa |

En modo local, Android emulado usa `10.0.2.2:3000` y las demás plataformas `localhost:3000`. Un `--dart-define` con el mismo nombre tiene prioridad sobre `.env`.

### Modo demo

Con `API_ENV=mock`, la app responde sus propias peticiones con los datos de `lib/mock/`. Se guardan en memoria: el comensal y el dueño comparten los mismos pedidos, y todo vuelve al inicio al reiniciar la app.

| Entrar como | Dónde | Cuenta |
| --- | --- | --- |
| Dueño | Portal > "Probar con una cuenta demo" > Propietario | `admin@restaurant.com` / `admin1234` |
| Mesero, cocina, caja | El mismo panel | `mozo@`, `cocina@`, `caja@restaurant.com` / `demo1234` |
| Comensal con cuenta | Iniciar sesión > "Entrar con la cuenta demo" | `cliente@demo.com` / `cliente1234` |
| Comensal invitado en una mesa | Inicio > "Entrar a la mesa demo sin QR" | Sin cuenta |

## Estructura

Ver [docs/ARQUITECTURA.md](docs/ARQUITECTURA.md) (equivalencias Vue → Flutter y convenciones) y
[docs/contracts/](docs/contracts/) (API de datos de cada módulo).

## Diferencias con la versión web

- Escáner de QR de mesa con la cámara (inicio del comensal).
- Diálogos como hojas inferiores; tablas como tarjetas; arrastrar y soltar reemplazado por botones.
- Sin selector de archivos: imagen de producto por URL y comprobante de transferencia simulado.
- Cola de cocina portada pero apagada, igual que en web (`core/config/features.dart`).
