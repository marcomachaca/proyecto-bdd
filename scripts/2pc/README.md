# Coordinador 2PC

- **Dueño:** Equipo 4.
- **Script:** `coordinador_2pc.py` (Python + psycopg2).
- **Qué hace:** transfiere stock entre dos almacenes (posiblemente en nodos
  distintos) usando 2PC: `PREPARE TRANSACTION` en ambos nodos y
  `COMMIT PREPARED` solo si los dos prepararon; ante fallo ejecuta
  `ROLLBACK PREPARED` de las transacciones preparadas.

## Uso

```bash
pip install -r requirements.txt
python scripts/2pc/coordinador_2pc.py \
  --origen 2 --destino 6 \
  --almacen-origen 2 --almacen-destino 6 \
  --producto 1 --cantidad 10
```

Requisitos: entorno Docker levantado, esquema/FDW aplicados y
`max_prepared_transactions` habilitado (ya configurado en `docker-compose.yml`).
