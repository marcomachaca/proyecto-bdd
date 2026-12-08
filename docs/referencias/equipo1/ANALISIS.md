# Equipo 1 — Análisis del DDL entregado

- **Archivo analizado:** `original/BoliviaDistribucion_Equipo1_PostgreSQL.sql`
- **Fecha de recepción:** 2026-12-07
- **Comparado contra:** `init/02_tablas_base.sql`, `fragmentacion/nodoX.sql`,
  `docs/instrucciones-proyecto.md`
- **Estado:** EN ANÁLISIS

## Qué aporta

- DDL lógico de 8 tablas con integridad referencial explícita.
- Catálogo `departamento` con los 9 departamentos y su región/capital.
- Atributos adicionales útiles: `email`, `fecha_registro`, `metodo_pago`,
  `estado`, `capacidad_m3`, `tipo`, `descuento`, `unidad_medida`.
- Clave primaria compuesta `(id_venta, nro_linea)` para `detalle_venta`.

## Conflictos con la arquitectura actual

### Bloqueantes

1. `GENERATED ALWAYS AS IDENTITY` en tablas fragmentadas (`ventas`,
   `detalle_venta`, `clientes_datos_generales`, `almacenes`): cada nodo generaría
   IDs repetidos. El proyecto usa secuencias `INCREMENT 6` con arranque por nodo.
2. `IDENTITY` en `productos_catalogo` (tabla replicada): si se inserta localmente,
   cada nodo genera IDs distintos. Los IDs deben originarse en el Nodo 1 y replicarse.
3. `UNIQUE` globales inaplicables entre fragmentos: `clientes_datos_generales.nit_ci`
   y `.email`. Un `UNIQUE` local por nodo no garantiza unicidad nacional.
4. FK `clientes_financiero.id_cliente → clientes_datos_generales`: si el fragmento
   financiero vive solo en el Nodo 1 y los datos generales están fragmentados por
   departamento, la FK no puede existir en los demás nodos.
5. FK compuesta `ventas.(almacen_id, departamento_id) → almacenes(id_almacen,
   departamento_id)`: cruza fragmentos; no es aplicable entre nodos.
6. `CREATE DATABASE bolivia_distribucion`: la base la crea Docker con
   `POSTGRES_DB` (`PG_DB`). No debe ejecutarse.

### Requiere adaptación

- Renombres: `razon_social` → `nombres` + `apellidos`; `total_bs` → `total`;
  `fecha_hora` → `fecha_venta`; `nombre_almacen` → `nombre`;
  `precio_aplicado` → `precio_unitario`.
- `departamento_id` como `CHAR(2)` con FK al catálogo `departamento`; el proyecto
  usa `VARCHAR(2)` con `CHECK`.
- `clientes_financiero` cambia `saldo_pendiente`/`calificacion_riesgo`/
  `estado_credito` por `saldo_actual`/`categoria`/`estado`/`fecha_actualizacion`.
- `ventas` no tiene `id_empleado` y agrega `almacen_id`, `metodo_pago`, `estado`.
- `productos_catalogo` cambia `codigo_barras`/`descripcion` por `sku`/
  `unidad_medida`/`estado`.
- `detalle_venta` usa PK compuesta en vez de `id_detalle`.

### Aprovechable

- Catálogo `departamento` replicado como tabla de referencia (si el equipo decide
  adoptarlo).
- Atributos adicionales que enriquecen el modelo.
- Los índices propuestos coinciden en lo esencial con los actuales.

### Descartable

- `CREATE DATABASE`.
- `IDENTITY` por nodo.
- `UNIQUE` y FK no aplicables en un esquema distribuido.

## Recomendación

No reemplazar el esquema actual. Adoptar del Equipo 1 solo los atributos y el
catálogo `departamento` que el equipo decida, adaptándolos a:

- secuencias globales `INCREMENT 6`;
- restricciones `CHECK` por fragmento en lugar de FK entre nodos;
- sin `UNIQUE` globales que no se puedan garantizar.
