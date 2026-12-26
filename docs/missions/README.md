# Catálogo de campañas y control de mapas

El manager expone los índices, nombres y cantidades de campañas y mapas.
Resuelve el texto en tiempo de juego con `campaign_manager` y `Localizer`,
admite mapas custom y permite configurar exclusiones. Consulta su include
[`l4d2_mission_manager.inc`](../../addons/sourcemod/scripting/include/l4d2_mission_manager.inc).
Usa `sm_mm_debug` para depurar en `addons/sourcemod/logs/sm_mm.log`.

El controlador depende del manager. Calcula el destino efectivo, aplica
cambios por voto y anuncia las transiciones según el modo.

## Correcciones opcionales del catálogo

Instala `l4d2_mission_fixes.smx` junto con `l4d2_mission_manager.smx` de este paquete
para aplicar correcciones al leer las campañas. Las reglas están en
[`mission_fixes/`](../../addons/sourcemod/scripting/mission_fixes/). Se compilan
con el satélite y no requieren un archivo de configuración adicional. El manager
sigue funcionando si se omite el satélite. Los cambios solo afectan a la copia
en memoria y al catálogo. El motor puede seguir avisando de errores al leer los VPK.

| Campaña | Condición y resultado |
|---|---|
| Blight Path | Limpia la plantilla de Scavenge con tres claves sin valor. Omite Scavenge vacío y las secciones de Versus o Survival que solo contienen `none`. |
| Dam It Remastered, Questionable Ethics y Zengcheng | Si el lector SMC llega al final con solo la raíz `mission` abierta, añade el cierre y reintenta una vez. |
| Precinct 84 | En Versus y Survival propone `p84m1_apartment` para `p84m1_apartments`. En Versus también propone `p84m2_eltrain` para `p84m2_slums`. Solo sustituye un mapa desconocido si el motor valida el destino. |
| Death Woods | Omite la campaña completa si falta alguno de los cinco capítulos declarados. No monta las partes ausentes. |
| Plan B | El propio manager intenta leer el texto original antes de aplicar el saneamiento heredado. El lector SMC ignora las llaves comentadas incluso sin el satélite. |

### Ciclo de lectura y API

El manager crea el catálogo inicial en `OnAllPluginsLoaded`. Los consumidores
deben resolver los índices al recibir `OnL4D2MMUpdateList()` y volver a resolverlos
tras cada actualización. Los plugins que carguen después de la publicación
pueden consultar el catálogo existente. Mission Controller recalcula el destino
cuando el mapa ya está listo.

Al terminar la carga de cada mapa, incluso si se recarga el mismo capítulo,
`OnConfigsExecuted()` comprueba los archivos visibles en `missions/` y consulta
`IsMapValid()` para los nombres que influyeron en la validación anterior. Incluye
los mapas ausentes y los alias propuestos. Si cambia la disponibilidad, el
manager reconstruye el catálogo y emite `OnL4D2MMUpdateList()` al publicarlo.
La comprobación funciona también sin el satélite.

Por ejemplo, al pasar de Versus a Coop, Death Woods puede recuperar sus cinco
BSP aunque el archivo `deathwoods.txt` siga visible en ambos modos. Cambiar solo
`mp_gamemode` puede ocurrir antes de que el motor monte los archivos. Si tras la
carga sigue disponible el mismo conjunto, el manager conserva los índices sin
volver a analizar los manifiestos. Para releer cambios de contenido con los mismos
nombres y mapas disponibles, usa `L4D2MM_RequestCatalogRefresh()`.

1. `L4D2MM_OnMissionPreParse` permite editar el texto antes del análisis.
2. `L4D2MM_OnMissionParseError` permite un único reintento tras un error sintáctico.
3. `L4D2MM_OnMissionModeValidate` recibe la lista temporal de mapas de un modo.
4. `L4D2MM_OnMapValidate` recibe los mapas desconocidos tras comprobar las excepciones existentes.

El [include del manager](../../addons/sourcemod/scripting/include/l4d2_mission_manager.inc)
detalla los parámetros y los resultados de cada forward. Los modos inválidos
se descartan por separado. Un error de sintaxis sin resolver descarta el archivo
completo. Consulta `sm_mm_list invalid` para ver los archivos con errores.

El satélite llama a `L4D2MM_RequestCatalogRefresh()` al cargar tarde, pausarse,
reanudarse o descargarse. Las solicitudes del mismo frame se agrupan. El catálogo
anterior permanece disponible hasta publicar el nuevo. Si no se puede abrir el
directorio o la reconstrucción queda vacía, se conserva el catálogo anterior.

## Transiciones de campaña

Las campañas oficiales declaran sus reglas en `data/l4d2_mission_controller.txt` y las custom en el bloque `maps` de `data/l4d2_mission_manager_custom_maps.txt`. Para la rotación de campañas, la clave es el mapa final natural de cada modo. Dentro de `modes`, cada modo declara su destino (`target.map`, `target.scope`) y el evento que activa la transición (`lifecycle.natural_end`). Un modo omitido queda fuera de esa regla. Las campañas custom incluyen Coop y Versus y dejan Survival abierto.

