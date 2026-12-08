# Documentación del proyecto

Mapa de la documentación: qué manda, qué es insumo y dónde va cada cosa.

## Fuentes de verdad (en orden)

| Nivel | Documento / ruta | Rol |
| :--- | :--- | :--- |
| 1 | [`instrucciones-proyecto.md`](instrucciones-proyecto.md) | Requisitos oficiales. Manda sobre todo. |
| 2 | `../init/`, `../fragmentacion/`, `../scripts/`, `../tests/` | Implementación canónica ejecutable. |
| 3 | [`referencias/`](referencias/README.md) | Insumos de los equipos. No canónicos. |
| 4 | [`bases_de_datos_distribuidas.md`](bases_de_datos_distribuidas.md) | Material de estudio. |

## Documentos

| Documento | Contenido |
| :--- | :--- |
| `guia-setup.md` | **Guía 1:** instalación desde cero (Windows/macOS/Linux) hasta dejar todo funcionando. |
| `guia-pruebas-consigna.md` | **Guía 2:** pruebas punto por punto para demostrar la consigna. |
| `matriz-crud-por-nodo.md` | Matriz de distribución CRUD por nodo (Fase 1). |
| `evidencia-fase3.md` | Evidencia ejecutada de caída/recuperación y replicación. |
| `instrucciones-proyecto.md` | Enunciado, topología, fragmentación, réplica, 2PC y rúbrica. |
| `distribucion-trabajo-equipos.txt` | Herramientas y responsabilidades por equipo. |
| `bases_de_datos_distribuidas.md` | Síntesis de la presentación de la materia. |
| `referencias/` | Entregas originales de los equipos y su análisis. |
| `diagramas/` | Diagramas ER globales y esquemas fragmentados (Equipo 1, pendiente de entrega). |

## Dónde va cada cosa

- Requisitos nuevos o correcciones del docente → `instrucciones-proyecto.md`.
- Material que entrega un equipo → `referencias/equipoN/original/` (sin editar).
- Análisis de ese material → `referencias/equipoN/ANALISIS.md`.
- Decisión de integración → `referencias/MATRIZ-INTEGRACION.md`.
- Matriz CRUD por nodo (Fase 1) → `matriz-crud-por-nodo.md`.
- Código que se ejecuta → `../init/`, `../fragmentacion/`, `../scripts/`, `../tests/`.

## Estado de documentación (resumen)

- E1: descartado como reemplazo (análisis registrado); DDL canónico = Equipo 2.
- E2: infraestructura/fragmentación/FDW integrados y verificados.
- E3: fragmentación vertical + replicación lógica integradas y verificadas.
- E4: vista nacional, consulta distribuida y 2PC integrados y verificados.
- E5: carga 50.000 ventas y `pytest` integrados/verificados.
- Pendiente externo: entregable de diagramas (Equipo 1) y capturas DataGrip/informe.

## Reglas

- No editar `referencias/**/original/`.
- No copiar archivos crudos a `../init/`.
- Mantener actualizado `referencias/MATRIZ-INTEGRACION.md`.
