# Guía 2 — Pruebas punto por punto (según la consigna)

Esta guía demuestra, con comandos y resultados esperados, cada requisito de
[`instrucciones-proyecto.md`](instrucciones-proyecto.md).

> **Prerequisito:** haber completado [`guia-setup.md`](guia-setup.md). Todos los comandos se ejecutan desde la raíz del repo (`proyecto-bdd/`) en una terminal con Docker corriendo (en Windows: terminal **Ubuntu/WSL**).

## Convención usada en los comandos

Para no repetir credenciales, los ejemplos usan las variables de `.env`:

```bash
# cargar variables (hazlo una vez por terminal)
set -a; source .env; set +a
```

Atajo para consultar un nodo:
```bash
# uso: psql_nodo <servicio> "<SQL>"
psql_nodo() { docker compose exec -T "$1" psql -U "$PG_USER" -d "$PG_DB" -c "$2"; }
```

Para los comandos `python` (coordinador 2PC y `pytest`) hace falta además el
entorno virtual. Se activa una vez por terminal:
```bash
source .venv/bin/activate   # el prompt debe mostrar (.venv)
```

---

## Prueba 0 — Infraestructura (6 nodos saludables)

**Consigna:** 6 nodos PostgreSQL interconectados (La Paz, Santa Cruz, Cochabamba, Tarija, Oruro, Beni).

```bash
docker compose ps
```

**Esperado:** 6 servicios `Up (healthy)` en puertos 5441–5446.

Conectividad entre nodos (30 conexiones cruzadas):
```bash
bash scripts/test_conectividad.sh
```
**Esperado:** 30 líneas `OK` y `Conexiones fallidas: 0`.

---

## Prueba 1 — Fragmentación horizontal (Ventas / Detalle_Venta por departamento)

**Consigna:** `ventas` y `detalle_venta` fragmentadas por `departamento_id`; cada departamento en su nodo.

Conteo por nodo (debe sumar 50.000):
```bash
psql_nodo nodo1 "SELECT 'nodo1_LP' nodo, count(*) FROM ventas;"
psql_nodo nodo2 "SELECT 'nodo2_SC' nodo, count(*) FROM ventas;"
psql_nodo nodo3 "SELECT 'nodo3_CB' nodo, count(*) FROM ventas;"
psql_nodo nodo4 "SELECT 'nodo4_TJ_CH' nodo, count(*) FROM ventas;"
psql_nodo nodo5 "SELECT 'nodo5_OR_PO' nodo, count(*) FROM ventas;"
psql_nodo nodo6 "SELECT 'nodo6_BE_PA' nodo, count(*) FROM ventas;"
```
**Esperado:** 12000, 14000, 10000, 6000, 4000, 4000 (total 50000).

Ver que cada nodo solo tiene SUS departamentos (no hay filas fuera de fragmento):
```bash
bash scripts/verificar_fragmentacion.sh
```
**Esperado:** `RESULTADO: OK (0 aviso(s))`.

Probar que el CHECK rechaza una venta de otro departamento (ej. insertar SC en Nodo 1):
```bash
psql_nodo nodo1 "INSERT INTO ventas (fecha_hora,departamento_id,id_cliente,total_bs) SELECT now(),'SC',min(id_cliente),10 FROM clientes_datos_generales;"
```
**Esperado:** ERROR de `check constraint` (la fila es rechazada). Esto confirma la autonomía/aislamiento del fragmento.

> Se toma `min(id_cliente)` del propio nodo en lugar de un id fijo: así el ejemplo
> no depende de que exista un cliente con número concreto.

`detalle_venta` hereda el fragmento por FK (no hay huérfanos cruzados): lo valida `verificar_fragmentacion.sh` (“detalle_venta acotado a ventas locales”).

---

## Prueba 2 — Fragmentación horizontal derivada (Inventario por almacén local)

**Consigna:** cada nodo gestiona solo el stock de sus almacenes.

```bash
psql_nodo nodo1 "SELECT a.departamento_id, count(*) FROM inventario i JOIN almacenes a ON a.id_almacen=i.id_almacen GROUP BY 1;"
psql_nodo nodo2 "SELECT a.departamento_id, count(*) FROM inventario i JOIN almacenes a ON a.id_almacen=i.id_almacen GROUP BY 1;"
```
**Esperado:** cada nodo muestra SOLO sus departamentos (LP en nodo1, SC en nodo2, etc.). `verificar_fragmentacion.sh` lo confirma con “inventario acotado a almacenes locales”.

---

## Prueba 3 — Fragmentación vertical (Clientes)

**Consigna:** datos públicos de clientes fragmentados por departamento; datos financieros **solo** en Nodo 1 (La Paz).

Datos públicos (cada nodo tiene solo su depto):
```bash
psql_nodo nodo1 "SELECT departamento_id, count(*) FROM clientes_datos_generales GROUP BY 1;"
psql_nodo nodo4 "SELECT departamento_id, count(*) FROM clientes_datos_generales GROUP BY 1;"
```
**Esperado:** nodo1 solo `LP`; nodo4 solo `TJ`/`CH`.

