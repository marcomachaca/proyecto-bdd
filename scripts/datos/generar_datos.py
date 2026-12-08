"""Genera y carga datos de prueba para BoliviaDistribución.

Crea 100 productos de catálogo (publicados desde el Nodo 1 y replicados por
suscripción lógica a los demás nodos), 250 clientes por nodo, almacenes e
inventario locales y 50.000 ventas distribuidas por departamento
(12.000 + 14.000 + 10.000 + 6.000 + 4.000 + 4.000).
El fragmento financiero de clientes queda centralizado en el Nodo 1.

Uso:
    python scripts/datos/generar_datos.py           # carga inicial
    python scripts/datos/generar_datos.py --reset   # borra y recarga

--reset borra los fragmentos locales y reinicia las secuencias, así que los
ids vuelven a arrancar en el número de cada nodo (almacén 2 en Santa Cruz,
almacén 6 en Beni), igual que en una primera carga.

Requiere el entorno Docker levantado y el esquema aplicado
(scripts/aplicar_fragmentacion.sh). Para replicación lógica del catálogo,
ejecutar antes scripts/aplicar_replicacion_equipo3.sh.
"""

import argparse
import os
import random
import time
from datetime import datetime, timedelta

import psycopg2
from dotenv import load_dotenv
from faker import Faker
from psycopg2.extras import execute_values

load_dotenv()

fake = Faker("es_ES")
random.seed(42)
Faker.seed(42)

DB_USER = os.getenv("PG_USER", "postgres")
DB_PASS = os.getenv("PG_PASSWORD", "postgres")
DB_NAME = os.getenv("PG_DB", "bdd_logistica")

NODOS = [
    {"id": 1, "nombre": "La Paz", "puerto": 5441, "deptos": ["LP"], "ventas": 12000},
    {"id": 2, "nombre": "Santa Cruz", "puerto": 5442, "deptos": ["SC"], "ventas": 14000},
    {"id": 3, "nombre": "Cochabamba", "puerto": 5443, "deptos": ["CB"], "ventas": 10000},
    {"id": 4, "nombre": "Tarija/Chuquisaca", "puerto": 5444, "deptos": ["TJ", "CH"], "ventas": 6000},
    {"id": 5, "nombre": "Oruro/Potosí", "puerto": 5445, "deptos": ["OR", "PO"], "ventas": 4000},
    {"id": 6, "nombre": "Beni/Pando", "puerto": 5446, "deptos": ["BE", "PA"], "ventas": 4000},
]

CATEGORIAS = [
    "Alimentos",
    "Bebidas",
    "Limpieza",
    "Electrodomésticos",
    "Construcción",
    "Ferretería",
]


def conectar(nodo):
    return psycopg2.connect(
        host="localhost",
        port=nodo["puerto"],
        dbname=DB_NAME,
        user=DB_USER,
        password=DB_PASS,
    )


SECUENCIAS = (
    "seq_clientes",
    "seq_almacenes",
    "seq_ventas",
    "seq_detalle_venta",
)


def truncar_local(cur, nodo_id):
    """Borra los datos del fragmento local para recargar desde cero."""
    # clientes_financiero existe solo en Nodo 1 (fragmentación vertical, Equipo 3).
    financiero = ", clientes_financiero" if nodo_id == 1 else ""
    cur.execute(
        f"""
        TRUNCATE detalle_venta, ventas, inventario, almacenes,
                 clientes_datos_generales{financiero} CASCADE;
        """
    )
    reiniciar_secuencias(cur, nodo_id)


def reiniciar_secuencias(cur, nodo_id):
    """Devuelve las secuencias al arranque nacional del nodo.

    TRUNCATE no reinicia una secuencia que no es OWNED BY su columna, así que
    sin este paso cada --reset desplaza los ids: el nodo 2 pasaría de almacén 2
    a 8. Se replica el desfase de fragmentacion/nodoX.sql (INCREMENT 6,
    arranque en el número del nodo) para conservar la unicidad nacional.
    """
    for secuencia in SECUENCIAS:
        cur.execute(f"SELECT setval('{secuencia}', %s, false);", (nodo_id,))


