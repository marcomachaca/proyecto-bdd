# Material de referencia de los equipos

Esta carpeta contiene los archivos originales entregados por los equipos del
proyecto. Son **insumos de análisis**, no la fuente canónica del sistema.

El proyecto actual (`init/`, `fragmentacion/`, `scripts/` y `tests/`) sigue siendo
la referencia que se ejecuta y se valida. Los archivos de los equipos sirven para
extraer ideas, comparar modelos y adaptar lo que sea correcto.

## Reglas

1. Los archivos de `equipoN/original/` no se editan: se conservan tal como se
   recibieron.
2. **No copiar archivos crudos a `init/`**. Esa carpeta se ejecuta
   automáticamente al crear un volumen nuevo de Docker.
3. La fuente canónica sigue siendo `init/`, `fragmentacion/`, `scripts/` y
   `tests/`.
4. Cada adaptación se anota en `MATRIZ-INTEGRACION.md` y en el `README.md` del
   equipo correspondiente.
5. Antes de versionar, quitar credenciales, contraseñas o datos sensibles.
6. Si un archivo no está claro, dejarlo en estado `SIN REVISAR`; no integrarlo
   por suposición.

## Estructura

```text
docs/referencias/
├── README.md
├── MATRIZ-INTEGRACION.md
├── equipo1/
│   ├── README.md
│   ├── ANALISIS.md        (cuando exista)
│   └── original/
├── equipo2/
│   ├── README.md
│   ├── ANALISIS.md        (cuando exista)
│   └── original/
├── equipo3/
├── equipo4/
└── equipo5/
```

## Estados

| Estado | Significado |
| :--- | :--- |
| `SIN REVISAR` | Archivo recibido, todavía no analizado. |
| `EN ANÁLISIS` | Se está comparando con el proyecto actual. |
| `APROBADO PARA ADAPTAR` | Se decidió qué partes sirven. |
| `ADAPTADO` | La versión adaptada ya está en un directorio canónico. |
| `DESCARTADO` | No se usará, con el motivo registrado. |
