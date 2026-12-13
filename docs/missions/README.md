# Catálogo de campañas y control de mapas

    El manager expone los índices, nombres y cantidades de campañas y mapas.
    Resuelve el texto en tiempo de juego con `campaign_manager` y `Localizer`,
    admite mapas custom y permite configurar exclusiones. Consulta su include
    [`l4d2_mission_manager.inc`](../../addons/sourcemod/scripting/include/l4d2_mission_manager.inc).
    Usa `sm_mm_debug` para depurar en `addons/sourcemod/logs/sm_mm.log`.

    El controlador depende del manager. Calcula el destino efectivo, aplica
    cambios por voto y anuncia las transiciones según el modo.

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
