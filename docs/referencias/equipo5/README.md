# Equipo 5 — Material de referencia

- **Origen:** entrega del Equipo 5
- **Fecha de recepción:** 2026-12-08 (incorporación al repositorio)
- **Archivos:**
  - `original/generar_datos.py` (167 líneas)
  - `original/test_bdd.py` (78 líneas)
- **Estado:** ADAPTADO (integrado en el proyecto canónico y verificado)
- **Naturaleza:** material externo (conservado como evidencia).
- **No canónico:** `original/` no se ejecuta ni sustituye al código canónico.
- **Análisis detallado:** no se generó `ANALISIS.md` (integración directa documentada aquí y en la matriz).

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

## Observaciones y cambios de adaptación

- Aporte real: generación de 50.000 ventas y suite `pytest` (deps en `requirements.txt`).
- Cambios respecto del original (resumen, ver commits `f3946b0`→`14badf4` y ajuste Equipo 3):
  - conexión por nodo/puerto usando `.env` (sin credenciales hardcodeadas) y `conftest.py`;
  - nombres/columnas alineados al esquema canónico (`fecha_hora`, `total_bs`, `stock_actual`, etc.) e IDs globales por secuencias `INCREMENT 6`;
  - carga de 50.000 ventas + clientes/almacenes/inventario por fragmento; financiero centralizado en Nodo 1;
  - ajuste posterior (Equipo 3): catálogo se inserta en Nodo 1 y se replica por suscripción lógica; `clientes_financiero` solo en Nodo 1.
- Verificado: `pytest tests/` → 6 passed, `verificar_fragmentacion.sh` OK.
