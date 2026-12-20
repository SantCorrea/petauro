# Petauro

Petauro es un videojuego 3D de supervivencia para Windows, desarrollado en Godot 4.7.1. Su visión combina un mundo procedural con la simulación de colonias de petauros. El prototipo actual permite explorar un bosque generado por regiones y recoger tres clases de recursos.

## Requisitos

- Windows y Godot 4.7.1.
- Un equipo compatible con la configuración gráfica actual del proyecto (Forward Plus y Direct3D 12).

## Desarrollo local

1. Clona el repositorio.
2. Abre Godot 4.7.1 y selecciona **Importar** para abrir `game/project.godot`.
3. Deja que Godot importe los recursos. La carpeta `game/.godot/` se genera localmente y no se versiona.
4. Pulsa **F5** para ejecutar la escena principal. Usa **WASD** para moverte, el **ratón** para orientar la cámara, **Espacio** para saltar, **E** para recoger, **F6** para guardar y **F9** para cargar. **Esc** libera el ratón y un clic izquierdo lo captura de nuevo. La partida guardada también se carga al iniciar.

Si el ejecutable de Godot está disponible en `PATH`, puedes abrir el editor desde la raíz del repositorio con:

```powershell
godot --path game --editor
```

## Estructura actual

- `game/`: proyecto Godot, recursos y futuro código del juego.
- `game/project.godot`: configuración existente del proyecto.
- `game/scenes/`: escena principal y escena del personaje.
- `game/world/`: datos procedurales, streaming y geometría provisional.
- `game/systems/`: interacción, inventario y persistencia.
- `game/scripts/`: movimiento del personaje y coordinación de la escena principal.
- `game/tests/`: pruebas y benchmark ejecutables con Godot headless.
- `docs/native-generation.md`: contrato de datos y plan para un futuro núcleo nativo.
- `AGENTS.md`: reglas de ingeniería para trabajar en el repositorio.

## Bosque provisional

`WorldStreamer` expone en el inspector la semilla, el tamaño de región, la resolución de la malla y el radio de carga. La generación de datos ocurre en un hilo; la malla y los nodos se montan en el hilo principal, una región a la vez. El HUD muestra regiones activas, regiones generadas, tiempos de datos y malla y tiempo de fotograma. Los árboles son grandes respecto al personaje y dejan corredores abiertos. Los árboles y recursos son geometría provisional: su representación puede cambiarse por GLB sin tocar `RegionGenerator`.

Al ejecutar con **F5**, comprueba visualmente los límites entre regiones, la visibilidad de las colinas desde abajo, el desplazamiento y salto sobre pendientes, los corredores entre árboles, la legibilidad del HUD y la respuesta de la cámara. El brazo de cámara evita obstáculos cercanos y los troncos tienen colisión. El guardado conserva la posición, el inventario y los recursos recogidos; **F9** actualiza de inmediato los recursos visibles de las regiones activas cuando la semilla no cambia.

## Pruebas y benchmark

Desde la raíz del repositorio, sustituye `godot` por la ruta local del ejecutable si no está en `PATH`:

```powershell
godot --headless --path game --script res://tests/test_world.gd
godot --headless --path game --script res://tests/test_player_controls.gd
godot --headless --path game --script res://tests/benchmark_generation.gd
godot --headless --path game --script res://tests/benchmark_runtime.gd
godot --headless --path game --quit-after 180
```

La prueba cubre semilla, fronteras, recolección única, guardado y carga, revisita de región y liberación de una región descargada. Los benchmarks miden generación, montaje y tiempo de proceso headless; este último no representa el rendimiento gráfico real. El guardado normal usa `user://petauro_save.json`.

## Convenciones iniciales

Mantén los sistemas de mundo, supervivencia y colonias en módulos con responsabilidades claras. Usa GDScript tipado y semillas explícitas para que la generación procedural y las simulaciones puedan reproducirse. Agrega pruebas para la lógica que no dependa de la escena cuando se implemente y valida los cambios en Godot 4.7.1 para Windows. Perfila antes de optimizar; considera código nativo en C solo cuando las mediciones justifiquen su costo.
