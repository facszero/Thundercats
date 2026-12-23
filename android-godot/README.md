# ThunderCats · Patrulla del Cubil 1.1.0

Abrí `project.godot` en Godot 4.7.2. La escena principal es `res://thundercats/patrol.tscn`. El proyecto conserva la configuración existente de Android y Windows junto con un perfil Web para exportar el paquete.

Desde la raíz del repositorio, con Godot en el PATH y las plantillas Web instaladas, ejecutá

```sh
godot --headless --editor --path android-godot --import
godot --headless --path android-godot --export-pack Web ../web/index.pck
```

Si cambia el tamaño del paquete, actualizá el valor de `index.pck` en `web/index.html` con su tamaño en bytes. Conservá los controles, la música y el epílogo del navegador en `web/`.

La etiqueta corresponde a la versión web. El perfil Android Debug conserva sus opciones anteriores. Esta entrega no incluye un APK nuevo.

[Volver a la guía del juego](../README.md)
