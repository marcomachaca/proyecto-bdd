#!/usr/bin/env bash
# ============================================================
# Equipo 3 — Fragmentación vertical de clientes + replicación
# lógica de productos_catalogo (adaptado al esquema canónico).
#
# Cumple la consigna:
# - clientes_financiero: SOLO en Nodo 1 (La Paz).
# - productos_catalogo: replicada por PUBLICATION/SUBSCRIPTION
#   desde Nodo 1 hacia nodos 2-6.
#
# Requisitos:
#   - Ejecutar desde la raíz del repositorio.
#   - .env con PG_USER, PG_PASSWORD y PG_DB.
#   - Los seis nodos Docker activos.
#   - Haber ejecutado ./scripts/aplicar_fragmentacion.sh
#
# Idempotente. No usa DROP ... CASCADE.
# ============================================================
set -Eeuo pipefail
cd "$(dirname "$0")/.."
source .env

: "${PG_USER:?Falta PG_USER en .env}"
: "${PG_PASSWORD:?Falta PG_PASSWORD en .env}"
: "${PG_DB:?Falta PG_DB en .env}"

psql_nodo() {
  local nodo="$1"; shift
  docker compose exec -T "$nodo" \
    psql -X -U "$PG_USER" -d "$PG_DB" -v ON_ERROR_STOP=1 "$@"
}

valor_nodo() {
  local nodo="$1" sql="$2"
  docker compose exec -T "$nodo" \
    psql -X -U "$PG_USER" -d "$PG_DB" -v ON_ERROR_STOP=1 -tAc "$sql" \
    | tr -d '[:space:]'
}

echo ">>> 1. Comprobando que los seis nodos estén activos"
for i in 1 2 3 4 5 6; do
  if ! docker compose ps --services --status running | grep -qx "nodo$i"; then
    echo "ERROR: nodo$i no está en ejecución. Ejecuta: docker compose up -d --wait" >&2
    exit 1
  fi
done
echo "    Los seis nodos están activos."

echo ">>> 2. Comprobando tablas requeridas"
for i in 1 2 3 4 5 6; do
  existe=$(valor_nodo "nodo$i" "SELECT to_regclass('public.productos_catalogo') IS NOT NULL;")
  if [[ "$existe" != "t" ]]; then
    echo "ERROR: falta public.productos_catalogo en nodo$i. Ejecuta ./scripts/aplicar_fragmentacion.sh" >&2
    exit 1
  fi
done
# clientes_financiero debe existir en nodo1 (puede ya no existir en 2-6 si se reaplica)
existe_cf1=$(valor_nodo nodo1 "SELECT to_regclass('public.clientes_financiero') IS NOT NULL;")
if [[ "$existe_cf1" != "t" ]]; then
  echo "ERROR: falta public.clientes_financiero en nodo1." >&2
  exit 1
fi
echo "    Tablas requeridas presentes."

echo ">>> 3. Prevalidación (sin pérdida de datos)"
# No eliminar financiero secundario si contiene filas.
for i in 2 3 4 5 6; do
  existe=$(valor_nodo "nodo$i" "SELECT to_regclass('public.clientes_financiero') IS NOT NULL;")
  if [[ "$existe" == "t" ]]; then
    filas=$(valor_nodo "nodo$i" "SELECT count(*) FROM public.clientes_financiero;")
    if [[ "$filas" != "0" ]]; then
      echo "ERROR: nodo$i.clientes_financiero contiene $filas fila(s). Migra/valida antes de continuar." >&2
      exit 1
    fi
  fi
done

# Para replicación: si ya hay suscripción, ok. Si no, permitimos copy_data=false
# cuando el catálogo ya está cargado e igual en cantidad (entorno ya poblado).
pub_count=$(valor_nodo nodo1 "SELECT count(*) FROM public.productos_catalogo;")
for i in 2 3 4 5 6; do
  sub=$(valor_nodo "nodo$i" "SELECT EXISTS (SELECT 1 FROM pg_subscription WHERE subname='sub_productos_n$i');")
  if [[ "$sub" != "t" ]]; then
    filas=$(valor_nodo "nodo$i" "SELECT count(*) FROM public.productos_catalogo;")
    if [[ "$filas" != "0" && "$filas" != "$pub_count" ]]; then
      echo "ERROR: nodo$i.productos_catalogo tiene $filas filas pero nodo1 tiene $pub_count (y no hay suscripción)." >&2
      echo "       Respalda/compara antes de continuar." >&2
      exit 1
    fi
  fi
