# Matriz de integración de material de referencia

| Equipo | Archivo | Tema | Estado | Destino canónico | Notas |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `equipo1/original/BoliviaDistribucion_Equipo1_PostgreSQL.sql` | DDL / modelo lógico | DESCARTADO | — (referencia) | Analizado: renombra columnas de la consigna, usa `IDENTITY` y `UNIQUE` globales y FK entre fragmentos. No reemplaza al esquema canónico; ver `equipo1/ANALISIS.md`. |
| 1 | `equipo1/original/database.docx` | Documento (binario) | DESCARTADO | — | Esquema MySQL genérico de otro sistema (`sistema_ventas`); no aporta al modelo distribuido. |
| 2 | — (línea base canónica) | Infraestructura, fragmentación horizontal y FDW | ADAPTADO | `docker-compose.yml`, `init/`, `fragmentacion/`, `scripts/` | Aporte del propio equipo: no hay insumo externo en `original/`. FDW configurado, importado y verificado en el entorno. El DDL canónico se mantiene como definitivo. |
| 3 | `equipo3/original/equipo3_fragmentacion_vertical_replicacion (2).sh` | Fragmentación vertical de `clientes_financiero` + replicación lógica de `productos_catalogo` | ADAPTADO | `scripts/aplicar_replicacion_equipo3.sh` (+ ajuste en `scripts/datos/generar_datos.py`, `tests/test_bdd.py`) | Adaptado a la consigna: `clientes_financiero` solo en nodo1 y `PUBLICATION`/`SUBSCRIPTION` para `productos_catalogo`. Cargador/tests ajustados para no escribir catálogo en suscriptores. |
| 4 | `equipo4/original/Vista Nacional.sql` | Vista distribuida nacional | ADAPTADO | `scripts/crear_vista_nacional.sh` | Reescrita como vista `ventas_nacionales` sobre `ventas` local + `remoto_n2..n6.ventas`; sin hosts/credenciales hardcodeadas. |
| 4 | `equipo4/original/Consulta Distribuida con JOIN.sql` | Consulta entre nodos | ADAPTADO | `scripts/consulta_distribuida.sql` | Reescrita con JOIN FDW real (`remoto_n2.ventas`/`detalle_venta`); la referencia `ventas_tj_ch` quedó obsoleta. |
| 4 | `equipo4/original/Coordinador 2PC.py` | Coordinador 2PC | ADAPTADO | `scripts/2pc/coordinador_2pc.py` | Corregido: usa `.env`/puertos 5441-5446, `stock_actual`, PK `(id_almacen,id_producto)`, rollback de ambas prepared tx, sin ejecutar al importar. |
| 4 | `equipo4/original/Equipo 4.docx` | Informe (binario) | EN ANÁLISIS | — | Contenido no diffeable; extraer conclusiones manualmente. |
| 5 | `equipo5/original/generar_datos.py` | Generación de 50 000 ventas | ADAPTADO | `scripts/datos/generar_datos.py` | Versión recibida (`f3946b0`); adaptación al esquema nacional (`14badf4`) + ajuste Equipo 3 (catálogo en nodo1/replicado, financiero solo nodo1). |
| 5 | `equipo5/original/test_bdd.py` | Pruebas automatizadas con `pytest` | ADAPTADO | `tests/test_bdd.py` (+ `tests/conftest.py`) | Fixture en `conftest.py`; ajustado a fragmentación vertical real (tabla financiera solo en nodo1). |

## Criterios de clasificación

- **Aprovechable:** se puede adaptar sin cambiar la arquitectura actual.
- **Requiere adaptación:** la idea sirve, pero hay que ajustar nombres, tipos,
  claves o scripts.
- **Bloqueante:** contradice la fragmentación, la unicidad global o el
  despliegue de 6 nodos.
- **Descartable:** no aporta o genera más deuda que beneficio.
