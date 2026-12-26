# L4D2-Mission-Manager

Plugins de SourceMod para consultar campañas y mapas y gestionar su transición en Left 4 Dead 2.

- `l4d2_mission_manager` descubre campañas y mapas por modo, aplica exclusiones y resuelve sus nombres localizados.
- `l4d2_mission_controller` usa ese catálogo para decidir el destino efectivo, aplicar cambios por voto y gestionar transiciones.
- `l4d2_mission_fixes` es un satélite opcional que corrige el catálogo de campañas personalizadas en memoria. Requiere el manager de este paquete y funciona sin el controlador.

Instala los módulos que necesites desde el ZIP de [GitHub Releases](https://github.com/AoC-Gamers/L4D2-Mission-Manager/releases). El
controlador requiere el manager. Para preparar las dependencias consulta la
[guía de bibliotecas](docs/build/dependencies.md).

La [referencia de comandos y API](docs/missions/README.md) y las [reglas por modo](docs/lifecycle/README.md)
están en el [índice de documentación](docs/README.md).

## Licencia

El código y los aportes originales de lechuga se distribuyen bajo [GPL-3.0-only](LICENSE). Las atribuciones y los términos de terceros se recogen en [NOTICES.md](NOTICES.md).
