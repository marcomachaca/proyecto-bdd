# Guía 1 — Configuración desde cero (SO recién instalado)

Esta guía deja el proyecto **instalado y funcionando**. No asume herramientas previas.
La guía de pruebas (punto por punto de la consigna) está en [`guia-pruebas-consigna.md`](guia-pruebas-consigna.md).

> Tiempo estimado: 30–60 min la primera vez (depende de la descarga de Docker/imagenes).

## Qué vas a instalar

- **Git**: para clonar el repositorio.
- **Docker** (con Docker Compose v2): ejecuta los 6 nodos PostgreSQL.
- **Bash**: para ejecutar los scripts del proyecto (`.sh`).
- **Python 3.10+** (solo para cargar datos y correr `pytest`): se usa en la Guía 2.

## Antes de empezar

- Puertos **5441 a 5446** libres en tu máquina.
- Conexión a internet (para descargar imágenes y dependencias).
- Espacio en disco: ~3 GB libres.
- **Docker Compose v2.17 o superior** (los comandos usan `docker compose up --wait`).
  Verificalo con `docker compose version`.

---

## 1) Instalar herramientas según tu sistema operativo

Elegí **solo** la sección de tu sistema.

### Windows 10/11 (recomendado: WSL2 + Docker Desktop)

En Windows los scripts `.sh` se ejecutan dentro de **WSL2** (Linux dentro de Windows). No uses PowerShell/CMD para los scripts.

1. **Instalar WSL2 (Ubuntu)**
   - Abre PowerShell **como Administrador** y ejecuta:
     ```powershell
     wsl --install -d Ubuntu
     ```
   - Reinicia si lo pide. Al abrir “Ubuntu” por primera vez, crea tu usuario y contraseña de Linux.
   - A partir de aquí, todos los comandos de esta guía se escriben en la **terminal de Ubuntu (WSL)**.

