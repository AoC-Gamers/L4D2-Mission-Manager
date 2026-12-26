# Changelog

## Unreleased

### Cambiado

- Mission Manager actualiza el catálogo al cargar un mapa si aparecen o desaparecen manifiestos o capítulos. Al cambiar entre Coop y Versus, Death Woods vuelve al catálogo cuando el motor monta sus mapas y deja de ofrecerse cuando faltan.
- Mission Manager analiza primero el manifiesto original, conserva los modos completos y publica el catálogo al terminar. Esto evita que los comentarios de Plan B cierren secciones. Mission Controller vuelve a resolver sus índices al actualizarse el catálogo.

- En el cierre competitivo del cuarto capítulo, Mission Controller pregunta si se juega el final al salir de ReadyUp de la segunda mitad. El menú de `!mc_vote` aclara que la campaña elegida se juega después.
- Mission Controller 1.1.1 usa directamente `ForceChangeLevel` de SourceMod en los cambios inmediatos y programados. Se retiran el include de cambio de mapa y la detección de proveedores externos.

### Añadido

- El satélite opcional `l4d2_mission_fixes` corrige seis campañas en memoria mediante cuatro forwards de Mission Manager. La nueva native `L4D2MM_RequestCatalogRefresh()` permite reconstruir el catálogo al cambiar los consumidores del parser.

- El código propio de lechuga se ofrece bajo GPL-3.0-only. El ZIP incluye el texto de la licencia y los avisos de terceros.

### Desarrollo

- Se retiró la copia local del catálogo de eventos de L4D2.

- En Linux local, `make deps-smx` reutiliza paquetes de SourceMod de la caché compartida si el servidor confirma el ETag y el SHA-256 local coincide. Cada proyecto conserva su propia copia de los compiladores y los includes.

- El ZIP instalable se valida mediante Make y excluye los diagnósticos y los manifiestos del build.
