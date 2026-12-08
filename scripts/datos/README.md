# Generación y carga de datos

- **Dueño:** Equipo 5.
- **Script:** `generar_datos.py` (Faker + psycopg2).
- **Qué carga:** 100 productos replicados, 250 clientes y almacenes por nodo,
  inventario local y 50.000 ventas distribuidas por departamento. El fragmento
  financiero se centraliza en el Nodo 1.

## Uso

```bash
pip install -r requirements.txt
python scripts/datos/generar_datos.py           # carga inicial
python scripts/datos/generar_datos.py --reset   # borra y recarga
```

Requiere el entorno Docker levantado y el esquema aplicado
(`bash scripts/aplicar_fragmentacion.sh`). No se versionan dumps de datos
(ver `.gitignore`).
