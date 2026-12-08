# Equipo 4 — Análisis de los archivos entregados

- **Archivos:**
  - `original/Vista Nacional.sql`
  - `original/Consulta Distribuida con JOIN.sql`
  - `original/Coordinador 2PC.py`
  - `original/Equipo 4.docx` (binario; no diffeable)
- **Fecha de recepción:** sin confirmar
- **Comparado contra:** `init/02_tablas_base.sql`, `fragmentacion/nodoX.sql`,
  `scripts/fdw_importar.sh`, `docs/instrucciones-proyecto.md`
- **Estado:** EN ANÁLISIS

## Vista Nacional.sql

Aporta: idea de vista `ventas_nacionales` con `UNION ALL` de los 6 fragmentos.

Problemas:

- Servidor/host/base hardcodeados (`nodo2_sc`, `bd_santacruz`, `postgres/postgres`);
  el proyecto usa `nodo1`…`nodo6`, `PG_DB` y credenciales de `.env`.
- Asume tablas foráneas `ventas_cb`, `ventas_tj_ch`, `ventas_or_po`, `ventas_be_pa`
  ya creadas; el script no las define.
- `CREATE EXTENSION` y `CREATE SERVER` sin `IF NOT EXISTS` → no idempotente.
- `CHAR(2)` frente a `VARCHAR(2)` del esquema actual.

Requiere adaptación: reescribir sobre los esquemas `remoto_nX` que ya crea
`scripts/fdw_importar.sh`.

## Consulta Distribuida con JOIN.sql

Aporta: JOIN entre cliente local (La Paz) y ventas remotas de Tarija.

Problema: referencia `ventas_tj_ch`, nombre que no existe en el proyecto;
corresponde a `remoto_n4.ventas` (o al esquema que defina el FDW).

Requiere adaptación.

## Coordinador 2PC.py

Aporta: estructura 2PC (`PREPARE TRANSACTION`, `COMMIT PREPARED`,
`ROLLBACK PREPARED`) alineada al requisito.

Problemas:

- Conexiones hardcodeadas: `bd_santacruz` puerto 5432, `bd_beni` puerto 5436; el
  proyecto usa `PG_DB` y puertos 5441–5446.
- Usa `psycopg2`; la distribución del trabajo menciona `psycopg`. Unificar criterio.
- Columna `stock` inexistente: el esquema tiene `stock_actual`.
- `inventario` tiene PK `(id_almacen, id_producto)`; el `UPDATE` por `id_producto`
  puede afectar varias filas. Falta `id_almacen`.
- En el `except` solo ejecuta `ROLLBACK PREPARED 'tx_sc'`; no revierte `tx_be`.
  `conn.rollback()` no deshace una transacción ya preparada.
- `cur.execute("BEGIN;")` dentro de una conexión psycopg2 es redundante y puede
  entrar en conflicto con la transacción implícita; revisar `autocommit` y el
  ciclo de transacción.
- Ejecuta `traspasar_inventario(...)` al importar el módulo; no debería.

Requiere adaptación y corrección.

## Equipo 4.docx

Documento binario; no se puede comparar ni versionar por diff. Extraer las
conclusiones a mano si aportan algo al informe final.

## Recomendación

Tomar el concepto (vista nacional + JOIN remoto + coordinador 2PC) y reescribirlo
contra:

- nombres de nodos `nodo1`…`nodo6` y `PG_DB`;
- esquemas `remoto_nX` del FDW;
- columnas reales (`stock_actual`, PK de `inventario`);
- manejo correcto del rollback de ambas transacciones preparadas.
