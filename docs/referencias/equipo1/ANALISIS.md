# Equipo 1 — Análisis del DDL entregado

- **Archivos analizados:**
  - `original/BoliviaDistribucion_Equipo1_PostgreSQL.sql` (193 líneas)
  - `original/database.docx` (documento binario)
- **Fecha de análisis:** 2026-12-08
- **Comparado contra:** `docs/instrucciones-proyecto.md`, `init/02_tablas_base.sql`,
  `fragmentacion/nodoX.sql`
- **Decisión:** **DESCARTADO como reemplazo del esquema canónico.** Se conserva como
  modelo lógico de referencia. La adopción de atributos sueltos queda como opcional
  (ver sección 5).

## Resumen ejecutivo

El DDL del Equipo 1 propone un modelo lógico razonable (8 tablas, catálogo de
departamentos, índices y datos), pero **no puede reemplazar el esquema actual** por
dos motivos independientes:

1. **Contradice la definición oficial de entidades** de `docs/instrucciones-proyecto.md`
   (renombra columnas y cambia claves).
2. **No es compatible con un esquema distribuido**: usa `IDENTITY` por nodo, `UNIQUE`
   globales y claves foráneas que cruzan fragmentos.

El esquema canónico (Equipo 2) ya cumple la consigna: fragmentación horizontal de
`ventas`, fragmentación vertical de clientes, catálogo replicado, IDs únicos con
secuencias `INCREMENT 6` y FDW funcionando. Por eso se mantiene como DDL definitivo.

## 1. Qué aporta el `.sql`

- DDL lógico de 8 tablas con integridad referencial explícita.
- Catálogo `departamento` con los 9 departamentos, su región y capital.
- Índices para búsquedas y uniones frecuentes.
- Atributos adicionales potencialmente útiles: `email`, `fecha_registro`, `metodo_pago`,
  `estado`, `capacidad_m3`, `tipo`, `descuento`, `unidad_medida`, `fecha_actualizacion`.
- Clave primaria compuesta `(id_venta, nro_linea)` para `detalle_venta`.

## 2. `database.docx` no pertenece a este proyecto

Al extraer el texto del `.docx` aparece un esquema **MySQL genérico** de un sistema de
ventas (`CREATE DATABASE sistema_ventas`, tablas `categoria`, `articulo`, `persona`,
`rol`, `usuario`, `ingreso`, `venta`), con `AUTO_INCREMENT` y datos de ejemplo de una
tienda. No usa las entidades de BoliviaDistribución ni su fragmentación.

**Conclusión:** no aporta al modelo distribuido. No se usa como fuente.

## 3. Comparación con la definición oficial de entidades

`docs/instrucciones-proyecto.md` (fuente de verdad) define las entidades con columnas
concretas. El DDL del Equipo 1 las renombra o las cambia:

| Entidad | Consigna oficial | DDL Equipo 1 | Efecto |
| :--- | :--- | :--- | :--- |
| `clientes_datos_generales` | `razon_social`, `telefono`, `direccion`, `departamento_id` | `nombres` + `apellidos`, agrega `email` y `fecha_registro` | Renombre incompatible |
| `ventas` | `fecha_hora`, `total_bs`, `id_empleado` | `fecha_venta`, `total`, sin `id_empleado`, agrega `almacen_id` | Renombre y cambio de modelo |
| `detalle_venta` | `id_detalle`, `precio_aplicado` | PK `(id_venta, nro_linea)`, `precio_unitario`, agrega `descuento` | Cambia la PK |
| `almacenes` | `nombre_almacen` | `nombre`, agrega `capacidad_m3` y `tipo` | Renombre |
| `productos_catalogo` | `codigo_barras`, `descripcion` | `sku`, sin `descripcion`, agrega `unidad_medida` y `estado` | Renombre |
| `clientes_financiero` | `saldo_pendiente`, `calificacion_riesgo`, `estado_credito` | `saldo_actual`, `categoria`, `estado`, agrega `fecha_actualizacion` | Renombre |

Como la consigna manda sobre todo (`AGENTS.md`), adoptar estos nombres **aleja** el
proyecto de las directrices en lugar de acercarlo.

## 4. Incompatibilidades bloqueantes con el esquema distribuido

1. **`IDENTITY` por nodo** en `ventas`, `detalle_venta`, `clientes_datos_generales`,
   `almacenes` → cada nodo generaría IDs repetidos. El proyecto usa secuencias
   `INCREMENT 6` con arranque por nodo.
2. **`IDENTITY` en `productos_catalogo`** (tabla replicada) → IDs distintos por nodo.
   La consigna indica que el catálogo se origina en el Nodo 1 y se replica.
3. **`UNIQUE` globales** (`clientes.nit_ci`, `clientes.email`, `productos.sku`,
   `departamento.nombre`) → un `UNIQUE` local por nodo no garantiza unicidad nacional
   entre fragmentos.
4. **FK `clientes_financiero → clientes_datos_generales`** → el fragmento financiero
   vive solo en el Nodo 1 y los datos generales están fragmentados por departamento;
   la FK falla para clientes que no están en La Paz.
5. **FK compuesta `ventas(almacen_id, departamento_id)`** → agrega `almacen_id`, una
   columna que la consigna no define, y condiciona el modelo de ventas.
6. **`CREATE DATABASE bolivia_distribucion`** → la base la crea Docker con `PG_DB`.
   No debe ejecutarse.
7. **Cambio de PK de `detalle_venta`** → rompe el cargador, los tests y el 2PC, que
   usan `id_detalle`.

## 5. Atributos aprovechables (opcionales)

Si el equipo decide enriquecer el modelo, se adoptan **manteniendo los nombres de la
consigna**:

- `clientes_datos_generales`: `email`, `fecha_registro`
- `productos_catalogo`: `unidad_medida`, `estado`
- `almacenes`: `capacidad_m3`, `tipo`
- `ventas`: `metodo_pago`, `estado`
- `detalle_venta`: `descuento`
- `clientes_financiero`: `fecha_actualizacion`
- Catálogo `departamento` replicado en los 6 nodos (opcional; hoy los 9 códigos se
  validan con `CHECK`).

Cada atributo implica tocar juntos `init/02_tablas_base.sql`, los 6
`fragmentacion/nodoX.sql`, `scripts/datos/generar_datos.py` y `tests/`. No se adopta
nada sin una decisión explícita.

## 6. Decisión

- **No reemplazar** el esquema canónico por el DDL del Equipo 1.
- **Conservar** el `.sql` como referencia y evidencia del análisis.
- **Descartar** el `.docx` como fuente del modelo.
- El DDL definitivo del proyecto es el esquema canónico del Equipo 2, validado contra
  la consigna.
