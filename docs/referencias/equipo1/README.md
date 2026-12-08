# Equipo 1 — Material de referencia

- **Origen:** entrega del Equipo 1
- **Fecha de recepción:** 2026-12-07
- **Archivos:** `original/BoliviaDistribucion_Equipo1_PostgreSQL.sql`, `original/database.docx`
- **Estado:** DESCARTADO como reemplazo (analizado)
- **Naturaleza:** material externo, posiblemente incompleto o incorrecto.
- **No canónico:** no se ejecuta automáticamente ni sustituye al proyecto actual.
- **Análisis detallado:** [`ANALISIS.md`](ANALISIS.md)

## Resumen

DDL lógico de 8 tablas con catálogo `departamento`. Aporta atributos útiles,
pero renombra columnas que la consigna define, usa `IDENTITY`, `UNIQUE` globales
y FK incompatibles con la fragmentación actual. El `.docx` es un esquema MySQL
genérico ajeno al proyecto. Se conserva como referencia; el esquema canónico se
mantiene como DDL definitivo. Ver [`ANALISIS.md`](ANALISIS.md).
