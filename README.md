# ThunderCats · Patrulla del Cubil

Versión **1.1.0** de Fernando Cañete. Campaña de 14 niveles en Godot 4.7.2, con cuatro héroes jugables, tramos a pie y en el ThunderTank, y un epílogo tras la batalla final.

- [Jugar la campaña](https://thundercats-thundertank-facs.facs-zero.chatgpt.site/) desde el nivel 1.
- [Abrir el modo de pruebas](https://thundercats-thundertank-facs.facs-zero.chatgpt.site/?modo=pruebas) para elegir el nivel de inicio.

Antes de elegir héroe, seleccioná Fácil (original) o Difícil. En Difícil hay el triple de enemigos comunes y los jefes tienen el doble de energía. Monkian en su nave del nivel 1 conserva su energía original. La selección sigue vigente al reintentar o avanzar de nivel.

## Probar la versión web en local

Desde la raíz del repositorio, con Python 3 instalado, ejecutá

```sh
python -m http.server 8000 --bind 127.0.0.1 --directory web
```

Abrí [la campaña](http://127.0.0.1:8000/) o [el selector de niveles](http://127.0.0.1:8000/?modo=pruebas). El navegador debe cargar el juego desde el servidor local para leer los archivos del motor.

## Archivos del juego

- [web/](web/) contiene la versión web publicada completa, incluida la música, los controles táctiles, el epílogo y el paquete de Godot.
- [android-godot/](android-godot/) contiene el proyecto editable. Abrí [project.godot](android-godot/project.godot) en Godot 4.7.2. Los recursos y las escenas de la campaña están en [thundercats/](android-godot/thundercats/).
- [Dirección de arte](DIRECCION-DE-ARTE.md) reúne las pautas visuales del proyecto.

La etiqueta `v1.1.0` corresponde a la revisión de Sites `6594f946a9f5fb24f2cdf052f71d159ab69ce1c5`. El código fuente y la copia web se sincronizaron para esta entrega. Los cambios posteriores de Sites requieren una nueva sincronización.

## Material anterior

Se conservaron los archivos históricos de Gordian, incluidos `dist/`, los scripts de Node y la configuración de GitHub Pages. La documentación anterior está en [Gordian web](docs/gordian-web.md) y [Gordian Android](docs/gordian-android.md).
