# Petauro

Petauro es un videojuego 3D de supervivencia para Windows, desarrollado en Godot 4.7.1. Su visión combina un mundo procedural con la simulación de colonias de petauros. El proyecto está en su etapa inicial: `game/` contiene la configuración base de Godot y todavía no tiene una escena principal ni sistemas de juego implementados.

## Requisitos

- Windows y Godot 4.7.1.
- Un equipo compatible con la configuración gráfica actual del proyecto (Forward Plus y Direct3D 12).

## Desarrollo local

1. Clona el repositorio.
2. Abre Godot 4.7.1 y selecciona **Importar** para abrir `game/project.godot`.
3. Deja que Godot importe los recursos. La carpeta `game/.godot/` se genera localmente y no se versiona.
4. Abre o crea las escenas y scripts desde el editor. Todavía no hay una escena principal configurada para ejecutar el juego con **F5**.

Si el ejecutable de Godot está disponible en `PATH`, puedes abrir el editor desde la raíz del repositorio con:

```powershell
godot --path game --editor
```

## Estructura actual

- `game/`: proyecto Godot, recursos y futuro código del juego.
- `game/project.godot`: configuración existente del proyecto.
- `AGENTS.md`: reglas de ingeniería para trabajar en el repositorio.

## Convenciones iniciales

Mantén los sistemas de mundo, supervivencia y colonias en módulos con responsabilidades claras. Usa GDScript tipado y semillas explícitas para que la generación procedural y las simulaciones puedan reproducirse. Agrega pruebas para la lógica que no dependa de la escena cuando se implemente y valida los cambios en Godot 4.7.1 para Windows. Perfila antes de optimizar; considera código nativo en C solo cuando las mediciones justifiquen su costo.
