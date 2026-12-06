# Mars Explorer

Explorador educativo offline de las trayectorias históricas de **Perseverance (Jezero)** y **Curiosity (Gale–Mount Sharp)**. Incluye mapa esquemático interactivo, puntos de paso y detalle con procedencia de NASA/JPL-Caltech · MMGIS. No es un producto oficial, un instrumento de navegación ni una evaluación del terreno. Planificación y persistencia de expediciones corresponden a M05–M06 y aún no están implementadas.

## Ejecutar desde un checkout limpio

Desde `mars_explorer/`, con Flutter **3.47.5** (Dart **3.13.4**) y Python 3:

```bash
python3 -B scripts/rover_snapshots.py --fetch
python3 -B scripts/rover_snapshots.py
flutter pub get --enforce-lockfile
flutter devices
flutter run -d <ID_ANDROID> --no-pub
```

`--fetch` descarga los cuatro archivos desde las URL oficiales fijadas en `assets/manifest.json`. La verificación compara bytes, SHA-256 y estructura. Si NASA cambia un archivo, la adquisición **falla sin reemplazar las copias locales ni actualizar el manifiesto**; se debe obtener la instantánea fijada o revisar y autorizar una nueva. Los originales no están rastreados mientras sus condiciones de redistribución no estén confirmadas. El APK compilado utiliza únicamente los datos empaquetados y funciona sin conexión.

```bash
dart format --output=none --set-exit-if-changed lib test scripts
flutter test --no-pub test/architecture_test.dart
flutter analyze --no-pub --fatal-infos
flutter test --no-pub --coverage
flutter build apk --debug --no-pub
```

El APK local se genera en `build/app/outputs/flutter-apk/app-debug.apk`. No publicarlo si incluye instantáneas con derechos pendientes. Linux es una opción de desarrollo; Android es la entrega. En macOS se usa un **emulador Android**, no se requiere compilar para el escritorio macOS.

- [Procedencia, crédito y condiciones de los datos](docs/data_provenance.md)
- [Configuración de macOS, Android y Claude Code](docs/claude_handoff.md)
- [Arquitectura](docs/arquitectura.md) · [Especificación](spec/spec.md) · [Estado y verificación](docs/progress.md)
