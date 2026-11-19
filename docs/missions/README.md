# Catálogo de campañas y control de mapas

    El manager expone los índices, nombres y cantidades de campañas y mapas.
    Resuelve el texto en tiempo de juego con `campaign_manager` y `Localizer`,
    admite mapas custom y permite configurar exclusiones. Consulta su include
    [`l4d2_mission_manager.inc`](../../addons/sourcemod/scripting/include/l4d2_mission_manager.inc).
    Usa `sm_mm_debug` para depurar en `addons/sourcemod/logs/sm_mm.log`.

    El controlador depende del manager. Calcula el destino efectivo, aplica
    cambios por voto y anuncia las transiciones según el modo.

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