Datos financieros SOLO en Nodo 1:
```bash
psql_nodo nodo1 "SELECT count(*) AS financieros_en_lp FROM clientes_financiero;"
psql_nodo nodo2 "SELECT to_regclass('public.clientes_financiero') AS tabla_en_nodo2;"
psql_nodo nodo6 "SELECT to_regclass('public.clientes_financiero') AS tabla_en_nodo6;"
```
**Esperado:** nodo1 devuelve `1500`; nodo2 y nodo6 devuelven `NULL` (la tabla no existe fuera de La Paz).

---

## Prueba 4 — Replicación de `productos_catalogo` en los 6 nodos

**Consigna:** catálogo replicado en todos los nodos; actualización desde Nodo 1.

Ver que existe en todos:
```bash
for n in nodo1 nodo2 nodo3 nodo4 nodo5 nodo6; do \
  docker compose exec -T $n psql -U "$PG_USER" -d "$PG_DB" -tAc "SELECT '$n', count(*) FROM productos_catalogo;"; \
done
```
**Esperado:** 100 en cada nodo.

Probar propagación (insertar en Nodo 1 y verlo en otro nodo, luego borrar):
```bash
psql_nodo nodo1 "INSERT INTO productos_catalogo (id_producto,codigo_barras,nombre,descripcion,precio_unitario,categoria) VALUES (999901,'TMP-999901','Prueba replica','tmp',1,'TEST') ON CONFLICT (id_producto) DO NOTHING;"
sleep 2
psql_nodo nodo2 "SELECT id_producto,nombre FROM productos_catalogo WHERE id_producto=999901;"
psql_nodo nodo1 "DELETE FROM productos_catalogo WHERE id_producto=999901;"
sleep 2
psql_nodo nodo2 "SELECT count(*) FROM productos_catalogo WHERE id_producto=999901;"
```
**Esperado:** el SELECT en nodo2 muestra el producto tras el INSERT; tras el DELETE el conteo en nodo2 vuelve a `0`. (Replicación asíncrona desde La Paz.)

---

## Prueba 5 — Transparencia de localización (vista global)

**Consigna:** desde Nodo 1 ejecutar `SELECT` sobre ventas nacionales sin saber dónde están los datos.

```bash
psql_nodo nodo1 "SELECT count(*) AS total_nacional FROM ventas_nacionales;"
psql_nodo nodo1 "SELECT nodo_origen, count(*) FROM ventas_nacionales GROUP BY nodo_origen ORDER BY 1;"
```
**Esperado:** total `50000` y desglose por nodo_origen (LP/SC/CB/TJ-CH/OR-PO/BE-PA).

La vista está definida como UNION ALL del fragmento local + tablas remotas FDW (ver `scripts/crear_vista_nacional.sh`).

---

## Prueba 6 — Consulta distribuida con JOIN entre nodos

**Consigna:** unir datos entre nodos (ej. ventas en Santa Cruz consultadas desde La Paz).

```bash
docker compose exec -T nodo1 psql -U "$PG_USER" -d "$PG_DB" -f /dev/stdin < scripts/consulta_distribuida.sql
```
(Alternativa manual, misma idea:)
```bash
psql_nodo nodo1 "SELECT v.id_venta, v.departamento_id, dv.id_producto, dv.cantidad, dv.subtotal FROM remoto_n2.ventas v JOIN remoto_n2.detalle_venta dv ON dv.id_venta = v.id_venta LIMIT 10;"
```
**Esperado:** filas de ventas de SC (`departamento_id = 'SC'`) devueltas desde Nodo 1.

---

## Prueba 7 — Transacción distribuida 2PC (transferencia de inventario)

**Consigna:** transferir inventario entre dos nodos con 2PC; si falla, rollback.

> Para esta prueba necesitás el **entorno virtual activo**
> (`source .venv/bin/activate`). Sin él, `python` falla con
> `ModuleNotFoundError: No module named 'psycopg2'`.

Ver stock antes (producto 1, almacén 2 en SC y almacén 6 en BE):
```bash
psql_nodo nodo2 "SELECT id_almacen, stock_actual FROM inventario WHERE id_almacen=2 AND id_producto=1;"
psql_nodo nodo6 "SELECT id_almacen, stock_actual FROM inventario WHERE id_almacen=6 AND id_producto=1;"
```
**Esperado:** una fila por nodo. Si alguna consulta no devuelve filas, el entorno
no está en el estado documentado: recargá con
`python scripts/datos/generar_datos.py --reset` (Guía 1, paso 6), o consultá el
id real del almacén con `psql_nodo nodo2 "SELECT id_almacen FROM almacenes ORDER BY 1;"`.

