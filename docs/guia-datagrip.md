# Guía — Consultar los nodos PostgreSQL con DataGrip

Esta guía explica cómo conectar DataGrip a los seis nodos PostgreSQL del proyecto y ejecutar consultas SQL desde su interfaz. Sirve para inspeccionar y probar consultas manualmente; Docker, los scripts `.sh` y las pruebas Python se siguen ejecutando desde una terminal.

## Ruta rápida

1. Iniciá los contenedores desde la raíz del proyecto: `docker compose up -d --wait`.
2. En DataGrip, creá una fuente de datos PostgreSQL por cada nodo con los datos de conexión de abajo.
3. Abrí la consola de consultas de un nodo, pegá una consulta SQL y ejecutala con `Ctrl+Enter`.

## Datos de conexión

El `docker-compose.yml` publica cada contenedor en un puerto distinto de tu máquina. Creá seis fuentes de datos y usá estos valores:

| Nombre sugerido | Host | Puerto | Base de datos | Usuario y contraseña |
|---|---|---:|---|---|
| BoliviaDistribución — nodo1 (LP) | `localhost` | `5441` | valor de `PG_DB` en `.env` | valores de `PG_USER` y `PG_PASSWORD` en `.env` |
| BoliviaDistribución — nodo2 (SC) | `localhost` | `5442` | valor de `PG_DB` en `.env` | valores de `PG_USER` y `PG_PASSWORD` en `.env` |
| BoliviaDistribución — nodo3 (CB) | `localhost` | `5443` | valor de `PG_DB` en `.env` | valores de `PG_USER` y `PG_PASSWORD` en `.env` |
| BoliviaDistribución — nodo4 (TJ/CH) | `localhost` | `5444` | valor de `PG_DB` en `.env` | valores de `PG_USER` y `PG_PASSWORD` en `.env` |
| BoliviaDistribución — nodo5 (OR/PO) | `localhost` | `5445` | valor de `PG_DB` en `.env` | valores de `PG_USER` y `PG_PASSWORD` en `.env` |
| BoliviaDistribución — nodo6 (BE/PA) | `localhost` | `5446` | valor de `PG_DB` en `.env` | valores de `PG_USER` y `PG_PASSWORD` en `.env` |

No copies ni compartas la contraseña en esta guía: consultá tu archivo local `.env`, que no se versiona. En la configuración de cada fuente de datos, elegí PostgreSQL y dejá el resto de opciones con sus valores predeterminados, salvo que el entorno indique otra cosa.

## Crear las seis conexiones

Repetí estos pasos para cada fila de la tabla:

1. En DataGrip, abrí **File → New → Data Source → PostgreSQL**.
2. En la pestaña **General**, completá el host, puerto, base de datos y credenciales de esa fila.
3. Si DataGrip ofrece descargar el controlador de PostgreSQL, aceptá la descarga.
4. Hacé clic en **Test Connection**. Si la prueba resulta exitosa, hacé clic en **Apply** y **OK**.
5. Repetí el proceso con el puerto siguiente y asignale el nombre sugerido al nodo.

La [documentación de DataGrip para PostgreSQL](https://www.jetbrains.com/help/datagrip/postgresql.html) describe la creación de la fuente de datos y sus campos de conexión.

## Ejecutar consultas

1. En **Database Explorer**, seleccioná la conexión del nodo que querés consultar.
2. Abrí su consola de consultas con `F4`.
3. Escribí o pegá SQL y ejecutá la sentencia actual con `Ctrl+Enter`.
4. Revisá el resultado en la cuadrícula que aparece en DataGrip.

Por ejemplo, en la consola de **nodo1**, ejecutá:

```sql
SELECT 'nodo1_LP' AS nodo, count(*) AS ventas FROM ventas;
```

En la consola de **nodo2**, ejecutá la misma consulta cambiando la etiqueta:

```sql
SELECT 'nodo2_SC' AS nodo, count(*) AS ventas FROM ventas;
```

Repetí en las otras conexiones, cambiando la etiqueta a `nodo3_CB`, `nodo4_TJ_CH`, `nodo5_OR_PO` y `nodo6_BE_PA`. Con los datos de prueba de la guía, los conteos esperados son:

| Nodo | Ventas esperadas |
|---|---:|
| nodo1 (LP) | 12000 |
| nodo2 (SC) | 14000 |
| nodo3 (CB) | 10000 |
| nodo4 (TJ/CH) | 6000 |
| nodo5 (OR/PO) | 4000 |
| nodo6 (BE/PA) | 4000 |
| **Total** | **50000** |

Estos valores corresponden a la carga de datos documentada; pueden variar si usaste otro conjunto de datos o hiciste cambios.

## Qué se puede probar desde DataGrip

- Consultar tablas, vistas y conteos en cada nodo.
- Ejecutar manualmente las sentencias SQL de la [guía de pruebas](guia-pruebas-consigna.md), eligiendo la conexión del nodo correspondiente.
- Verificar resultados de replicación consultando la tabla replicada en sus nodos origen y destino.
- Probar restricciones con `INSERT`, `UPDATE` o `DELETE` únicamente si la prueba lo requiere; revisá cuidadosamente el nodo y los valores antes de ejecutar cambios.

DataGrip ejecuta cada consulta en la conexión seleccionada. Para consultar los seis nodos, corré la sentencia en cada conexión por separado; no es una consulta distribuida automática.

## Qué sigue en la terminal

DataGrip ejecuta SQL, pero no reemplaza los pasos operativos del proyecto. Usá una terminal para iniciar o detener Docker y para ejecutar scripts como:

```bash
bash scripts/test_conectividad.sh
bash scripts/verificar_fragmentacion.sh
```

También ejecutá desde la terminal la preparación de esquema, fragmentación, FDW, generación de datos, coordinador 2PC y `pytest` cuando corresponda. La [guía de pruebas](guia-pruebas-consigna.md) indica cuáles son comandos de terminal y cuáles son consultas SQL.

## Solución de problemas

| Síntoma | Qué revisar |
|---|---|
| `Connection refused` o no se puede conectar | Que Docker esté en ejecución, los contenedores estén levantados y el puerto configurado corresponda al nodo. |
| Error de autenticación | Que el usuario y la contraseña coincidan con `PG_USER` y `PG_PASSWORD` de `.env`. |
| No existe la base de datos | Que el nombre configurado coincida con `PG_DB` de `.env` y que la inicialización del proyecto haya terminado. |
| No aparece una tabla esperada | Que estés en la conexión del nodo correcto y que se hayan ejecutado los pasos de inicialización y carga de datos. |

En Windows, DataGrip puede correr en Windows mientras Docker publica los puertos localmente. Los scripts `.sh` de este repositorio se ejecutan en Ubuntu/WSL, como indica la [guía de configuración](guia-setup.md).

## Referencias

- [DataGrip: conexión a PostgreSQL](https://www.jetbrains.com/help/datagrip/postgresql.html)
- [DataGrip: ejecutar consultas](https://www.jetbrains.com/help/datagrip/run-a-query.html)
- [Guía de pruebas del proyecto](guia-pruebas-consigna.md)
- [Guía de configuración del proyecto](guia-setup.md)
