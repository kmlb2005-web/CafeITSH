# Cafetería ITSH — Frontend Flutter

Aplicación Flutter del sistema de pedidos anticipados de la cafetería del ITSH.
Un solo proyecto genera tres artefactos (spec 018):

| Artefacto | Roles | Comando |
|---|---|---|
| APK Android | CLIENTE | `flutter build apk` |
| PWA del cliente | CLIENTE | `flutter build web --dart-define=MODO_APP=cliente` |
| Panel interno | ADMIN, CAJA, COCINA | `flutter build web --dart-define=MODO_APP=panel` |

Sin `MODO_APP`, la app nativa se comporta como la del cliente y la web como el
panel interno. Cada plataforma rechaza tras el login el rol que no le
corresponde; la autorización real por rol sigue en el backend.

## Desarrollo

```powershell
flutter pub get

# Panel interno en Chrome (API en localhost:8081)
flutter run -d chrome --web-port 5173

# PWA del cliente en Chrome
flutter run -d chrome --web-port 5174 --dart-define=MODO_APP=cliente

# App Android en emulador (API en 10.0.2.2:8081 por defecto)
flutter run -d emulator-5554
```

Dispositivo físico Android: apunta a la IP del equipo que corre el backend.

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8081
```

La URL base se centraliza en `lib/config/configuracion_api.dart` y siempre se
puede sobrescribir con `--dart-define=API_BASE_URL=...`.

## Calidad

```powershell
dart format .
flutter analyze
flutter test
```
