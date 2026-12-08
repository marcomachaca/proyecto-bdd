# Equipo 3 — Material de referencia

- **Origen:** entrega del Equipo 3
- **Fecha de recepción:** 2026-12-08 (fecha de incorporación al repositorio; el equipo no confirmó la fecha de entrega)
- **Archivos:**
  - `original/equipo3_fragmentacion_vertical_replicacion (2).sh` (211 líneas; el sufijo ` (2)` viene de la descarga y se conserva tal como se recibió)
- **Estado:** ADAPTADO (integrado y verificado)
- **Naturaleza:** material externo, posiblemente incompleto o incorrecto.
- **No canónico:** no se ejecuta automáticamente ni sustituye al proyecto actual.
- **Análisis detallado:** [`ANALISIS.md`](ANALISIS.md)
- **Integración canónica:** `scripts/aplicar_replicacion_equipo3.sh` (adaptado).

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

## Observaciones y adaptación

- `wal_level=logical` ya estaba configurado en `docker-compose.yml` (válido para los slots creados).
- Se adaptó a `scripts/aplicar_replicacion_equipo3.sh` (idempotente, usa `.env`, sin `CASCADE`).
- `scripts/datos/generar_datos.py` y `tests/test_bdd.py` se ajustaron para el modelo canónico:
  catálogo se escribe en `nodo1` (y se replica por suscripción) y `clientes_financiero` solo existe en `nodo1`.
- Verificado en entorno vivo: publicación/suscripción activas y replicación INSERT/DELETE confirmada; `pytest` 6 passed.