2. **Instalar Docker Desktop**
   - Descarga e instala [Docker Desktop para Windows](https://www.docker.com/products/docker-desktop/).
   - Ábrelo y en **Settings > General** verifica que esté activo “Use the WSL 2 based engine”.
   - En **Settings > Resources > WSL Integration** activa la integración para **Ubuntu**.
   - Aplica y reinicia Docker Desktop si lo solicita.

3. **Instalar Git y Python dentro de Ubuntu (WSL)**
   ```bash
   sudo apt update
   sudo apt install -y git python3 python3-pip python3-venv
   ```

4. **Verificar instalación** (todos deben responder sin error)
   ```bash
   git --version
   docker --version
   docker compose version
   python3 --version
   ```
   > Si `docker` falla con “permission denied” o “cannot connect”, abre Docker Desktop y espera a que diga “Engine running”.

### macOS (Intel o Apple Silicon)

1. **Instalar Docker Desktop**
   - Descarga e instala [Docker Desktop para Mac](https://www.docker.com/products/docker-desktop/) (elige la versión para tu chip: Apple Silicon o Intel).
   - Abre Docker Desktop y espera a que el motor esté en ejecución.

2. **Instalar Git y Python**
   - Abre la app **Terminal** y ejecuta:
     ```bash
     xcode-select --install
     ```
     (instala Git y herramientas de línea de comandos; acepta el diálogo).
   - Verifica Python 3:
     ```bash
     python3 --version
     ```
     Si no está instalado, descarga el instalador desde [python.org](https://www.python.org/downloads/macos/) o instala con Homebrew (`brew install python`).

3. **Bash 4+ (necesario para `verificar_fragmentacion.sh`)**
   - macOS trae `bash` 3.2 por defecto y el script de verificación necesita `bash >= 4`.
   - Instala Homebrew (si no lo tienes) y luego bash:
     ```bash
     /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
     brew install bash
     ```
   - No hace falta cambiar tu shell; los scripts se ejecutan con `bash ...`.

4. **Verificar instalación**
   ```bash
   git --version
   docker --version
   docker compose version
   python3 --version
   bash --version
   ```

### Linux (Ubuntu / Debian)

1. **Instalar Git y Python**
   ```bash
   sudo apt update
   sudo apt install -y git python3 python3-pip python3-venv
   ```

2. **Instalar Docker Engine + Compose v2** (método oficial)
   ```bash
   sudo apt install -y ca-certificates curl
   sudo install -m 0755 -d /etc/apt/keyrings
   sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
   sudo chmod a+r /etc/apt/keyrings/docker.asc
   echo \
     "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \
     $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
     sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
   sudo apt update
   sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
   ```
   > En Debian cambia `ubuntu` por `debian` en la URL. Para otras distros ver la [doc oficial](https://docs.docker.com/engine/install/).

3. **Permitir usar Docker sin `sudo`** (recomendado)
   ```bash
   sudo usermod -aG docker $USER
   newgrp docker
   ```
   (o cierra sesión y vuelve a entrar).

4. **Verificar instalación**
   ```bash
   git --version
   docker --version
   docker compose version
   python3 --version
   ```

---

## 2) Obtener el proyecto

```bash
git clone https://github.com/marcomachaca/proyecto-bdd.git
cd proyecto-bdd
```

> Si ya lo tienes clonado, entra a la carpeta y actualiza: `git pull`.
>
> **Windows (WSL):** clona dentro del sistema de archivos de Linux (por ejemplo `~/proyecto-bdd`), no en `/mnt/c/...`, para evitar problemas de rendimiento y permisos con Docker.

## 3) Crear el archivo de credenciales (`.env`)

```bash
cp .env.example .env
```

Abre `.env` y cambia la contraseña (opcional pero recomendado):

```bash
# Linux / WSL / macOS
nano .env
```

Contenido esperado (ejemplo):
```env
PG_USER=postgres
PG_PASSWORD=clave_segura_2026
PG_DB=bdd_logistica
```

> **Importante:** `.env` NO se sube a Git (contiene contraseñas). Solo se versiona `.env.example`.
>
> **Elegí una contraseña simple:** solo letras, números y guiones bajos. El archivo
> se carga con `source .env`, así que un `$`, un backtick, un espacio o un `;`
> rompe su lectura. Además la contraseña se publica en los `USER MAPPING` del FDW.

## 4) Levantar los 6 nodos PostgreSQL

```bash
docker compose up -d --wait
docker compose ps
```

Resultado esperado: 6 contenedores (`nodo1_lapaz` … `nodo6_beni`) en estado **Up (healthy)**.

Si un contenedor no queda healthy:
```bash
docker compose logs nodo1   # cambia nodo1 por el que falle
```

## 5) Aplicar el esquema y la configuración distribuida (en orden)

Ejecuta estos comandos **uno por uno**, desde la raíz del proyecto (`proyecto-bdd/`):

```bash
bash scripts/aplicar_fragmentacion.sh
bash scripts/aplicar_replicacion_equipo3.sh
bash scripts/fdw_servidores.sh
bash scripts/fdw_importar.sh
bash scripts/crear_vista_nacional.sh
```

Qué hace cada uno:
- `aplicar_fragmentacion.sh`: crea el esquema base y las reglas de fragmento por nodo.
- `aplicar_replicacion_equipo3.sh`: deja `clientes_financiero` solo en Nodo 1 y configura la replicación lógica de `productos_catalogo`.
- `fdw_servidores.sh` / `fdw_importar.sh`: conecta los nodos entre sí (FDW).
- `crear_vista_nacional.sh`: crea la vista `ventas_nacionales` en Nodo 1.

> Todos son **idempotentes** (se pueden volver a ejecutar sin romper nada).

## 6) Cargar los datos de prueba (50.000 ventas)

Crea un entorno Python e instala dependencias:

**Linux / WSL / macOS:**
```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python scripts/datos/generar_datos.py
```

> Para salir del entorno virtual luego: `deactivate`. Para volver a usarlo: `source .venv/bin/activate`.

Si ya habías cargado datos y quieres recargar desde cero:
```bash
python scripts/datos/generar_datos.py --reset
```

`--reset` borra los fragmentos locales y **reinicia las secuencias**, así que los
ids vuelven a arrancar en el número de cada nodo (almacén 2 en Santa Cruz,
almacén 6 en Beni), igual que en una primera carga. Es el comando que devuelve el
entorno al estado que asumen las guías.

> **El entorno virtual es por terminal.** Cada vez que abras una terminal nueva,
> activalo antes de cualquier comando `python` o `pytest`:
> ```bash
> source .venv/bin/activate
> ```
> Lo reconocés porque el prompt empieza con `(.venv)`. Sin él aparece
> `ModuleNotFoundError: No module named 'psycopg2'`.

## 7) Verificar que todo funciona

```bash
bash scripts/test_conectividad.sh
bash scripts/verificar_fragmentacion.sh
bash scripts/verificar_valores_guia.sh
```

Resultado esperado:
- `test_conectividad.sh`: 30 líneas `OK` y `Conexiones fallidas: 0`.
- `verificar_fragmentacion.sh`: `RESULTADO: OK (0 aviso(s))`.
- `verificar_valores_guia.sh`: `RESULTADO: OK` — confirma que los conteos, el
  catálogo y los ids de almacén son los que citan las guías.

> **Variables de entorno para comandos manuales.** Los scripts `.sh` cargan
> `.env` por su cuenta, pero tus comandos escritos a mano **no**. Antes de
> cualquier `psql` manual, cargá las variables una vez por terminal:
> ```bash
> set -a; source .env; set +a
> ```

Prueba rápida de FDW y datos:
```bash
docker compose exec -T nodo1 psql -U "$PG_USER" -d "$PG_DB" -c "SELECT count(*) FROM remoto_n2.ventas;"
```
Debe devolver `14000`. Si en cambio aparece `FATAL: role "root" does not exist`,
faltó el `set -a; source .env; set +a` anterior.

## 8) (Opcional) Ejecutar tests automatizados

Con el entorno virtual activo:
```bash
pytest tests/
```
Resultado esperado: `9 passed`.

---

## Problemas comunes

| Síntoma | Causa / solución |
| :--- | :--- |
| `docker: command not found` (Windows) | Abre Docker Desktop y usa la terminal **Ubuntu (WSL)**, no PowerShell. |
| `permission denied` al hablar con Docker (Linux) | Ejecuta `sudo usermod -aG docker $USER` y luego `newgrp docker` (o reinicia sesión). |
| `port is already allocated` | Otro proceso usa 5441–5446. Ciérralo o cambia el puerto en `docker-compose.yml`. |
| `unknown flag: --wait` | Compose es anterior a v2.17. Actualizá Docker Compose (`docker compose version`). |
| Un contenedor no queda `healthy` | `docker compose logs nodoX` para ver el error. |
| `bash: scripts/...: Permission denied` | Ejecuta con `bash scripts/nombre.sh` (no hace falta `chmod`). |
| `FALLO restricciones de fragmento` | Ejecuta `bash scripts/aplicar_fragmentacion.sh`. |
| `relation "remoto_nX.ventas" does not exist` | Ejecuta `bash scripts/fdw_servidores.sh` y luego `bash scripts/fdw_importar.sh`. |
| `ventas_nacionales` desapareció tras re-ejecutar `fdw_servidores.sh` | Ese script recrea los servidores con `DROP ... CASCADE`, que arrastra la vista. Volvé a correr `bash scripts/fdw_importar.sh` y `bash scripts/crear_vista_nacional.sh`. |
| `python: command not found` | Usa `python3` (Linux/macOS/WSL). |
| `psql: FATAL: role "root" does not exist` | No cargaste `.env` en la terminal. Ejecutá `set -a; source .env; set +a` y repetí el comando. |
| `ModuleNotFoundError: No module named 'psycopg2'` | El entorno virtual no está activo. Ejecutá `source .venv/bin/activate`. |
| Error de autenticación tras cambiar `.env` | La contraseña se fijó al crear el volumen. Recrea: `docker compose down -v` y repite desde el paso 4. |
| Los scripts de verificación fallan en macOS con error de `declare -A` | Tienes bash 3.2. Instala bash con `brew install bash` y ejecutalos con ese bash (`bash scripts/verificar_fragmentacion.sh`, `bash scripts/verificar_valores_guia.sh`). |

## Reinicio total (borra los datos)

```bash
docker compose down -v
docker compose up -d --wait
bash scripts/aplicar_fragmentacion.sh
bash scripts/aplicar_replicacion_equipo3.sh
bash scripts/fdw_servidores.sh
bash scripts/fdw_importar.sh
bash scripts/crear_vista_nacional.sh
# volver a cargar datos (paso 6)
bash scripts/verificar_valores_guia.sh
```

> Para volver al estado documentado **sin** borrar los volúmenes alcanza con
> `python scripts/datos/generar_datos.py --reset`: reinicia las secuencias y
> deja los ids otra vez en su lugar.

## Siguiente paso

Cuando todo lo anterior esté en verde, sigue con [`guia-pruebas-consigna.md`](guia-pruebas-consigna.md) para demostrar cada punto de la consigna.
