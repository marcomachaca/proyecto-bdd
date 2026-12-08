# Matriz de integración de material de referencia

| Equipo | Archivo | Tema | Estado | Destino canónico | Notas |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `equipo1/original/BoliviaDistribucion_Equipo1_PostgreSQL.sql` | DDL / modelo lógico | EN ANÁLISIS | `init/02_tablas_base.sql` | IDs con identity locales, nombre de base y FK de `clientes_financiero` a revisar. |
| 2 | _(pendiente)_ | | SIN REVISAR | | |
| 3 | _(pendiente)_ | | SIN REVISAR | | |
| 4 | `equipo4/original/Vista Nacional.sql` | Vista distribuida nacional | EN ANÁLISIS | `fragmentacion/` / `scripts/fdw_importar.sh` | Rehacer sobre esquemas `remoto_nX`; credenciales hardcodeadas. |
| 4 | `equipo4/original/Consulta Distribuida con JOIN.sql` | Consulta entre nodos | EN ANÁLISIS | `tests/` / documentación | Referencia `ventas_tj_ch`; adaptar a `remoto_n4.ventas`. |
| 4 | `equipo4/original/Coordinador 2PC.py` | Coordinador 2PC | EN ANÁLISIS | `scripts/2pc/` | Corregir rollback de prepared tx, columnas y conexiones. |
| 4 | `equipo4/original/Equipo 4.docx` | Informe (binario) | EN ANÁLISIS | — | Contenido no diffeable; extraer conclusiones manualmente. |
| 5 | _(pendiente)_ | | SIN REVISAR | | |

## Criterios de clasificación

- **Aprovechable:** se puede adaptar sin cambiar la arquitectura actual.
- **Requiere adaptación:** la idea sirve, pero hay que ajustar nombres, tipos,
  claves o scripts.
- **Bloqueante:** contradice la fragmentación, la unicidad global o el
  despliegue de 6 nodos.
- **Descartable:** no aporta o genera más deuda que beneficio.