En Coop, la campaña rota al ganar el final (`finale_win`). En Versus Vanilla, rota al terminar la segunda mitad del capítulo final (`round_end_second_half`). En Versus con un match Confogl activo y `sm_mc_competitive_finale 1`, las campañas de cinco capítulos o más adelantan esa misma regla al fin de la segunda mitad del cuarto capítulo. Se usa la posición del capítulo en el catálogo Versus. Una votación de extensión aprobada mediante `sm_mc_extend` restaura el cierre natural para esa campaña. Las campañas de hasta cuatro capítulos conservan su final natural.

Por ejemplo, FOS con Haunted Forest instalada usa la regla del quinto capítulo. En Versus competitivo puede ejecutarla al terminar el cuarto. Si un voto elige otra campaña válida, el forward entrega esa campaña y su primer mapa.

## Votación del final y elección de la próxima campaña

En el cierre anticipado de Versus con Confogl y ReadyUp, el controlador
anuncia por chat el destino previsto una vez por jugador y mitad si
`sm_mc_announce` está habilitado. Durante ReadyUp, `!mc_vote` no abre
el menú ni muestra avisos adicionales.

Solo en la segunda mitad del cuarto capítulo, dos segundos después de
`OnRoundIsLive`, el servidor pregunta «¿Jugamos el capítulo final?» a los
humanos de ambos equipos. Si hay otra votación o un tiempo de espera, reintenta
cada dos segundos hasta el segundo 20. No emite un voto en nombre de nadie.
Una consulta ya mostrada en esta mitad evita repetir la pregunta automática.

- Una mayoría de sí entre los votos emitidos permite jugar hasta el final natural.
- Si gana el no, se mantiene el cierre al acabar la segunda mitad y se recuerda
  `!mc_vote`. Un empate, una cancelación o la ausencia de votos conservan la regla.
- Si vuelve ReadyUp o acaba la ronda, se cancela la consulta automática pendiente.

`!mc_extend` conserva la votación manual de extensión. `!mc_vote` elige qué
campaña se jugará después y `!mc_next` muestra la prevista. La selección previa
se conserva al extender. Ninguna de estas votaciones carga un mapa de inmediato.

## API del controlador

`l4d2_mission_controller` expone una API publica orientada al destino efectivo y al final competitivo de Versus.

Natives públicos

- `L4D2MC_HasNextMap()`
- `L4D2MC_GetNextMap(char[] mapName, int length)`
- `L4D2MC_GetConfiguredNextMap(char[] mapName, int length)`
- `L4D2MC_HasVoteOverride()`
- `L4D2MC_GetVoteOverrideMap(char[] mapName, int length)`
- `L4D2MC_SetVoteOverrideNextMap(const char[] mapName)`
- `L4D2MC_ClearVoteOverride()`
- `L4D2MC_IsCompetitiveFinaleEnabled()`
- `L4D2MC_WillApplyCompetitiveFinale()`
- `L4D2MC_IsCurrentMapCompetitiveFinale()`
- `L4D2MC_SetCompetitiveFinaleDisabled(bool disabled)`

Forwards públicos

- `L4D2MC_OnNextMapChanged(const char[] mapName, bool voteOverride)`
- `L4D2MC_OnCompetitiveFinaleChanged(bool enabled, bool active, bool disabled, bool currentMapCompetitiveFinale)`
- `L4D2MC_OnCompetitiveMatchFinished(const char[] targetMission, const char[] targetMap)`

Al concluir la segunda mitad de un cierre anticipado, el controlador emite una vez `versus_match_finished` con el marcador acumulado definitivo (`winners` vale 0 para empate, 1 para el equipo A y 2 para el B). Chat, estadísticas y BanSystem consumen ese evento. Este último forward anuncia el cierre anticipado justo antes de solicitar el cambio de mapa. Entrega el identificador de la campaña de destino del catálogo Versus y su mapa inicial efectivo, incluido un destino votado. Ambos valores corresponden a la transición que el controlador va a solicitar. La carga del destino se comprueba después del cambio de mapa. Los cierres naturales, incluidos los de campañas extendidas, siguen los eventos del juego.

Consulta el include [`l4d2_mission_controller.inc`](../../addons/sourcemod/scripting/include/l4d2_mission_controller.inc).

## Comandos y configuración del controlador

Comando canonico para el final competitivo:

- `sm_mc_finale <off|on|status>`

ConVars principales del controller:

- `sm_mc_debug`
- `sm_mc_competitive_finale`
- `sm_mc_enable_modes`
- `sm_mc_announce`
- `sm_mc_crec_coop_map`
- `sm_mc_crec_coop_final`
- `sm_mc_crec_survival_map`

Log principal:

- `addons/sourcemod/logs/sm_mc.log`

Otros comandos relevantes:

- `sm_mc_menu`
- `sm_mc_vote`
- `sm_mc_extend`
- `sm_mc_next`
- `sm_mc_help`

Consulta el [ciclo de vida por modo](../lifecycle/README.md).
