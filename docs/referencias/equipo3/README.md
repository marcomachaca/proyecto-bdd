# Equipo 3 — Material de referencia

- **Origen:** entrega del Equipo 3
- **Fecha de recepción:** 2026-12-08 (fecha de incorporación al repositorio; el equipo no confirmó la fecha de entrega)
- **Archivos:**
  - `original/equipo3_fragmentacion_vertical_replicacion (2).sh` (211 líneas; el sufijo ` (2)` viene de la descarga y se conserva tal como se recibió)
- **Estado:** SIN REVISAR
- **Naturaleza:** material externo, posiblemente incompleto o incorrecto.
- **No canónico:** no se ejecuta automáticamente ni sustituye al proyecto actual.
- **Análisis detallado:** pendiente de `ANALISIS.md`.

## Resumen

Script Bash único que propone dos cambios de diseño sobre el entorno de 6 nodos:

1. **Fragmentación vertical:** retira `clientes_financiero` de los nodos 2–6 y la
   deja centralizada en `nodo1`.
2. **Replicación lógica:** publica `productos_catalogo` desde `nodo1`
   (`CREATE PUBLICATION pub_productos`) y crea una suscripción por nodo en 2–6
   (`sub_productos_nX`, con `copy_data = true`).

Antes de tocar nada valida los 6 contenedores activos, la existencia de las tablas
y que no haya filas que el script vaya a descartar. Usa `DROP TABLE IF EXISTS` sin
`CASCADE` y toma credenciales de `.env` (sin hardcodear).

## Observaciones

- **Requiere `wal_level=logical`** para la replicación lógica. El `docker-compose.yml`
  ya lo configura, pero hay que revisar `max_replication_slots` (por defecto 10, aquí
  se usan 5) y `max_wal_senders`.
- **Orden de ejecución:** `clientes_financiero` se crea en `init/02_tablas_base.sql`,
  que corre en los 6 nodos. Por eso el script debe ejecutarse *después* de
  `aplicar_fragmentacion.sh`. En volúmenes nuevos la tabla vuelve a aparecer en los 6
  nodos hasta que se corra este script.
- **Conflicto con el Equipo 5:** `scripts/datos/generar_datos.py` inserta en
  `productos_catalogo` en todos los nodos. Con la replicación lógica activa esos
  `INSERT` chocarían con el catálogo replicado. Hay que decidir si el catálogo se
  escribe solo en `nodo1` (y se replica) o se carga igual en cada nodo (y no se replica).
- El prechequeo de filas ocurre antes del `DROP`, pero no se repite después: si algo
  escribe entre ambos pasos, se pierde sin aviso.
- No hay `ANALISIS.md` todavía; nada de este script está aprobado para adaptar.
