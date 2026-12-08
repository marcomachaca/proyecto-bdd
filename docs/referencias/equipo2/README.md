# Equipo 2 — Infraestructura y fragmentación horizontal

- **Origen:** equipo interno del proyecto (autor de la línea base canónica)
- **Fecha de recepción:** no aplica — no hay entrega externa
- **Archivos:** `original/` queda vacío a propósito (ver abajo)
- **Estado:** ADAPTADO (es la línea base canónica)
- **Naturaleza:** a diferencia del resto de los equipos, este aporte **no es material
  externo**: es el código que se ejecuta y se valida.
- **Análisis detallado:** no aplica `ANALISIS.md`.

## Por qué `original/` está vacío

Los directorios `equipoN/original/` existen para conservar insumos externos sin
editarlos. El Equipo 2 no recibe material de terceros: su entrega **es** la
estructura canónica del repositorio.

| Tarea asignada (`docs/distribucion-trabajo-equipos.txt`) | Dónde está |
| :--- | :--- |
| Docker Desktop: levantar seis contenedores | `docker-compose.yml` (6 servicios, healthchecks, puertos 5441–5446) |
| Docker Compose: configurar servidores y redes | `docker-compose.yml` (red `red_bdd`, volúmenes por nodo, `wal_level=logical`, `max_prepared_transactions=20`) |
| PostgreSQL: implementar fragmentos de ventas | `fragmentacion/nodo1..6.sql` + `init/02_tablas_base.sql` |
| postgres_fdw: conectar nodos PostgreSQL | `scripts/fdw_servidores.sh`, `scripts/fdw_importar.sh`, `scripts/test_conectividad.sh` |
| DataGrip: verificar la distribución de registros | `scripts/verificar_fragmentacion.sh` (automatizado) + conexiones DataGrip por integrante (ver `README.md`) |

## Decisiones de diseño que conviene documentar en el informe

- `DETALLE_VENTA` no tiene `departamento_id`: se fragmenta por **colocación**, acotada
  por la FK a `ventas` locales. El enunciado la nombra dentro de la fragmentación
  horizontal de VENTAS, pero no le da columna de partición.
- `INVENTARIO` queda acotada por la FK a `almacenes` locales.
- Los ids son únicos a nivel nacional con secuencias `INCREMENT 6` y arranque por nodo,
  nunca `IDENTITY` local.
- No hay FKs entre tablas de nodos distintos.

## Estado y notas

- Infraestructura/fragmentación/FDW implementados y verificados en entorno (`test_conectividad` 0 fallos, `verificar_fragmentacion.sh` OK).
- Requiere `.env` local (`cp .env.example .env`); `.env` no se versiona.
- Las conexiones de DataGrip son tarea por integrante (ver tabla en `README.md`).
- `scripts/verificar_fragmentacion.sh` usa `declare -A` (bash ≥ 4): en macOS con el
  bash 3.2 de fábrica falla. Requiere bash de Homebrew o reescribir los mapas.
