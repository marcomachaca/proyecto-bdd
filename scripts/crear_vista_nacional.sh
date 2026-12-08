#!/usr/bin/env bash
# Crea/actualiza la vista nacional de ventas en el Nodo 1 (La Paz).
#
# La vista une el fragmento local con los fragmentos remotos importados
# por postgres_fdw (esquemas remoto_nX). Es idempotente.
#
# Requiere: ./scripts/fdw_servidores.sh y ./scripts/fdw_importar.sh
set -euo pipefail
cd "$(dirname "$0")/.."
source .env

existe=$(docker compose exec -T nodo1 psql -U "$PG_USER" -d "$PG_DB" \
  -tAc "SELECT count(*) FROM pg_foreign_table ft JOIN pg_class c ON c.oid = ft.ftrelid JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname LIKE 'remoto_n%';" \
  | tr -d '[:space:]')
if [ "${existe:-0}" = "0" ]; then
  echo "FALLO: no hay tablas foráneas importadas en nodo1."
  echo "      Ejecuta antes: ./scripts/fdw_servidores.sh && ./scripts/fdw_importar.sh"
  exit 1
fi

docker compose exec -T nodo1 psql -U "$PG_USER" -d "$PG_DB" -v ON_ERROR_STOP=1 <<'SQL'
CREATE OR REPLACE VIEW ventas_nacionales AS
SELECT id_venta, fecha_hora, departamento_id, id_cliente, id_empleado, total_bs, 'LP'::text AS nodo_origen
FROM ventas
UNION ALL
SELECT id_venta, fecha_hora, departamento_id, id_cliente, id_empleado, total_bs, 'SC'::text AS nodo_origen
FROM remoto_n2.ventas
UNION ALL
SELECT id_venta, fecha_hora, departamento_id, id_cliente, id_empleado, total_bs, 'CB'::text AS nodo_origen
FROM remoto_n3.ventas
UNION ALL
SELECT id_venta, fecha_hora, departamento_id, id_cliente, id_empleado, total_bs, 'TJ/CH'::text AS nodo_origen
FROM remoto_n4.ventas
UNION ALL
SELECT id_venta, fecha_hora, departamento_id, id_cliente, id_empleado, total_bs, 'OR/PO'::text AS nodo_origen
FROM remoto_n5.ventas
UNION ALL
SELECT id_venta, fecha_hora, departamento_id, id_cliente, id_empleado, total_bs, 'BE/PA'::text AS nodo_origen
FROM remoto_n6.ventas;
SQL

echo "Listo: vista ventas_nacionales creada en nodo1."
