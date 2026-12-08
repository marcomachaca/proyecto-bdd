# Equipo 1 — Material de referencia

- **Origen:** entrega del Equipo 1
- **Fecha de recepción:** 2026-12-07
- **Archivo:** `original/BoliviaDistribucion_Equipo1_PostgreSQL.sql`
- **Estado:** EN ANÁLISIS
- **Naturaleza:** material externo, posiblemente incompleto o incorrecto.
- **No canónico:** no se ejecuta automáticamente ni sustituye al proyecto actual.
- **Análisis detallado:** [`ANALISIS.md`](ANALISIS.md)

## Resumen

DDL lógico de 8 tablas con catálogo `departamento`. Aporta atributos útiles,
pero usa `IDENTITY` y `UNIQUE`/FK incompatibles con la fragmentación actual.
Ver [`ANALISIS.md`](ANALISIS.md) para el detalle y la recomendación.
