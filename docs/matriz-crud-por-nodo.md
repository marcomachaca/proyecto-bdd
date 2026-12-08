# Matriz de distribución de datos (CRUD por nodo)

Fuente de verdad: `init/02_tablas_base.sql`, `fragmentacion/nodoX.sql`,
`scripts/aplicar_replicacion_equipo3.sh` y `scripts/fdw_importar.sh`.

Convención:
- **C/R/U/D**: operación permitida sobre el fragmento/réplica local del nodo.
- **R (FDW)**: lectura remota desde otro nodo mediante tablas foráneas `remoto_nX.*` (no es copia local).
- **-**: no aplica / no existe en ese nodo.

| Tabla | Nodo 1 (LP) | Nodo 2 (SC) | Nodo 3 (CB) | Nodo 4 (TJ,CH) | Nodo 5 (OR,PO) | Nodo 6 (BE,PA) | Estrategia |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `productos_catalogo` | C,R,U,D (publicador) | R (réplica; actualizaciones vía replicación desde Nodo 1) | R (réplica; actualizaciones vía replicación desde Nodo 1) | R (réplica; actualizaciones vía replicación desde Nodo 1) | R (réplica; actualizaciones vía replicación desde Nodo 1) | R (réplica; actualizaciones vía replicación desde Nodo 1) | Replicación lógica total (PUBLICATION `pub_productos` en Nodo 1 / SUBSCRIPTION en 2-6). |
| `clientes_datos_generales` | C,R,U,D (solo LP) | C,R,U,D (solo SC) | C,R,U,D (solo CB) | C,R,U,D (solo TJ,CH) | C,R,U,D (solo OR,PO) | C,R,U,D (solo BE,PA) | Fragmentación vertical (datos públicos) + horizontal por `departamento_id` (CHECK por nodo). |
| `clientes_financiero` | C,R,U,D | - | - | - | - | - | Fragmentación vertical: datos sensibles centralizados exclusivamente en Nodo 1. |
| `almacenes` | C,R,U,D (solo LP) | C,R,U,D (solo SC) | C,R,U,D (solo CB) | C,R,U,D (solo TJ,CH) | C,R,U,D (solo OR,PO) | C,R,U,D (solo BE,PA) | Fragmentación horizontal derivada por `departamento_id`. |
| `inventario` | C,R,U,D (almacenes LP) | C,R,U,D (almacenes SC) | C,R,U,D (almacenes CB) | C,R,U,D (almacenes TJ,CH) | C,R,U,D (almacenes OR,PO) | C,R,U,D (almacenes BE,PA) | Fragmentación horizontal derivada (acotada por FK a `almacenes` locales). |
| `ventas` | C,R,U,D (solo LP) | C,R,U,D (solo SC) | C,R,U,D (solo CB) | C,R,U,D (solo TJ,CH) | C,R,U,D (solo OR,PO) | C,R,U,D (solo BE,PA) | Fragmentación horizontal por `departamento_id`; consulta global vía `ventas_nacionales` (UNION ALL local + FDW). |
| `detalle_venta` | C,R,U,D (de ventas LP) | C,R,U,D (de ventas SC) | C,R,U,D (de ventas CB) | C,R,U,D (de ventas TJ,CH) | C,R,U,D (de ventas OR,PO) | C,R,U,D (de ventas BE,PA) | Fragmentación horizontal derivada por FK a `ventas` locales. |

## Notas

- Los nodos 2-6 no tienen tabla local `clientes_financiero` (se elimina por `scripts/aplicar_replicacion_equipo3.sh`).
- `ventas_nacionales` existe en Nodo 1 y lee el fragmento local + `remoto_n2..n6.ventas` por FDW (transparencia de fragmentación/localización para consultas).
- Las escrituras de catálogo deben realizarse en Nodo 1; los suscriptores las reciben de forma asíncrona.
- El coordinador 2PC (`scripts/2pc/coordinador_2pc.py`) actualiza `inventario` local en dos nodos distintos con `PREPARE/COMMIT/ROLLBACK PREPARED`.
