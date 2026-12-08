# Generación y carga de datos

- **Dueño:** Equipo 5.
- **Script:** `generar_datos.py` (Faker + psycopg2).
- **Qué carga:** 100 productos de catálogo (publicados desde Nodo 1; con la
  replicación lógica del Equipo 3 se insertan en Nodo 1 y se replican a 2–6),
  250 clientes por nodo, almacenes e inventario locales y 50.000 ventas
  distribuidas por departamento. El fragmento financiero de clientes se
  centraliza en el Nodo 1.

## Uso

```bash
pip install -r requirements.txt
python scripts/datos/generar_datos.py           # carga inicial
python scripts/datos/generar_datos.py --reset   # borra y recarga
```

Requiere el entorno Docker levantado y el esquema aplicado
(`bash scripts/aplicar_fragmentacion.sh`). Para el modelo canónico completo
(fragmentación vertical + replicación de catálogo) ejecutar antes
`bash scripts/aplicar_replicacion_equipo3.sh`. No se versionan dumps de datos
(ver `.gitignore`).
