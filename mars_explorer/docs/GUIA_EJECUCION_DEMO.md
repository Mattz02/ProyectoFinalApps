# Mars Explorer — guía de ejecución y demo

**Entrega: 8 de diciembre de 2026.** Usa el APK M07 en Android. P0 sirve como respaldo, pero no incluye presupuesto ni comparación.

## Abrir y ejecutar

En una terminal **del escritorio** (no por SSH ni desde OpenCode). Ajusta `ANDROID_HOME` y la ruta a Flutter si tu instalación de CachyOS usa otras ubicaciones. Si solo vas a usar el APK y ya tienes ADB, no necesitas Flutter. Para listar los AVD usa `emulator -list-avds`; si el nombre cambia, usa el de tu equipo.

```bash
export ANDROID_HOME="$HOME/Android/Sdk"
export PATH="$HOME/Fluttersdk/flutter/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
LIBGL_ALWAYS_SOFTWARE=1 emulator -avd Medium_Phone_API_37.0 -no-audio -no-snapshot -gpu host -feature -Vulkan
```

Deja abierta la terminal. No uses `-wipe-data` ni abras una segunda instancia si `adb devices` ya lista el emulador. En **otra** terminal, repite los `export` y ejecuta lo siguiente; sustituye `emulator-5554` por lo que muestra `adb devices -l` si fuese distinto:

```bash
adb devices -l
timeout 120 adb -s emulator-5554 wait-for-device
timeout 120 bash -c 'until [ "$(adb -s emulator-5554 shell getprop sys.boot_completed | tr -d "\r")" = 1 ]; do sleep 2; done'
cd "$HOME/MarsExplorer-Presentacion/APK"
sha256sum -c MarsExplorer-M07-52a028d-release.apk.sha256
adb -s emulator-5554 install -r MarsExplorer-M07-52a028d-release.apk
adb -s emulator-5554 shell am start -W -n com.example.explorador_marte/.MainActivity
```

Para ejecutar **desde fuente**, abre en VS Code **Archivo → Abrir carpeta** y elige `mars_explorer` dentro de tu clon (contiene `pubspec.yaml`). Con la extensión Flutter, escoge Android y pulsa F5, o ejecuta en la terminal integrada, con los mismos `export`, desde la raíz del clon:

```bash
cd mars_explorer
flutter --version                      # 3.47.5 / Dart 3.13.4
flutter pub get --enforce-lockfile    # añade --offline si la caché está completa
flutter devices
flutter run --no-pub -d emulator-5554
```

Vuelve a instalar M07 antes de presentar si ejecutaste debug. Si `install -r` falla por firma o por versión, **no desinstales** ni borres datos: conserva la instalación funcional y usa otro dispositivo si necesitas instalar otra variante. Ante `device offline`, espera la pantalla de inicio y comprueba `adb devices -l`; si no se recupera, reinicia el emulador desde el escritorio. Para apagarlo limpiamente: `adb -s emulator-5554 emu kill`. Para evitar cambios en archivos personales de shell, guarda los dos `export` en tu `~/.bashrc` solo si lo deseas.

Linux no es el destino de entrega. En `main`, `flutter run -d linux` falla al inicializar la fábrica de sqflite. Usa Android para la defensa.

## Preparar dos expediciones de referencia

1. En **Explorar → Curiosity → Planificar**, nombra la ruta **Demo Gale A**. Con **Añadir puntos** activo, toca tres posiciones separadas cerca del centro de la retícula. Confirma tres marcadores y distancias por tramo. Guarda.
2. Vuelve al explorador de **Curiosity** y crea **Demo Gale B** del mismo modo, dejando una separación diferente. Guarda y comprueba que ambas estén en **Expediciones**. Si ya existen, reutilízalas. No hace falta repetir coordenadas ni distancias exactas.

## Demo offline (4–6 min)

1. Activa modo avión y apaga Wi‑Fi en Android, no en el anfitrión. `adb -s emulator-5554 shell dumpsys connectivity | grep 'Active default network'` debe indicar `none`.
2. Abre **Perseverance** y toca un punto de paso de la lista o del mapa. Muestra sol, coordenadas, fuente y la diferencia entre campos reportados y estimados. Cierra el detalle, arrastra y pellizca (mantén pulsado **Ctrl** mientras arrastras en la ventana del emulador para simular multitáctil); restablece el encuadre.
3. Cambia a **Curiosity**. Crea una ruta de tres puntos, invierte su orden y pulsa **Deshacer**; muestra total y tramos. Abre **Simular presupuesto de misión**, cambia la reserva y muestra el saldo modelado. Guarda.
4. En **Expediciones → Comparar**, selecciona Demo Gale A y B. Explica **B − A** con los mismos supuestos. La retícula no es un mapa satelital y el presupuesto no indica seguridad.
5. Cierra el proceso con `adb -s emulator-5554 shell am force-stop com.example.explorador_marte` y ábrelo con el comando anterior, todavía offline. Abre la ruta nueva, renómbrala, edita sus puntos y guarda. Cancela una eliminación, confirma que la fila sigue ahí y luego confirma la eliminación de **esa ruta**, no de las dos referencias.

## Video, respaldo y entrega

- En OBS, añade **Captura de ventana** y selecciona el emulador; prueba el micrófono. Oculta notificaciones y credenciales. Graba localmente (MKV; remultiplexa a MP4 si hace falta) y reproduce el archivo antes de entregar. En `~/MarsExplorer-Presentacion/Evidencia/` hay un video histórico de referencia; no lo presentes como grabación nueva.
- Si M07 no puede ejecutarse, verifica `MarsExplorer-P0-2d626df-release.apk.sha256`. Usa P0 en un dispositivo separado o recurre al video: P0 tiene el mismo identificador de aplicación. Demuestra solo exploración y CRUD si usas P0.
- Código: [main integrado](https://github.com/Mattz02/ProyectoFinalApps/tree/dce6c82ce7b714eac13a23b9c7c6f25f05f7a09a/mars_explorer), [PR #4](https://github.com/Mattz02/ProyectoFinalApps/pull/4) y [CI de main](https://github.com/Mattz02/ProyectoFinalApps/actions/runs/47969451938). Defensa y rúbrica: `evidencias/M09-checklist-defensa.md`. Proceso y ciencia: `spec/`, `docs/traceability.md`, `docs/arquitectura.md`, `docs/investigacion.md`, `docs/data_provenance.md`, `docs/bitacora_ia.md`, `docs/agent_evaluation.md`, `docs/mcp.md` y `docs/seguridad.md`. Tests: `test/`, `integration_test/` y `evidencias/M09-release-local.md`.
- En el portátil, después del merge, ejecuta `git switch main` y `git pull --ff-only origin main` desde un checkout limpio. Para los APK, el video y la presentación que no se publican, consulta la [transferencia privada en la auditoría](AUDITORIA_ENTREGA.md#transferencia-privada-al-portátil). Comparte solo los materiales autorizados; confirma acceso, contribuciones, licencia, redistribución y el requisito de `v1.0`. Mantén separado el respaldo privado `~/MarsExplorer-Recovery/`.
