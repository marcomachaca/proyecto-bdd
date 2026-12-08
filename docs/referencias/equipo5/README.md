# Equipo 5 — Material de referencia

- **Origen:** entrega del Equipo 5
- **Fecha de recepción:** 2026-12-08 (incorporación al repositorio)
- **Archivos:**
  - `original/generar_datos.py` (167 líneas)
  - `original/test_bdd.py` (78 líneas)
- **Estado:** ADAPTADO (ya integrado en el proyecto canónico)
- **Naturaleza:** material externo, posiblemente incompleto o incorrecto.
- **No canónico:** no se ejecuta automáticamente ni sustituye al proyecto actual.
- **Análisis detallado:** pendiente de `ANALISIS.md`.

## Procedencia de esta copia

La entrega del Equipo 5 **ya fue integrada** en el repositorio a través de la rama
`equipo-5-limpio` (PR #3, merge `5d9e609`). Esa rama ya no aporta nada nuevo:
`git diff main origin/equipo-5-limpio` está vacío.

Los dos archivos de `original/` son la **versión recibida**, extraída del commit
`f3946b0` («carga de 50000 ventas y pruebas automatizadas con pytest»), que es el
que subió el material tal como llegó. El commit siguiente, `14badf4`, ya es la
adaptación al esquema nacional y **es la versión canónica**:

| Recibido (`original/`) | Canónico (adaptado) |
| :--- | :--- |
| `generar_datos.py` | `scripts/datos/generar_datos.py` |
| `test_bdd.py` | `tests/test_bdd.py` (+ `tests/conftest.py`) |

Se conserva la versión recibida como evidencia del insumo, no como código a ejecutar.

## Observaciones

- El aporte real del equipo es la generación de 50 000 ventas y la suite de pruebas
  con `pytest` (dependencias en `requirements.txt`: `psycopg2-binary`, `Faker`,
  `python-dotenv`, `pytest`).
- La adaptación a la estructura canónica la hizo el propio equipo de trabajo; por
  eso este directorio pasa directo a `ADAPTADO` sin `ANALISIS.md`.
- Falta documentar en `MATRIZ-INTEGRACION.md` qué se cambió exactamente respecto de
  lo recibido (IDs globales con `INCREMENT 6`, nombres de columnas, conexión por nodo).
