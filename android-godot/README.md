# ThunderCats · Patrulla del Cubil para Android

Rama de pruebas para Android ARM64 a partir de la versión web 1.1.0. El paquete de prueba usa el identificador com.facszero.thundercats.prototype, código 110. Incluye música, epílogo y controles multitáctiles locales. El juego mantiene su encuadre de 1280 × 720 y reserva el espacio adicional de la pantalla para las manos.

## Compilación

Usá Godot 4.7.2 con la plantilla de depuración Android de la misma versión, JDK 17, el SDK de Android y una clave de depuración configurados en el editor. Creá la carpeta build y ejecutá desde android-godot

```sh
godot --headless --editor --import
godot --headless --export-debug "Android Debug" build/ThunderCats-1.1.0.apk
```

Para probar el encuadre en escritorio, ejecutá `godot --resolution 1600x720 -- --mobile`. En el teléfono, probá el salto doble mientras avanzás, los carriles al bajar del tanque, el especial y la vuelta al menú. El APK de depuración se genera localmente. Conservá la misma clave para instalar actualizaciones.

La versión web permanece en main y en la etiqueta v1.1.0.