def generar_catalogo(n_productos=100):
    productos = []
    for i in range(1, n_productos + 1):
        codigo = f"777{i:010d}"
        nombre = f"{fake.word().capitalize()} {fake.word().capitalize()} {i}"
        descripcion = fake.sentence(nb_words=6)
        precio = round(random.uniform(15.0, 1500.0), 2)
        categoria = random.choice(CATEGORIAS)
        productos.append((i, codigo, nombre, descripcion, precio, categoria))
    return productos


def cargar_nodo(nodo, productos, mapa_precios, fecha_base, reset):
    conn = conectar(nodo)
    try:
        cur = conn.cursor()

        if reset:
            print(f"--- Limpiando Nodo {nodo['id']} ---")
            truncar_local(cur, nodo["id"])

        # 1. Catálogo: se publica desde Nodo 1. Si hay replicación lógica activa
        # (suscripción), los nodos 2-6 reciben los datos desde Nodo 1.
        es_suscriptor = False
        if nodo["id"] != 1:
            cur.execute(
                """
                SELECT EXISTS (
                    SELECT 1 FROM pg_subscription
                    WHERE subname = %s
                );
                """,
                (f"sub_productos_n{nodo['id']}",),
            )
            es_suscriptor = cur.fetchone()[0]

        if es_suscriptor:
            # La suscripción puede existir pero la copia inicial aún estar en curso.
            for _ in range(30):
                cur.execute("SELECT count(*) FROM productos_catalogo;")
                if cur.fetchone()[0] >= len(mapa_precios):
                    break
                print(f"    esperando replicación de catálogo en nodo {nodo['id']}...")
                time.sleep(1)
            else:
                cur.execute("SELECT count(*) FROM productos_catalogo;")
                n = cur.fetchone()[0]
                raise RuntimeError(
                    f"Catálogo incompleto en nodo {nodo['id']} ({n}/{len(mapa_precios)}). "
                    "Verifica la suscripción de replicación."
                )
        else:
            execute_values(
                cur,
                """
                INSERT INTO productos_catalogo
                    (id_producto, codigo_barras, nombre, descripcion, precio_unitario, categoria)
                VALUES %s
                ON CONFLICT (id_producto) DO UPDATE SET
                    codigo_barras   = EXCLUDED.codigo_barras,
                    nombre          = EXCLUDED.nombre,
                    descripcion     = EXCLUDED.descripcion,
                    precio_unitario = EXCLUDED.precio_unitario,
                    categoria       = EXCLUDED.categoria;
                """,
                productos,
            )

        # 2. Almacenes e inventario locales.
        almacenes = [
            (f"Almacén Central {depto}", depto, fake.address()[:180])
            for depto in nodo["deptos"]
        ]
        almacenes_ids = execute_values(
            cur,
            """
            INSERT INTO almacenes (nombre_almacen, departamento_id, direccion)
            VALUES %s RETURNING id_almacen;
            """,
            almacenes,
            fetch=True,
        )
        inventario = [
            (id_almacen, id_producto, random.randint(100, 2000), 20)
            for (id_almacen,) in almacenes_ids
            for id_producto in mapa_precios
        ]
        execute_values(
            cur,
            """
            INSERT INTO inventario (id_almacen, id_producto, stock_actual, stock_minimo)
            VALUES %s ON CONFLICT DO NOTHING;
            """,
            inventario,
        )

        # 3. Clientes locales del fragmento.
        clientes = []
        for _ in range(250):
            depto = random.choice(nodo["deptos"])
            clientes.append(
                (
                    fake.numerify("#########"),
                    fake.company()[:140],
                    fake.phone_number()[:25],
                    fake.address()[:180],
                    depto,
                )
            )
        clientes_creados = execute_values(
            cur,
            """
            INSERT INTO clientes_datos_generales
                (nit_ci, razon_social, telefono, direccion, departamento_id)
            VALUES %s RETURNING id_cliente, departamento_id;
            """,
            clientes,
            fetch=True,
        )

        # 4. Ventas y detalle.
        ventas_lote = []
        detalles_temp = []
        for _ in range(nodo["ventas"]):
            id_cliente, depto = random.choice(clientes_creados)
            fecha = fecha_base + timedelta(
                days=random.randint(0, 325), minutes=random.randint(0, 1439)
            )
            id_empleado = random.randint(1, 40)

            items = []
            total_venta = 0.0
            for id_producto in random.sample(list(mapa_precios), random.randint(1, 3)):
                cantidad = random.randint(1, 10)
                precio = mapa_precios[id_producto]
                subtotal = round(cantidad * precio, 2)
                total_venta = round(total_venta + subtotal, 2)
                items.append((id_producto, cantidad, precio, subtotal))

            ventas_lote.append(
                (fecha, depto, id_cliente, id_empleado, total_venta)
            )
            detalles_temp.append(items)

        ventas_ids = execute_values(
            cur,
            """
            INSERT INTO ventas
                (fecha_hora, departamento_id, id_cliente, id_empleado, total_bs)
            VALUES %s RETURNING id_venta;
            """,
            ventas_lote,
            fetch=True,
        )

        detalles_lote = [
            (id_venta, id_producto, cantidad, precio, subtotal)
            for (id_venta,), items in zip(ventas_ids, detalles_temp)
            for id_producto, cantidad, precio, subtotal in items
        ]
        execute_values(
            cur,
            """
            INSERT INTO detalle_venta
                (id_venta, id_producto, cantidad, precio_aplicado, subtotal)
            VALUES %s;
            """,
            detalles_lote,
        )

        conn.commit()
        return [id_cliente for (id_cliente, _) in clientes_creados]
    finally:
        conn.close()


