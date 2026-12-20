# Generación de regiones: contrato de datos y ruta nativa

## Estado y decisión

`RegionGenerator` es la referencia funcional en GDScript. El streaming genera datos en un hilo y `RegionView` monta la geometría en el hilo principal. El benchmark headless de 40 regiones (semilla 24681357, región de 32 m, malla de 16 celdas por lado) midió una mediana de 8,152 ms y p95 de 9,525 ms para datos; el montaje de 10 regiones midió mediana de 2,333 ms y p95 de 5,728 ms. Son mediciones locales, no una promesa de rendimiento en otros equipos. La generación de datos ya ocurre fuera del hilo principal, así que todavía no hay evidencia de que C mejore la experiencia. Tampoco están presentes SCons ni `godot-cpp` en este repositorio. Por estas razones no se introduce código nativo en esta entrega.

## Contrato de región v1

`generate_region(seed, coord, region_size, cells)` devuelve un diccionario sin nodos ni recursos de Godot:

| Campo | Tipo | Significado |
| --- | --- | --- |
| `version` | entero | Versión del contrato: 1. |
| `seed` | entero | Semilla explícita del mundo. |
| `coord` | `Vector2i` | Coordenadas enteras de la región, incluidas las negativas. |
| `region_size` | entero | Anchura de región en unidades de mundo; múltiplo de 8. |
| `cells` | entero | Celdas de la malla por lado. |
| `heights` | `PackedFloat32Array` | `(cells + 1)²` alturas, índice `z * (cells + 1) + x`. |
| `normals` | `PackedVector3Array` | Normal por vértice, en el mismo orden. |
| `trees` | array de registros | `x, y, z` globales; `kind` entero 0 o 1; `scale` real. |
| `resources` | array de registros | `id` estable, `kind` (`insects`, `seeds`, `materials`), `x, y, z` globales. |

La altura se calcula con ruido de valor de dos escalas en coordenadas globales, con una función hash entera definida en `RegionGenerator`. Cada región toma muestras en los mismos puntos de frontera. La vegetación usa celdas mundiales de 8 m y hash por celda. Los identificadores de recursos son `region_x:region_z:cell_index`; no dependen del orden de carga. Los guardados registran estos identificadores y la semilla. Cambiar el algoritmo de colocación requiere subir la versión de datos y definir una migración del guardado antes de reutilizar identificadores.

## Núcleo C propuesto

Los candidatos son: hash y ruido de valor, cálculo de alturas y normales, y colocación de árboles y recursos. El núcleo C no debe recibir nodos, `Variant` ni rutas; recibe semilla, coordenadas y parámetros enteros, y escribe en buffers suministrados por el llamador. Una interfaz C v1 usaría `int64_t seed`, `int32_t region_x/region_z`, `uint32_t region_size/cells`; buffers de `float` para alturas y normales XYZ; y registros POD para árboles y recursos. El registro de recurso guarda `cell_index` y un código de tipo 0/1/2; el adaptador construye el ID textual. Cada buffer incluye capacidad y cantidad escrita, y la función devuelve un código de error. El llamador conserva la propiedad de la memoria; no se comparten punteros con Godot.

Un adaptador GDExtension C++ expondría `generate_region_v1(...)` y convertiría esos buffers a la misma estructura de diccionario que recibe `RegionView`. `WorldStreamer._generate_data()` es el único punto donde se cambiaría el proveedor; el generador GDScript seguiría disponible para comparar y como alternativa. El adaptador no accedería al árbol de escenas desde el hilo de trabajo. Se exigirían pruebas de paridad para la misma semilla, regiones negativas, bordes, registros e IDs antes de activar el proveedor nativo. Diferencias de coma flotante deben compararse con tolerancias explícitas; los IDs y tipos deben coincidir exactamente.

## Requisitos y pasos verificables para una fase posterior

1. Confirmar Godot 4.7.1 (`godot --version`), compilador C/C++ de Windows (`gcc --version` o `cl`), SCons (`scons --version`) y `godot-cpp` compatible con la API 4.7 (`Test-Path native/godot-cpp/SConstruct`). En esta máquina se detectó GCC, pero faltan SCons y `godot-cpp` en el proyecto.
2. Cuando se autorice añadir dependencias de compilación, obtener la rama `4.7` de `godot-cpp` y compilar los bindings con `scons platform=windows api_version=4.7 target=template_debug` desde su carpeta. El proyecto futuro de la extensión tendrá su propio `SConstruct`, que compilará `region_core.c` como C11 y el adaptador como C++17, y una entrada `.gdextension` para la DLL de Windows.
3. Compilar el núcleo independiente con `gcc -std=c11 -O2 -Wall -Wextra -Werror -c native/region_core.c -o build/region_core.o` una vez que exista. Ejecutar pruebas de paridad y benchmarks con la misma semilla y configuración que la referencia.
4. Medir tiempo de datos, tiempo de montaje, tiempo de fotograma y memoria antes y después. Activar el proveedor nativo solo si elimina un cuello de botella medido sin romper reproducibilidad ni distribución Windows. Considerar ensamblador únicamente después de perfilar el núcleo C compilado y demostrar una mejora adicional medible.

La [guía oficial de GDExtension C++](https://docs.godotengine.org/en/stable/tutorials/scripting/cpp/gdextension_cpp_example.html) describe los requisitos de Godot, compilador, SCons y `godot-cpp`; la [guía de SCons para godot-cpp](https://docs.godotengine.org/en/stable/tutorials/scripting/cpp/build_system/scons.html) describe la compilación de los bindings.
