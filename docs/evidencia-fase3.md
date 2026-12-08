# Evidencia Fase 3 (ejecución local)

Fecha: 2026-12-08. Entorno Docker levantado, esquema/FDW/replicación aplicados y datos cargados.

## 1) Consistencia de replicación de catálogo (Nodo 1 -> Nodo 2)

Prueba: insertar un producto temporal en `nodo1` y verificar que aparece en `nodo2`; luego eliminarlo en `nodo1` y verificar que desaparece en `nodo2`.

Resultado observado:
- `productos_catalogo` antes: nodo1=100, nodo2=100.
- INSERT en nodo1 (`id_producto=999901`): nodo2 lo vio en el intento 1 (`tmp=1`).
- DELETE en nodo1: nodo2 lo vio eliminado en el intento 1 (`tmp tras delete=0`).
- `productos_catalogo` después: nodo1=100, nodo2=100.

Conclusión: la replicación lógica (`pub_productos` / suscripciones) propagó alta y baja desde La Paz.

## 2) Caída de nodo y autonomía local

Prueba: detener `nodo6` y consultar desde `nodo1`.

Resultado observado:
- `docker compose stop nodo6`: nodo6 detenido.
- Consulta local en nodo1 (`ventas` LP): `12000` (OK, autonomía local).
- Consulta remota FDW desde nodo1 a nodo2 (`remoto_n2.ventas`): `14000` (OK, otros nodos siguen operativos).
- Consulta remota FDW desde nodo1 a nodo6 (`remoto_n6.ventas`): **falló** (error de conexión a `srv_nodo6` / resolución de host), `rc=1` (esperado con el nodo caído).

Recuperación:
- `docker compose start nodo6`: nodo6 iniciado y listo.
- Consulta remota FDW desde nodo1 a nodo6 tras recuperación: `4000` (OK).

Conclusión: la caída de Beni no impide operar/consultar localmente ni consultar otros nodos; al recuperar, el acceso remoto vuelve.

## 3) Verificaciones automatizadas (mismo día)

- `bash scripts/test_conectividad.sh` -> 30/30 OK, `Conexiones fallidas: 0`.
- `bash scripts/verificar_fragmentacion.sh` -> `RESULTADO: OK (0 aviso(s))`.
- `bash scripts/verificar_valores_guia.sh` -> `RESULTADO: OK`.
- `pytest tests/` -> `9 passed`.
