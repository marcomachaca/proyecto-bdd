#!/usr/bin/env bash
# Verifica que el entorno actual devuelva los valores que prometen
# docs/guia-setup.md y docs/guia-pruebas-consigna.md.
#
# Solo lectura: no modifica datos. Útil antes de una demostración, para
# confirmar que los comandos de las guías dan el resultado esperado.
#
# Uso: bash scripts/verificar_valores_guia.sh
# Salida: 0 si todo coincide, 1 si algo difiere.
set -uo pipefail
cd "$(dirname "$0")/.."
source .env

# Valores documentados por nodo.
declare -A VENTAS=(
  [1]=12000
  [2]=14000
  [3]=10000
  [4]=6000
  [5]=4000
  [6]=4000
)
declare -A ALMACENES=(
  [1]="1"
  [2]="2"
  [3]="3"
  [4]="4,10"
  [5]="5,11"
  [6]="6,12"
)

fallos=0
avisos=0

psql_nodo() { # $1 = nodo, $2 = SQL
  docker compose exec -T "nodo$1" psql -U "$PG_USER" -d "$PG_DB" \
    -tAc "$2" 2>/dev/null | tr -d '[:space:]'
}

ok()    { echo "  OK    $*"; }
fallo() { echo "  FALLO $*"; fallos=$((fallos + 1)); }
aviso() { echo "  AVISO $*"; avisos=$((avisos + 1)); }

echo ">>> Verificando los valores documentados en las guías"

for i in 1 2 3 4 5 6; do
  echo "== nodo$i =="

  if ! docker compose ps --services --status running | grep -qx "nodo$i"; then
    fallo "el contenedor nodo$i no está en ejecución"
    continue
  fi

  # Guía 2, Prueba 1: ventas por nodo.
  n_ventas=$(psql_nodo "$i" "SELECT count(*) FROM ventas;")
  if [ "$n_ventas" = "${VENTAS[$i]}" ]; then
    ok "ventas = ${VENTAS[$i]}"
  else
    fallo "ventas = ${n_ventas:-0}, se esperaban ${VENTAS[$i]} (recargá con --reset)"
  fi

  # Guía 2, Prueba 4: catálogo replicado.
  n_catalogo=$(psql_nodo "$i" "SELECT count(*) FROM productos_catalogo;")
  if [ "$n_catalogo" = "100" ]; then
    ok "productos_catalogo = 100"
  else
    fallo "productos_catalogo = ${n_catalogo:-0}, se esperaban 100"
  fi

  # Guía 2, Prueba 3: 250 clientes por nodo.
  n_clientes=$(psql_nodo "$i" "SELECT count(*) FROM clientes_datos_generales;")
  if [ "$n_clientes" = "250" ]; then
    ok "clientes_datos_generales = 250"
  else
    fallo "clientes_datos_generales = ${n_clientes:-0}, se esperaban 250"
  fi

  # Guía 2, Prueba 7: ids de almacén que usan los ejemplos.
  almacenes=$(psql_nodo "$i" \
    "SELECT coalesce(string_agg(id_almacen::text, ',' ORDER BY id_almacen), '')
     FROM almacenes;")
  if [ "$almacenes" = "${ALMACENES[$i]}" ]; then
    ok "almacenes = ${ALMACENES[$i]}"
  else
    fallo "almacenes = ${almacenes:-vacío}, se esperaban ${ALMACENES[$i]} (recargá con --reset)"
  fi

  # Unicidad nacional: cada nodo arranca sus ventas en su número.
  min_venta=$(psql_nodo "$i" "SELECT coalesce(min(id_venta), 0) FROM ventas;")
  if [ "$min_venta" = "$i" ]; then
    ok "min(id_venta) = $i"
  else
    fallo "min(id_venta) = ${min_venta:-0}, se esperaba $i (recargá con --reset)"
  fi
done

echo "== Verificación global (desde nodo1) =="

# Guía 2, Prueba 5: total nacional vía la vista.
tiene_vista=$(psql_nodo 1 "SELECT to_regclass('public.ventas_nacionales') IS NOT NULL;")
if [ "$tiene_vista" = "t" ]; then
  total=$(psql_nodo 1 "SELECT count(*) FROM ventas_nacionales;")
  if [ "$total" = "50000" ]; then
    ok "ventas_nacionales = 50000"
  else
    fallo "ventas_nacionales = ${total:-0}, se esperaban 50000"
  fi
else
  aviso "la vista ventas_nacionales no existe (ejecutá crear_vista_nacional.sh)"
fi

# Guía 1, paso 7: conteo remoto por FDW.
ventas_sc=$(psql_nodo 1 "SELECT count(*) FROM remoto_n2.ventas;")
if [ "$ventas_sc" = "14000" ]; then
  ok "remoto_n2.ventas = 14000"
else
  fallo "remoto_n2.ventas = ${ventas_sc:-0}, se esperaban 14000 (¿FDW importado?)"
fi

# Guía 2, Prueba 3: financiero centralizado.
n_fin=$(psql_nodo 1 "SELECT count(*) FROM clientes_financiero;")
if [ "$n_fin" = "1500" ]; then
  ok "clientes_financiero en nodo1 = 1500"
else
  fallo "clientes_financiero en nodo1 = ${n_fin:-0}, se esperaban 1500"
fi

for j in 2 3 4 5 6; do
  existe=$(psql_nodo "$j" "SELECT to_regclass('public.clientes_financiero') IS NOT NULL;")
  if [ "$existe" = "f" ]; then
    ok "clientes_financiero ausente en nodo$j"
  else
    fallo "clientes_financiero existe en nodo$j (debería vivir solo en nodo1)"
  fi
done

echo
if [ "$fallos" -eq 0 ]; then
  echo "RESULTADO: OK ($avisos aviso(s)) — las guías devuelven lo documentado"
  exit 0
else
  echo "RESULTADO: $fallos FALLO(S), $avisos aviso(s)"
  exit 1
fi
