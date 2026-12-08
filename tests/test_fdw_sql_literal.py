import re
import subprocess
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
FDW_SCRIPT = RAIZ / "scripts" / "fdw_servidores.sh"


def _sql_literal(valor):
    """Ejecuta la función sql_literal real de scripts/fdw_servidores.sh."""
    fuente = FDW_SCRIPT.read_text(encoding="utf-8")
    definicion = re.search(r"^sql_literal\(\) \{.*?^\}", fuente, re.M | re.S)
    assert definicion, "no se encontró sql_literal() en scripts/fdw_servidores.sh"
    codigo = definicion.group(0) + '\nprintf "%s" "$(sql_literal "$1")"\n'
    return subprocess.run(
        ["bash", "-c", codigo, "_", valor],
        capture_output=True,
        text=True,
        check=True,
        cwd=RAIZ,
    ).stdout


def test_sql_literal_duplica_comillas_simples():
    """Una comilla simple se escapa duplicándola (forma segura en SQL)."""
    assert _sql_literal("cl'ave c\\rara") == "'cl''ave c\\rara'"


def test_sql_literal_no_permite_inyeccion(conectar):
    """Un valor hostil queda como un único literal, sin ejecutar SQL extra."""
    payload = "x'; DROP TABLE ventas; --"
    literal = _sql_literal(payload)
    assert literal == "'x''; DROP TABLE ventas; --'"

    conn = conectar(5441)
    with conn.cursor() as cur:
        cur.execute(f"SELECT {literal};")
        assert cur.fetchone()[0] == payload