Ejecutar transferencia (Nodo 2 -> Nodo 6):
```bash
python scripts/2pc/coordinador_2pc.py \
  --origen 2 --destino 6 \
  --almacen-origen 2 --almacen-destino 6 \
  --producto 1 --cantidad 10
```
**Esperado:** `Transferencia exitosa (2PC confirmado en ambos nodos).` Repetí los
SELECT de stock: el origen bajó 10 y el destino subió 10.

Prueba de rechazo (stock insuficiente, debe hacer rollback sin mover nada):
```bash
python scripts/2pc/coordinador_2pc.py \
  --origen 2 --destino 6 \
  --almacen-origen 2 --almacen-destino 6 \
  --producto 1 --cantidad 999999
```
**Esperado:** el coordinador imprime `Error: origen sin stock suficiente ... Ejecutando ROLLBACK PREPARED...`,
sale con código 1 y muestra un traceback de `RuntimeError`. **El traceback es
esperado**: es cómo el script reporta el fallo. Los stocks deben quedar idénticos
a antes de la prueba y no debe quedar ninguna transacción preparada.

> Nota sobre la consigna “si Beni pierde conexión a mitad del traspaso, rollback en Santa Cruz”: el coordinador implementa `PREPARE/ROLLBACK PREPARED` para ambos nodos. La forma de demostrarlo en vivo es ejecutar una transferencia y cortar la red/conexión del nodo destino durante la preparación (demo guiada); el código garantiza que ante fallo no se confirma en origen.

---

## Prueba 8 — Caída de nodo y autonomía local

**Consigna:** desconectar Beni/Oruro y demostrar que los demás nodos siguen operando.

Simular caída de Nodo 6 (Beni):
```bash
docker compose stop nodo6
```

Desde Nodo 1, lo local y otros remotos siguen funcionando:
```bash
psql_nodo nodo1 "SELECT count(*) FROM ventas;"           # local LP -> funciona
psql_nodo nodo1 "SELECT count(*) FROM remoto_n2.ventas;" # remoto SC -> funciona
```
**Esperado:** ambos devuelven conteos normales.

La consulta al nodo caído falla (esperado):
```bash
psql_nodo nodo1 "SELECT count(*) FROM remoto_n6.ventas;"
```
**Esperado:** error de conexión a `srv_nodo6`.

Recuperar el nodo:
```bash
docker compose start nodo6
# esperar a que quede healthy
until docker compose exec -T nodo6 pg_isready -U "$PG_USER" -d "$PG_DB" >/dev/null 2>&1; do sleep 1; done
psql_nodo nodo1 "SELECT count(*) FROM remoto_n6.ventas;"
```
**Esperado:** vuelve a responder `4000`.

> Puedes repetir la misma prueba con `nodo5` (Oruro).

---

## Prueba 9 — Consistencia del catálogo (actualización desde La Paz)

**Consigna:** al actualizar el catálogo desde La Paz, los demás nodos reflejan el cambio.

Es la misma verificación de la Prueba 4 (INSERT/DELETE en nodo1 observado en nodo2). Para una evidencia rápida:
```bash
psql_nodo nodo1 "UPDATE productos_catalogo SET precio_unitario = precio_unitario + 1 WHERE id_producto = 1 RETURNING id_producto, precio_unitario;"
sleep 2
psql_nodo nodo3 "SELECT id_producto, precio_unitario FROM productos_catalogo WHERE id_producto = 1;"
# revertir
psql_nodo nodo1 "UPDATE productos_catalogo SET precio_unitario = precio_unitario - 1 WHERE id_producto = 1;"
```
**Esperado:** nodo3 muestra el precio ya actualizado.

---

## Prueba 10 — Automatizadas (resumen)

```bash
bash scripts/test_conectividad.sh          # 30/30 OK
bash scripts/verificar_fragmentacion.sh     # RESULTADO: OK
bash scripts/verificar_valores_guia.sh      # RESULTADO: OK (valores de las guías)
pytest tests/                               # 9 passed (con venv activo)
```

## Checklist de lo que la consigna pide vs. lo que demuestra esta guía

| Requisito consigna | Dónde se demuestra |
| :--- | :--- |
| Fragmentación horizontal ventas/detalle por depto | Prueba 1 |
| Fragmentación horizontal derivada inventario | Prueba 2 |
| Fragmentación vertical clientes (financiero solo LP) | Prueba 3 |
| Replicación catálogo en todos los nodos | Prueba 4, 9 |
| Transparencia (vista `Ventas_Nacionales` desde LP) | Prueba 5 |
| Consulta distribuida con JOIN entre nodos | Prueba 6 |
| 2PC / transferencia interdepartamental + rollback | Prueba 7 |
| Caída de nodo + autonomía local | Prueba 8 |
| 50.000 ventas distribuidas | Prueba 1 / setup |
| Pruebas automatizadas | Prueba 10 |

**Fuera de esta guía (entregables manuales):** diagramas ER (Equipo 1), capturas DataGrip por integrante, informe/documentación de defensa. Ver [`evidencia-fase3.md`](evidencia-fase3.md) y [`matriz-crud-por-nodo.md`](matriz-crud-por-nodo.md).
