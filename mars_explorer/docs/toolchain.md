# Toolchain verificado — M01

El repo Git (`git rev-parse --show-toplevel`) es `ProyectoFinalApps/`; la app vive en `mars_explorer/`. Ejecutar los comandos Flutter desde la app.

| Componente | Versión/decisión |
|---|---|
| Flutter/Dart | Flutter estable 3.47.5, framework `6a19cca56475dbfba1478ee68d7bd0c2ef891da1`, Dart 3.13.4, DevTools 2.60.0. Versiones del SDK existente, sin actualización. |
| SDK Android | Plataforma 36, build-tools 36.0.0 y NDK 28.2.13676358 instalados; las licencias aparecen aceptadas en `flutter doctor -v`. |
| Gradle/Java | Wrapper 9.3.1, Android Gradle Plugin 9.1.0, destino Java/Kotlin 17. Flutter local seleccionó Android Studio JBR 25.0.4.1; CI propone Temurin 25 (mismo major, diferente distribución/patch). Flutter genera los archivos de wrapper ignorados según el SDK, mantiene la versión declarada en `gradle-wrapper.properties`. |
| Automatización asistida | OpenCode 2.3.2, [Dart MCP](mcp.md) 1.2.2; Spec Kit CLI 1.2.0 sin integración inicializada, `spec/` canónico. |

## Dependencias

| Paquete directo añadido | Versión resuelta | Necesidad y verificación |
|---|---|---|
| `provider` | `6.1.5+1` | Estado/inyección MVVM futuros. MIT; pub.dev y puntero al repositorio `rrousselGit/provider`; release 2025-08. |
| `sqflite` | `2.4.6` | Adaptador SQLite Android futuro. BSD-2-Clause; repo `tekartik/sqflite`, release 2026-11; mínimo declarado Flutter 3.44 / Dart ^3.12. Se resolvió `sqflite_android` 2.4.6. |
| `path` | `1.9.1` | Ya transitivo; directo para normalizar rutas en el guard y para ruta SQLite futura. BSD-3-Clause, Dart `core`, release 2024-10. |
| `analyzer` (dev) | `14.7.0` | AST para inspeccionar directivas reales y variantes condicionales, no regex frágiles ni paquete en runtime. BSD-3-Clause; repositorio SDK Dart, release 2026-10 y requisito Dart ^3.13. |
| `integration_test` (dev) | SDK Flutter 3.47.5 (`0.0.0` interno en el lock) | Pruebas Android de extremo a extremo futuras. Provisto por el SDK, no es una release separada. |

Fuentes consultadas el 6 dic. 2026: [Pub API](https://pub.dev/api/), páginas de licencia respectivas, lockfile y lectura de manifiestos instalados con MCP. La API de advisories de pub.dev devolvió cero registros para los cuatro paquetes directos alojados; no prueba ausencia de vulnerabilidades ni cubre transitivos o Gradle. No se adoptó FFI ni se afirma SQLite en Linux. Provider y sqflite están resueltos, no usados por el contador.

## Checks reproducibles

```bash
flutter --version
git ls-files --error-unmatch pubspec.lock
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test scripts
flutter test --no-pub test/architecture_test.dart
flutter analyze --no-pub --fatal-infos
flutter test --no-pub --coverage
flutter build apk --debug --no-pub
```

El guard analiza la sintaxis Dart de todos los archivos de `lib/`, incluida la raíz y archivos no alcanzables desde ella. Valida imports/exports alternativos y `part` por URI, normaliza rutas, permite en dominio solo `dart:async`, `dart:collection`, `dart:core`, `dart:math`, `dart:typed_data` además de su propia capa. Rechaza `part of` nominal, que no tiene un destino comprobable por URI. No sustituye el análisis semántico, revisión SOLID, sandbox o verificación de dependencias transitivas externas. Por ahora solo se extrae la presentación del contador; `domain/` y `data/` se materializan al primer archivo real aprobado.

## CI instalado localmente; ejecución remota pendiente

El supervisor revisó el [borrador](ci.workflow.yml) y lo instaló manualmente en [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) de la raíz Git. Se verificó igualdad byte a byte. No se ampliaron permisos del agente. El archivo está local, sin commit ni push; **no hay ejecución remota atribuible al cambio**. Los tres SHA de acciones oficiales se resolvieron vía GitHub API (`actions/checkout:v6`, `actions/setup-java:v5`, `actions/upload-artifact:v6`); el archivo Flutter Linux se comprueba con el digest del [manifiesto de releases oficial](https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json). Ubuntu 24.04, JDK major 25 y paquetes SDK no son una imagen hermética. El primer run requiere validar instalaciones/licencias y que los artefactos realmente se publican. El job solicita `contents: read`, no persiste credenciales, y nunca dispara `pull_request_target`. El APK debug de un PR no es candidato de release.
