# Equipo 3 — Análisis y adaptación

- **Archivo:** `original/equipo3_fragmentacion_vertical_replicacion (2).sh`
- **Fecha de análisis/adaptación:** 2026-12-08
- **Comparado contra:** `docs/instrucciones-proyecto.md` (fuente de verdad), `init/02_tablas_base.sql`, `scripts/datos/generar_datos.py`, `tests/test_bdd.py`
- **Estado:** ADAPTADO (integrado y verificado)

## Lo que pide la consigna (manda)

- **Fragmentación vertical (Clientes):** datos generales fragmentados por departamento en nodos 1–6; `clientes_financiero` (crédito/riesgo) almacenado de forma **exclusiva y centralizada en el Nodo 1 (La Paz)**.
- **Replicación (Productos_Catálogo):** replicación total en los 6 nodos; actualización por **publicación/suscripción** desde el Nodo 1 (La Paz).

## Qué aportaba el original

- Retira `clientes_financiero` de nodos 2–6 (`DROP TABLE IF EXISTS`).
- Crea `PUBLICATION pub_productos` en `nodo1` y `SUBSCRIPTION sub_productos_nX` en nodos 2–6 (`copy_data=true`).

Idea correcta y alineada a la consigna, pero no era ejecutable tal cual sobre el estado real del proyecto.

## Conflictos detectados (por eso no se aplicó tal cual)

1. **Choque con la carga (Equipo 5):** `scripts/datos/generar_datos.py` truncaba/insertaba `clientes_financiero` y cargaba `productos_catalogo` en los 6 nodos. Con suscripción activa, insertar catálogo en nodos 2–6 rompe (conflicto/duplicado); además `clientes_financiero` ya no existiría en 2–6.
2. **Conflicto con tests:** `tests/test_bdd.py` asumía que `clientes_financiero` existía en 2–6 (vacía). La consigna exige que resida solo en Nodo 1.
3. **Entorno ya poblado:** las tablas de catálogo ya tenían 100 filas; `copy_data=true` fallaría en suscriptores no vacíos.
4. **Operación:** el original era válido, pero se adaptó para ser idempotente, con prevalidaciones y manejo del caso "datos ya cargados" (`copy_data=false` cuando ya coincide).

## Adaptación aplicada (canónica)

- `scripts/aplicar_replicacion_equipo3.sh` (nuevo, basado en el original):
  - deja `clientes_financiero` **solo** en `nodo1` (DROP en 2–6, con prevalidación de no pérdida);
  - crea `PUBLICATION pub_productos` (nodo1) y `SUBSCRIPTION sub_productos_n2..n6` (nodos 2–6);
  - si el suscriptor ya tiene catálogo cargado (mismo conteo), crea la suscripción con `copy_data=false` para no duplicar; si está vacío, usa `copy_data=true`;
  - idempotente y sin credenciales hardcodeadas (lee `.env`).
- `scripts/datos/generar_datos.py`: trunca `clientes_financiero` solo en nodo1; inserta `productos_catalogo` solo en el publicador (nodo1) cuando el nodo es suscriptor.
- `tests/test_bdd.py`: verifica que `clientes_financiero` **no exista** fuera de nodo1 (consistente con consigna).

## Verificación

- Script ejecutado sobre entorno vivo: publicación + 5 suscripciones creadas, `clientes_financiero` ausente en nodos 2–6.
- Replicación confirmada: INSERT y DELETE en `nodo1.productos_catalogo` replicados a nodos 2 y 6.
- `bash scripts/test_conectividad.sh` → `Conexiones fallidas: 0`.
- `bash scripts/verificar_fragmentacion.sh` → `RESULTADO: OK (0 aviso(s))`.
- `pytest tests/ -q` → `6 passed`.