def cargar_financiero(clientes_ids):
    """Centraliza el fragmento financiero de todos los clientes en el Nodo 1."""
    conn = conectar(NODOS[0])
    try:
        with conn.cursor() as cur:
            financiero = []
            for id_cliente in clientes_ids:
                limite = round(random.uniform(5000.0, 100000.0), 2)
                saldo = round(random.uniform(0.0, limite * 0.6), 2)
                riesgo = random.choice(["A", "B", "C", "D"])
                estado = random.choice(["ACTIVO", "ACTIVO", "ACTIVO", "SUSPENDIDO"])
                financiero.append((id_cliente, limite, saldo, riesgo, estado))

            execute_values(
                cur,
                """
                INSERT INTO clientes_financiero
                    (id_cliente, limite_credito, saldo_pendiente,
                     calificacion_riesgo, estado_credito)
                VALUES %s
                ON CONFLICT (id_cliente) DO UPDATE SET
                    limite_credito      = EXCLUDED.limite_credito,
                    saldo_pendiente     = EXCLUDED.saldo_pendiente,
                    calificacion_riesgo = EXCLUDED.calificacion_riesgo,
                    estado_credito      = EXCLUDED.estado_credito;
                """,
                financiero,
            )
        conn.commit()
    finally:
        conn.close()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--reset",
        action="store_true",
        help="Borra los fragmentos locales y recarga desde cero.",
    )
    args = parser.parse_args()

    if not args.reset:
        for nodo in NODOS:
            conn = conectar(nodo)
            try:
                with conn.cursor() as cur:
                    cur.execute("SELECT count(*) FROM ventas;")
                    existentes = cur.fetchone()[0]
            finally:
                conn.close()
            if existentes > 0:
                raise SystemExit(
                    f"El Nodo {nodo['id']} ya tiene {existentes} ventas. "
                    "Usá --reset para recargar desde cero."
                )

    productos = generar_catalogo(100)
    mapa_precios = {p[0]: p[4] for p in productos}
    fecha_base = datetime(2026, 1, 1)

    todos_los_clientes = []
    total_ventas = 0
    for nodo in NODOS:
        print(
            f"--- Poblando Nodo {nodo['id']} ({nodo['nombre']}) "
            f"en puerto {nodo['puerto']} ---"
        )
        ids = cargar_nodo(nodo, productos, mapa_precios, fecha_base, args.reset)
        todos_los_clientes.extend(ids)
        total_ventas += nodo["ventas"]
        print(f"OK -> {nodo['ventas']} ventas insertadas.")

    cargar_financiero(todos_los_clientes)
    print(
        f"\nCarga completa: {total_ventas} ventas, "
        f"{len(todos_los_clientes)} clientes, "
        "financiero centralizado en el Nodo 1."
    )


if __name__ == "__main__":
    main()
