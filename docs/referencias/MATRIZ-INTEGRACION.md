# Matriz de integración de material de referencia

| Equipo | Archivo | Tema | Estado | Destino canónico | Notas |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `equipo1/original/BoliviaDistribucion_Equipo1_PostgreSQL.sql` | DDL / modelo lógico | DESCARTADO | — (referencia) | Analizado: renombra columnas de la consigna, usa `IDENTITY` y `UNIQUE` globales y FK entre fragmentos. No reemplaza al esquema canónico; ver `equipo1/ANALISIS.md`. |
| 1 | `equipo1/original/database.docx` | Documento (binario) | DESCARTADO | — | Esquema MySQL genérico de otro sistema (`sistema_ventas`); no aporta al modelo distribuido. |
| 2 | — (línea base canónica) | Infraestructura, fragmentación horizontal y FDW | ADAPTADO | `docker-compose.yml`, `init/`, `fragmentacion/`, `scripts/` | Aporte del propio equipo: no hay insumo externo en `original/`. FDW configurado, importado y verificado en el entorno. |
| 3 | `equipo3/original/equipo3_fragmentacion_vertical_replicacion (2).sh` | Fragmentación vertical de `clientes_financiero` + replicación lógica de `productos_catalogo` | SIN REVISAR | `fragmentacion/` / `scripts/` | Idea aprovechable; choca con la carga de catálogo del Equipo 5 y depende de `wal_level=logical` y slots de replicación. |
| 4 | `equipo4/original/Vista Nacional.sql` | Vista distribuida nacional | EN ANÁLISIS | `fragmentacion/` / `scripts/fdw_importar.sh` | Rehacer sobre esquemas `remoto_nX`; credenciales hardcodeadas. |
| 4 | `equipo4/original/Consulta Distribuida con JOIN.sql` | Consulta entre nodos | EN ANÁLISIS | `tests/` / documentación | Referencia `ventas_tj_ch`; adaptar a `remoto_n4.ventas`. |
| 4 | `equipo4/original/Coordinador 2PC.py` | Coordinador 2PC | EN ANÁLISIS | `scripts/2pc/` | Corregir rollback de prepared tx, columnas y conexiones. |
| 4 | `equipo4/original/Equipo 4.docx` | Informe (binario) | EN ANÁLISIS | — | Contenido no diffeable; extraer conclusiones manualmente. |
| 5 | `equipo5/original/generar_datos.py` | Generación de 50 000 ventas | ADAPTADO | `scripts/datos/generar_datos.py` | Versión recibida (commit `f3946b0`); la adaptación al esquema nacional está en `14badf4`. |
| 5 | `equipo5/original/test_bdd.py` | Pruebas automatizadas con `pytest` | ADAPTADO | `tests/test_bdd.py` (+ `tests/conftest.py`) | La adaptación separó el fixture de conexión en `conftest.py`. |

## Criterios de clasificación

- **Aprovechable:** se puede adaptar sin cambiar la arquitectura actual.
- **Requiere adaptación:** la idea sirve, pero hay que ajustar nombres, tipos,
  claves o scripts.
- **Bloqueante:** contradice la fragmentación, la unicidad global o el
  despliegue de 6 nodos.
- **Descartable:** no aporta o genera más deuda que beneficio.
