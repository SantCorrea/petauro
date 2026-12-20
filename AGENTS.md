# Reglas de ingeniería para Petauro

Estas reglas se aplican a todo el repositorio. El proyecto Godot existente está en `game/`; conserva `game/project.godot` y modifica su configuración solo cuando una tarea lo requiera.

## Arquitectura

- Organiza el juego en módulos con responsabilidades claras: generación del mundo, simulación de colonias, supervivencia, presentación y persistencia. Mantén las dependencias entre módulos explícitas y evita acoplar la lógica de simulación a nodos de escena cuando pueda funcionar por separado.
- Prefiere componentes pequeños y datos con formatos documentados. Define interfaces claras antes de compartir estado entre sistemas.
- Mantén los recursos de Godot dentro de `game/` y usa rutas `res://` válidas. No excluyas del control de versiones escenas, scripts, recursos fuente ni archivos de importación necesarios.

## Código y pruebas

- Escribe GDScript tipado: declara tipos en parámetros, retornos, variables y señales cuando Godot lo permita. Mantén nombres y estilo consistentes con el código existente.
- Añade pruebas para reglas de simulación, generación, serialización y correcciones de errores. Usa casos pequeños y reproducibles; incluye semillas y entradas fijas en las pruebas procedurales.
- Antes de dar por terminado un cambio, ejecuta las pruebas disponibles y comprueba que el proyecto abre e importa sin errores en Godot 4.7.1. Si alguna validación no puede ejecutarse, indícalo.

## Generación procedural y rendimiento

- Haz determinista la generación procedural: recibe una semilla explícita, controla las fuentes de aleatoriedad y evita depender del orden accidental de iteración, del reloj o del estado global. Registra la semilla cuando ayude a reproducir un fallo.
- Perfila con escenarios representativos antes de optimizar. Conserva las mediciones y comprueba el efecto de cada cambio de rendimiento.
- Usa GDScript y las capacidades de Godot por defecto. Introduce código nativo en C solo si un perfil demuestra un cuello de botella concreto y la mejora medida justifica la complejidad de compilación, mantenimiento y distribución.

## Windows

- Mantén la compatibilidad con Windows y Godot 4.7.1. Revisa rutas, separadores, sensibilidad a mayúsculas, procesos y herramientas de compilación al añadir dependencias o scripts.
- No supongas que una herramienta externa está instalada. Documenta cualquier requisito nuevo y valida las exportaciones para Windows cuando se configure ese flujo.