done
echo "    Prevalidación OK."

echo ">>> 4. Fragmentación vertical: clientes_financiero SOLO en nodo1"
for i in 2 3 4 5 6; do
  psql_nodo "nodo$i" -q <<'SQL'
DROP TABLE IF EXISTS public.clientes_financiero;
SQL
  echo "    clientes_financiero retirada de nodo$i"
done

central=$(valor_nodo nodo1 "SELECT to_regclass('public.clientes_financiero') IS NOT NULL;")
[[ "$central" == "t" ]] || { echo "ERROR: clientes_financiero no está en nodo1." >&2; exit 1; }
for i in 2 3 4 5 6; do
  existe=$(valor_nodo "nodo$i" "SELECT to_regclass('public.clientes_financiero') IS NOT NULL;")
  [[ "$existe" == "f" ]] || { echo "ERROR: clientes_financiero todavía existe en nodo$i." >&2; exit 1; }
done
echo "    Fragmentación vertical verificada."

echo ">>> 5. Publicación lógica en nodo1 (productos_catalogo)"
psql_nodo nodo1 -q <<'SQL'
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'pub_productos') THEN
    CREATE PUBLICATION pub_productos FOR TABLE public.productos_catalogo;
  ELSIF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'pub_productos' AND schemaname = 'public' AND tablename = 'productos_catalogo'
  ) THEN
    ALTER PUBLICATION pub_productos ADD TABLE public.productos_catalogo;
  END IF;
END
$$;
SQL
echo "    Publicación pub_productos lista."

echo ">>> 6. Suscripciones en nodos 2 al 6"
# Escapa valores para conninfo de libpq.
conn_escape() {
  local value="$1"
  value="${value//\\/\\\\}"
  value="${value//\'/\\\'}"
  printf "'%s'" "$value"
}
CONNINFO="host=nodo1 port=5432 dbname=$(conn_escape "$PG_DB") user=$(conn_escape "$PG_USER") password=$(conn_escape "$PG_PASSWORD")"

for i in 2 3 4 5 6; do
  nombre="sub_productos_n$i"
  existe=$(valor_nodo "nodo$i" "SELECT EXISTS (SELECT 1 FROM pg_subscription WHERE subname = '$nombre');")
  if [[ "$existe" == "t" ]]; then
    echo "    $nombre ya existe; no se duplica."
    continue
  fi

  filas=$(valor_nodo "nodo$i" "SELECT count(*) FROM public.productos_catalogo;")
  copy_data="true"
  if [[ "$filas" != "0" ]]; then
    # Datos ya cargados (entorno existente): evitar conflicto de copia inicial.
    copy_data="false"
    echo "    nodo$i ya tiene $filas productos; se crea suscripción con copy_data=false."
  fi

  psql_nodo "nodo$i" -q -v conninfo="$CONNINFO" <<SQL
CREATE SUBSCRIPTION $nombre
  CONNECTION :'conninfo'
  PUBLICATION pub_productos
  WITH (copy_data = $copy_data, create_slot = true, enabled = true);
SQL
  echo "    $nombre creada en nodo$i (copy_data=$copy_data)"
done

echo ">>> 7. Verificación"
pub=$(valor_nodo nodo1 "SELECT EXISTS (SELECT 1 FROM pg_publication WHERE pubname='pub_productos');")
[[ "$pub" == "t" ]] || { echo "ERROR: no se encontró pub_productos en nodo1." >&2; exit 1; }
for i in 2 3 4 5 6; do
  sus=$(valor_nodo "nodo$i" "SELECT count(*) FROM pg_subscription WHERE subname='sub_productos_n$i';")
  [[ "$sus" == "1" ]] || { echo "ERROR: falta suscripción en nodo$i." >&2; exit 1; }
  cf=$(valor_nodo "nodo$i" "SELECT to_regclass('public.clientes_financiero') IS NULL;")
  [[ "$cf" == "t" ]] || { echo "ERROR: clientes_financiero aún existe en nodo$i." >&2; exit 1; }
done
echo
echo "RESULTADO: configuración del Equipo 3 aplicada."
echo " - clientes_financiero: centralizada SOLO en nodo1."
echo " - productos_catalogo: publicada desde nodo1 y suscrita en nodos 2..6."
echo "Nota: la sincronización puede tardar unos segundos; verifica con:"
echo "  docker compose exec -T nodo2 psql -U \"\$PG_USER\" -d \"\$PG_DB\" -c \"SELECT * FROM pg_stat_subscription;\""
