"""Coordinador de transacciones distribuidas (2PC) entre nodos.

Ejemplo: transferir stock de un producto desde un almacén origen hacia un
almacén destino (posiblemente en otro nodo) usando PREPARE TRANSACTION /
COMMIT PREPARED / ROLLBACK PREPARED.

Uso (desde la raíz del repo, con .env cargado por el entorno o dotenv):
    python scripts/2pc/coordinador_2pc.py --origen 2 --destino 6 \
        --almacen-origen 2 --almacen-destino 6 --producto 1 --cantidad 10

Requiere: entorno Docker levantado y max_prepared_transactions habilitado
(ya configurado en docker-compose.yml).
"""

from __future__ import annotations

import argparse
import os
import uuid

import psycopg2
from dotenv import load_dotenv

load_dotenv()

DB_CFG = dict(
    host="localhost",
    dbname=os.getenv("PG_DB", "bdd_logistica"),
    user=os.getenv("PG_USER", "postgres"),
    password=os.getenv("PG_PASSWORD", "postgres"),
)

PUERTOS = {1: 5441, 2: 5442, 3: 5443, 4: 5444, 5: 5445, 6: 5446}


def conectar_nodo(nodo: int):
    puerto = PUERTOS.get(nodo)
    if puerto is None:
        raise ValueError(f"nodo inválido: {nodo} (válidos: 1..6)")
    conn = psycopg2.connect(port=puerto, **DB_CFG)
    conn.autocommit = True  # PREPARE/COMMIT PREPARED se ejecutan fuera de tx implícita
    return conn


def _tx_name(prefix: str) -> str:
    # identificador seguro (sin comillas) y único por ejecución
    return f"{prefix}_{uuid.uuid4().hex[:12]}"


def transferir_stock(
    nodo_origen: int,
    nodo_destino: int,
    almacen_origen: int,
    almacen_destino: int,
    id_producto: int,
    cantidad: int,
) -> None:
    if cantidad <= 0:
        raise ValueError("cantidad debe ser > 0")
    if nodo_origen == nodo_destino and almacen_origen == almacen_destino:
        raise ValueError("origen y destino deben ser distintos")

    conn_o = conectar_nodo(nodo_origen)
    conn_d = conectar_nodo(nodo_destino)
    tx_o = _tx_name("tx_o")
    tx_d = _tx_name("tx_d")
    prepared_o = prepared_d = False

    try:
        # FASE 1: PREPARAR (ambos nodos deben confirmar que pueden committear)
        with conn_o.cursor() as cur:
            cur.execute("BEGIN;")
            cur.execute(
                """
                UPDATE inventario
                   SET stock_actual = stock_actual - %s
                 WHERE id_almacen = %s AND id_producto = %s
                   AND stock_actual >= %s;
                """,
                (cantidad, almacen_origen, id_producto, cantidad),
            )
            if cur.rowcount != 1:
                raise RuntimeError(
                    f"origen sin stock suficiente o fila inexistente "
                    f"(almacen={almacen_origen}, producto={id_producto})"
                )
            cur.execute(f"PREPARE TRANSACTION '{tx_o}';")
            prepared_o = True

        with conn_d.cursor() as cur:
            cur.execute("BEGIN;")
            cur.execute(
                """
                UPDATE inventario
                   SET stock_actual = stock_actual + %s
                 WHERE id_almacen = %s AND id_producto = %s;
                """,
                (cantidad, almacen_destino, id_producto),
            )
            if cur.rowcount != 1:
                raise RuntimeError(
                    f"destino sin fila de inventario "
                    f"(almacen={almacen_destino}, producto={id_producto})"
                )
            cur.execute(f"PREPARE TRANSACTION '{tx_d}';")
            prepared_d = True

        # FASE 2: COMMIT PREPARED (solo si ambos quedaron preparados)
        with conn_o.cursor() as cur:
            cur.execute(f"COMMIT PREPARED '{tx_o}';")
            prepared_o = False
        with conn_d.cursor() as cur:
            cur.execute(f"COMMIT PREPARED '{tx_d}';")
            prepared_d = False

        print("Transferencia exitosa (2PC confirmado en ambos nodos).")

    except Exception as exc:
        # Revertir TODAS las transacciones que hayan quedado preparadas.
        print(f"Error: {exc}. Ejecutando ROLLBACK PREPARED...")
        for conn, name, prepared in ((conn_o, tx_o, prepared_o), (conn_d, tx_d, prepared_d)):
            if not prepared:
                continue
            try:
                with conn.cursor() as cur:
                    cur.execute(f"ROLLBACK PREPARED '{name}';")
                print(f"Rollback aplicado: {name}")
            except Exception as rb_exc:  # noqa: BLE001
                # Si no estaba preparada o ya se resolvió, lo reportamos.
                print(f"No se pudo revertir {name}: {rb_exc}")
        raise
    finally:
        conn_o.close()
        conn_d.close()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--origen", type=int, required=True, help="nodo origen (1-6)")
    parser.add_argument("--destino", type=int, required=True, help="nodo destino (1-6)")
    parser.add_argument("--almacen-origen", type=int, required=True)
    parser.add_argument("--almacen-destino", type=int, required=True)
    parser.add_argument("--producto", type=int, required=True)
    parser.add_argument("--cantidad", type=int, required=True)
    args = parser.parse_args()

    transferir_stock(
        nodo_origen=args.origen,
        nodo_destino=args.destino,
        almacen_origen=args.almacen_origen,
        almacen_destino=args.almacen_destino,
        id_producto=args.producto,
        cantidad=args.cantidad,
    )


if __name__ == "__main__":
    main()
