# Índice de evidencias para la sustentación

Este índice ordena **toda** la evidencia del examen final según la rúbrica y
sirve de portada única para subir el mismo contenido a **Google Drive** y a la
**plataforma educativa**. El repositorio GitHub es la fuente de verdad del
código; Drive/plataforma reciben los artefactos listos para el docente
(PDF, APK y capturas).

- Repositorio: https://github.com/sonedxe/brain-tumor-classification
- Rama/versión: `main`, release **1.1.0** (tag `v1.1.0`)
- Enlaces Drive/plataforma: completar en la tabla §3 **antes** de la sustentación
  y verificar que abren sin pedir permiso.

## 1. Evidencia por criterio de la rúbrica

| Criterio | Qué exige el docente | Evidencia | Ubicación en el repo |
| --- | --- | --- | --- |
| 1. Sustentación del proyecto móvil, utilidad práctica y viabilidad comercial (8) | Problema real, mercado objetivo, propuesta de valor, viabilidad, beneficios y retorno | Evaluación honesta: simulador educativo/investigación hoy; clínico no viable sin validación ni DIGEMID; ROI no estimable sin inventar cifras (explicado) | `docs/viabilidad-comercial.md` |
| 1 | Solución ejecutada y demostrable | APK 1.1.0 + guion de demo 5–7 min + capturas reales (4 clases) + imágenes de prueba | `docs/presentacion/guion-demo.md`, `docs/presentacion/capturas/`, `docs/presentacion/imagenes-de-prueba/` |
| 1 | Problema y justificación | Informe universitario §2, §3 y §5 (GLOBOCAN 2024, MINSA) | `docs/informe-universitario.md` |
| 2. Documentación ordenada (4) | Informe completo y estructurado | Informe universitario (portada final, OE1–OE4, marco teórico, resultados) | `docs/informe-universitario.md` |
| 2 | Arquitectura y despliegue | Informe de arquitectura cloud (PDF) + runbook de despliegue | `docs/arquitectura-cloud.md/.pdf`, `docs/despliegue-final.md` |
| 2 | Pruebas y calidad | Informe de pruebas con trazabilidad CP-001…038, coberturas 93 % / 60,8 % (PDF) | `docs/pruebas-software.md/.pdf` |
| 2 | Metodología (Scrum) | Roles, backlog MoSCoW, sprints S0–S8, Definition of Done | `docs/scrum/` |
| 2 | Resultados ML (OE1/OE2/OE4) | Tabla comparativa única fuente + métricas por modelo + matrices/ROC | `docs/tabla-comparativa.md`, `ml/evaluation/reports/` |
| 2 | Diseño móvil (MVVM) | Pantallas y su correspondencia con ViewModels | `docs/diseno-pantallas.md` |
| 2 | Seguridad clínica y flujograma | Triaje por confianza/margen, fases y objetivos | `docs/mejora-capa-seguridad-clinica.md`, `docs/flujograma.md` |
| 2 | Artículo científico | Avance LACCEI, figuras y notas de corrección | `docs/paper_laccei/avance-paper.md`, `docs/notas-correccion-paper.md` |
| 3. Examen oral (8) | Preparación y dominio por integrante | FAQ con respuestas verificadas + guion de demo + ensayo cruzado por capas | `docs/presentacion/preguntas-frecuentes.md`, `docs/presentacion/guion-demo.md` |

## 2. Estructura de carpetas en Google Drive (espejo)

```text
00_indice/                 ← este documento (PDF) + enlaces
01_informe-universitario/  ← informe (PDF/DOCX)
02_arquitectura-y-despliegue/
03_pruebas-software/
04_scrum/
05_paper-laccei/           ← avance + figuras
06_presentacion/           ← guion, capturas, imágenes de prueba, diapositivas
07_app/                    ← APK 1.1.0 + SHA256SUMS.txt
```

## 3. Enlaces (completar antes de sustentar)

| Destino | Enlace público | Verificado |
| --- | --- | --- |
| Google Drive (carpeta del examen) | `[PENDIENTE: pegar enlace de Drive]` | ☐ abre sin permiso |
| Plataforma educativa (entrega) | `[PENDIENTE: pegar enlace/constancia]` | ☐ visible para el docente |
| GitHub — release 1.1.0 / APK | https://github.com/sonedxe/brain-tumor-classification/releases/tag/v1.1.0 | ☐ APK descarga |

## 4. Checklist de cierre (30 min)

- [ ] Subir a Drive la estructura §2 con los PDF **regenerados tras el cierre**
      (`docs/_pdf/build.sh`) y el APK `v1.1.0` con su `SHA256SUMS.txt`.
- [ ] Pegar enlaces en §3 y abrirlos en ventana de incógnito (permiso
      “cualquiera con el enlace”); registrar la misma constancia en la plataforma.
- [ ] Confirmar que la API de demo responde en `/api/v1/health` (versión 1.1.0,
      commit de `main`) o activar el Plan B sin conexión del guion.
- [ ] Ensayar el examen oral con `docs/presentacion/preguntas-frecuentes.md`:
      cada integrante responde preguntas de **todas** las capas (ML, backend,
      móvil, comercial), no solo de la suya.
- [ ] Llevar este índice impreso o abierto en la primera diapositiva de anexos.
