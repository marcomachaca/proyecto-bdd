# Pruebas automatizadas

- **Dueño:** Equipo 5.
- **Herramienta:** pytest (`tests/test_bdd.py`, fixture en `tests/conftest.py`).
- **Estado:** implementado y verificado (6 tests).

## Cobertura actual

- Total nacional de 50.000 ventas distribuidas.
- Consistencia `detalle_venta` vs `ventas`.
- Rechazo de inserción fuera de fragmento (CHECK por departamento).
- Fragmentación vertical: `clientes_financiero` existe solo en Nodo 1.
- Integridad financiera: un registro financiero por cada cliente.
- Consulta remota FDW desde La Paz hacia Santa Cruz (se omite si FDW no está configurado).

## Ejecución

```bash
pip install -r requirements.txt
pytest tests/
```

Requieren el entorno Docker levantado, esquema/FDW aplicados y datos cargados.
Los tests no modifican datos (la prueba de CHECK hace rollback).
