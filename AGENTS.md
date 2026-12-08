# AGENTS.md — Guía para agentes de IA

Proyecto académico de **Bases de Datos Distribuidas**: prototipo de SGBDD
"BoliviaDistribución" con 6 nodos PostgreSQL (Docker), fragmentación horizontal,
replicación de catálogo y coordinación 2PC.

## Fuentes de verdad (en orden)

1. `docs/instrucciones-proyecto.md` — requisitos oficiales. Manda sobre todo.
2. `init/`, `fragmentacion/`, `scripts/`, `tests/` — implementación canónica ejecutable.
3. `docs/referencias/` — insumos de los equipos. **No canónicos**, no se editan en `original/`.
4. `docs/bases_de_datos_distribuidas.md` — material de estudio, no es requisito.

Si hay conflicto, gana el nivel superior.

## Reglas duras

- No editar nada bajo `docs/referencias/**/original/`.
- No copiar archivos crudos de referencia a `init/` (se ejecuta automático al crear un volumen).
- No versionar `.env`; usar `.env.example`.
- Cambios de esquema: actualizar juntos `init/02_tablas_base.sql` y `fragmentacion/nodoX.sql`.
- Mantener IDs únicos a nivel nacional: secuencias con `INCREMENT 6`; nunca `IDENTITY` por nodo.
- No relajar los `CHECK` de fragmento ni las reglas de unicidad/distribución.
- No crear claves foráneas entre tablas que viven en nodos distintos.
- Commits convencionales (`feat:`, `fix:`, `docs:`, `chore:`), sin atribución de IA.
- Documentación y textos del proyecto en español; identificadores, código y commits en inglés.

## Comandos

```bash
cp .env.example .env          # ajustar credenciales
docker compose up -d --wait
bash scripts/aplicar_fragmentacion.sh
bash scripts/aplicar_replicacion_equipo3.sh   # fragmentación vertical + replicación lógica
bash scripts/fdw_servidores.sh
bash scripts/fdw_importar.sh
bash scripts/crear_vista_nacional.sh           # vista ventas_nacionales (Nodo 1)
bash scripts/test_conectividad.sh
bash scripts/verificar_fragmentacion.sh
```

## Estructura y dueños

| Ruta | Contenido | Dueño |
| :--- | :--- | :--- |
| `init/` | Extensiones y esquema base común | Equipo 2 |
| `fragmentacion/` | Fragmento horizontal por nodo | Equipo 2 |
| `scripts/` | Operaciones del entorno (FDW, verificación) | Equipo 2 |
| `scripts/2pc/` | Coordinador 2PC | Equipo 4 |
| `scripts/datos/` | Generación y carga de datos | Equipo 5 |
| `tests/` | Pruebas automatizadas (pytest) | Equipo 5 |
| `docs/referencias/` | Entregas originales y su análisis | Todos |

## Flujo de material de referencia

1. El equipo entrega → `docs/referencias/equipoN/original/` (intocable).
2. Analizar → `docs/referencias/equipoN/ANALISIS.md`.
3. Registrar la decisión en `docs/referencias/MATRIZ-INTEGRACION.md`.
4. Adaptar solo lo aprobado a `init/`, `fragmentacion/`, `scripts/` o `tests/`.
5. Actualizar el `README.md` del equipo y la tabla de estado del `README.md` raíz.

## Antes de cerrar un cambio

- Ejecutar `bash scripts/test_conectividad.sh` y `bash scripts/verificar_fragmentacion.sh`.
- Si cambian puertos, scripts o pasos de despliegue, actualizar el `README.md`.
- Si cambia el estado del proyecto, actualizar la tabla "Estado del proyecto".
