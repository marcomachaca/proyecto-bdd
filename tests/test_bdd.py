import psycopg2
import pytest

PUERTOS = [5441, 5442, 5443, 5444, 5445, 5446]


def test_total_50000_ventas(conectar):
    """La suma nacional de ventas en los 6 nodos es exactamente 50.000."""
    total = 0
    for puerto in PUERTOS:
        conn = conectar(puerto)
        with conn.cursor() as cur:
            cur.execute("SELECT count(*) FROM ventas;")
            total += cur.fetchone()[0]
    assert total == 50000, f"Se esperaban 50000 ventas, pero hay {total}"


def test_detalle_venta_consistente(conectar):
    """Cada venta tiene al menos un detalle asociado."""
    for puerto in PUERTOS:
        conn = conectar(puerto)
        with conn.cursor() as cur:
            cur.execute("SELECT count(*) FROM ventas;")
            ventas = cur.fetchone()[0]
            cur.execute("SELECT count(*) FROM detalle_venta;")
            detalles = cur.fetchone()[0]
        assert detalles >= ventas, (
            f"Nodo puerto {puerto} tiene menos detalles ({detalles}) "
            f"que ventas ({ventas})"
        )


def test_fragmentacion_horizontal_rechaza_depto_ajeno(conectar):
    """El Nodo 2 (Santa Cruz) rechaza una venta de La Paz ('LP')."""
    conn = conectar(5442)
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT id_cliente FROM clientes_datos_generales LIMIT 1;")
            id_cliente = cur.fetchone()[0]
            with pytest.raises(psycopg2.errors.CheckViolation):
                cur.execute(
                    "INSERT INTO ventas "
                    "(departamento_id, id_cliente, id_empleado, total_bs) "
                    "VALUES ('LP', %s, 1, 250.00);",
                    (id_cliente,),
                )
    finally:
        conn.rollback()


def test_fragmentacion_vertical_clientes_financiero(conectar):
    """El fragmento financiero vive solo en el Nodo 1 (La Paz)."""
    conn_lp = conectar(5441)
    with conn_lp.cursor() as cur:
        cur.execute("SELECT count(*) FROM clientes_financiero;")
        count_lp = cur.fetchone()[0]
    assert count_lp > 0, "Nodo 1 (La Paz) debe tener datos financieros"

    for puerto in [5442, 5443, 5444, 5445, 5446]:
        conn = conectar(puerto)
        with conn.cursor() as cur:
            cur.execute(
                "SELECT to_regclass('public.clientes_financiero') IS NOT NULL;"
            )
            existe = cur.fetchone()[0]
        assert not existe, (
            f"Nodo puerto {puerto} no debe tener la tabla clientes_financiero"
        )


def test_clientes_financiero_cubre_todos_los_clientes(conectar):
    """El Nodo 1 tiene un registro financiero por cada cliente del país."""
    total_clientes = 0
    for puerto in PUERTOS:
        conn = conectar(puerto)
        with conn.cursor() as cur:
            cur.execute("SELECT count(*) FROM clientes_datos_generales;")
            total_clientes += cur.fetchone()[0]

    conn = conectar(5441)
    with conn.cursor() as cur:
        cur.execute("SELECT count(*) FROM clientes_financiero;")
        total_financiero = cur.fetchone()[0]

    assert total_financiero == total_clientes, (
        f"Hay {total_clientes} clientes y {total_financiero} "
        "registros financieros"
    )


def test_ids_nacionales_arrancan_en_el_numero_del_nodo(conectar):
    """Cada nodo arranca sus ids en su número y avanza de 6 en 6.

    Es el contrato de ``fragmentacion/nodoX.sql`` y el que asumen las guías:
    almacén 2 en Santa Cruz, almacén 6 en Beni, y ningún id repetido entre
    nodos. Si falla, recargar con: python scripts/datos/generar_datos.py --reset
    """
    tablas = {
        "almacenes": "id_almacen",
        "ventas": "id_venta",
        "clientes_datos_generales": "id_cliente",
    }
    for indice, puerto in enumerate(PUERTOS, start=1):
        conn = conectar(puerto)
        with conn.cursor() as cur:
            for tabla, columna in tablas.items():
                cur.execute(
                    f"SELECT min({columna}), bool_and({columna} %% 6 = %s) "
                    f"FROM {tabla};",
                    (indice % 6,),
                )
                minimo, congruente = cur.fetchone()
                assert minimo == indice, (
                    f"Nodo {indice}: min({columna}) de {tabla} es {minimo}, "
                    f"se esperaba {indice}"
                )
                assert congruente, (
                    f"Nodo {indice}: {tabla} tiene {columna} fuera de la "
                    f"congruencia mod 6 = {indice % 6} (colisión nacional)"
                )


def test_consulta_remota_fdw_desde_lapaz(conectar):
    """La Paz puede leer las 14.000 ventas de Santa Cruz vía FDW."""
    conn = conectar(5441)
    with conn.cursor() as cur:
        cur.execute("SELECT to_regclass('remoto_n2.ventas');")
        if cur.fetchone()[0] is None:
            pytest.skip(
                "FDW no configurado: ejecutar scripts/fdw_servidores.sh "
                "y scripts/fdw_importar.sh"
            )
        cur.execute("SELECT count(*) FROM remoto_n2.ventas;")
        ventas_sc = cur.fetchone()[0]
    assert ventas_sc == 14000
