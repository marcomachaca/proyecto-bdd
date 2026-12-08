-- Consulta distribuida de ejemplo (ejecutar en Nodo 1 / La Paz).
-- Agrega ventas de Santa Cruz (Nodo 2) leyendo tablas foráneas por FDW.
-- Demuestra un JOIN distribuido entre dos tablas remotas del mismo nodo.
--
-- Ejecutar:
--   source .env
--   docker compose exec -T nodo1 psql -U "$PG_USER" -d "$PG_DB" -f - < scripts/consulta_distribuida.sql

SELECT
    d.id_producto,
    count(DISTINCT v.id_venta) AS ventas,
    sum(d.cantidad)            AS unidades,
    sum(d.subtotal)            AS total_bs
FROM remoto_n2.ventas v
JOIN remoto_n2.detalle_venta d ON d.id_venta = v.id_venta
WHERE v.departamento_id = 'SC'
GROUP BY d.id_producto
ORDER BY total_bs DESC
LIMIT 10;
