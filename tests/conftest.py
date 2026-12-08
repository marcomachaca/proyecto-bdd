import os

import psycopg2
import pytest
from dotenv import load_dotenv

load_dotenv()

DB_CFG = dict(
    host="localhost",
    dbname=os.getenv("PG_DB"),
    user=os.getenv("PG_USER", "postgres"),
    password=os.getenv("PG_PASSWORD"),
)


@pytest.fixture
def conectar():
    """Devuelve una función conectar(puerto) y cierra todas las conexiones."""
    abiertas = []

    def _conectar(puerto):
        conn = psycopg2.connect(port=puerto, **DB_CFG)
        abiertas.append(conn)
        return conn

    yield _conectar

    for conn in abiertas:
        conn.rollback()
        conn.close()
