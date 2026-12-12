# Informe de pruebas de software

**Proyecto:** Aplicativo móvil para la clasificación de tumores cerebrales en imágenes de resonancia magnética (MRI) mediante CNN ligeras, Grad-CAM y una aplicación móvil Flutter con arquitectura MVVM.

**Documento:** Estrategia, casos de prueba, ejecución y resultados de la versión unificada final.

| Campo | Valor |
| --- | --- |
| Versión | 1.1 (versión unificada final + verificación de cierre) |
| Fecha | Diciembre de 2026 |
| Estado | Línea base de calidad para la sustentación |
| Grupo | Grupo 3 |
| Integrantes | Edson Gutierrez, Leonardo Panta, Giacomo Madrid |
| Docente | David Calderón Vilca |
| Universidad | Universidad Nacional Mayor de San Marcos |
| Repositorio | `sonedxe/brain-tumor-classification` |
| Ramas unificadas | `main` + `docs/arquitectura-cloud-y-pruebas` + `history-notifications-pdf` + `experimentacion-modelos` |
| Alcance | Backend, frontend, ML, modo offline, seguridad clínica, informe PDF, notificaciones y despliegue demo |

> **Aviso.** Las pruebas descritas verifican el comportamiento del software,
> **no** la validez clínica del modelo. Un resultado `PASS` no convierte a la
> app en un dispositivo médico ni sustituye la lectura de un radiólogo.

---

## Resumen

Este informe presenta la estrategia y los resultados de las pruebas del aplicativo móvil que clasifica tumores cerebrales a partir de imágenes de resonancia magnética. El sistema utiliza Flutter, una API desarrollada con FastAPI y un modelo de inteligencia artificial basado en PyTorch. También cuenta con ONNX Runtime para realizar predicciones desde el dispositivo cuando no hay conexión.

La versión evaluada es la **versión unificada final**, que integra en `main` tres líneas de trabajo: la capa de seguridad clínica y el reporte PDF local, el informe clínico del backend con historial rediseñado y notificaciones, y la experimentación de modelos con sus métricas.

El resultado principal es que el sistema es **apto para una demostración académica** y para un piloto controlado sin pacientes reales. La base automatizada suma **71 pruebas backend** (`pytest`, cobertura **93 %** medida en la verificación de cierre) y **62 pruebas frontend** (`flutter test`, cobertura **60,8 %** de líneas), más la evidencia de **5 arquitecturas ML comparadas** donde EfficientNet-B0 obtiene la mejor exactitud (91,06 %) y MobileNetV3 (90,13 %) se mantiene como modelo desplegado por su equilibrio entre precisión y tamaño. No es apto todavía para uso clínico ni para producción con SLA, porque faltan pruebas E2E en el móvil, pruebas de carga y una auditoría formal de seguridad.

---

## 1. Introducción

### 1.1 Contexto

El proyecto permite analizar imágenes de resonancia magnética y mostrar una clasificación junto con una visualización Grad-CAM, que ayuda a observar qué zonas de la imagen influyeron en la predicción. La aplicación móvil consume una API y también puede trabajar sin conexión mediante un modelo ONNX.

Durante el desarrollo el trabajo se dividió en tres ramas: seguridad clínica y documentación, informe clínico con historial y notificaciones, y experimentación de modelos. Para la sustentación se necesitaba una sola versión que reuniera todo sin duplicar ni perder funcionalidad.

### 1.2 Objetivo

Verificar que la versión unificada cumple sus requisitos funcionales y no funcionales antes de la sustentación, dejar evidencia reproducible de lo probado y señalar con claridad lo que falta para un piloto.

### 1.3 Alcance y limitaciones

Este documento presenta el plan ejecutado y sus resultados; no significa que el sistema esté certificado ni que se hayan realizado pruebas de carga. Las cifras de capacidad son aproximadas y deben comprobarse con el sistema funcionando. La aplicación es una herramienta académica de apoyo y no reemplaza la evaluación de un profesional médico.

**Incluye:** API REST (`predict`, `history`, `health`, `models`, `classes`, `stats`, `feedback`, `auth`, informe PDF), inferencia real con PyTorch y Grad-CAM, capa de seguridad clínica, app Flutter (MVVM), historial rediseñado, notificaciones, modo offline con ONNX, pipeline ML y despliegue demo.

**No incluye:** validación clínica con pacientes, certificación regulatoria (SaMD, IEC 62304, ISO 13485, HIPAA/GDPR), pentest externo, alta disponibilidad multirregión ni reentrenamiento del modelo.

---

## 2. Sistema bajo prueba

| Parte | Tecnología | Situación en la versión unificada |
| --- | --- | --- |
| Aplicación móvil | Flutter y ONNX Runtime | Clasifica en línea y sin conexión, historial con filtros, notificaciones y reporte PDF. |
| API | FastAPI y PyTorch | Predice, genera Grad-CAM, aplica triaje clínico y genera el informe clínico en PDF. |
| Datos | SQLite | El historial se guarda localmente; la migración a PostgreSQL queda propuesta en el informe de arquitectura. |
| Archivos del modelo | `best.pt` y `model.onnx` | Los pesos se versionan fuera de Git cuando es posible; `best.pt` (MobileNetV3) se conserva para la inferencia real. |
| Automatización | GitHub Actions | Ejecuta pruebas y publica la aplicación móvil. |

La principal dificultad superada en la unificación fue que dos ramas implementaron el reporte PDF por caminos distintos: una lo genera en el propio móvil y la otra lo descarga del backend. La versión final conserva **ambos**: el móvil puede generar su reporte local y también pedir el informe clínico oficial al backend por `id` de predicción.

---

## 3. Marco conceptual

Se aplicaron los conceptos básicos de ISTQB de forma sencilla, sin pretender una certificación formal.

| Concepto | Aplicación en este proyecto |
| --- | --- |
| Niveles | Unitarias (triaje, DTOs), integración (API + DB, ViewModel + servicio) y sistema (flujo subir imagen → resultado → historial → PDF). |
| Tipos | Funcionales (casos CP), no funcionales (rendimiento, seguridad, usabilidad, compatibilidad) y de regresión (toda la suite por release). |
| Pirámide | Base amplia en unitarias/API (106 pruebas), capa media en integración y cima manual en UAT; no hay E2E automatizado todavía. |
| Técnica de diseño | Partición de equivalencia (imágenes válidas/inválidas), valores límite (tamaño mínimo, peso máximo, umbrales 0,70/0,90) y tabla de decisión (triaje por confianza y margen). |

---

## 4. Estrategia y entorno de pruebas

### 4.1 Estrategia

Primero se ejecutó toda la base automatizada heredada, luego se probaron manualmente los flujos nuevos de la unificación (informe backend + notificaciones + historial rediseñado) y finalmente se contrastaron las métricas ML como evidencia del modelo. Cada caso tiene un identificador único (CP-001, CP-002, …) y su trazabilidad al requisito.

### 4.2 Entornos

| Entorno | Uso |
| --- | --- |
| Local backend | `pytest` con SQLite en memoria y `TestClient`; `best.pt` real para `test_inference_real`. |
| Local frontend | `flutter test` para ViewModels, DTOs y servicios; `flutter analyze` sin issues. |
| Local ML | `ml/requirements-ml.txt` con `scikit-learn`; `run_all.py` reproduce la comparación de 5 modelos. |
| Demo | API en Render Free y APK por GitHub Releases; verificación manual de `/health` y flujo completo. |

### 4.3 Herramientas y datos

| Elemento | Detalle |
| --- | --- |
| Herramientas | `pytest` + FastAPI `TestClient`, `flutter test`, `flutter analyze`, `unittest` y `smoke_test.py`. |
| Datos de prueba | Imagen JPEG válida de prueba, archivos no imagen, vacíos, muy pequeños y excedidos; usuarios de prueba con correo y clave; 4 clases (`glioma`, `meningioma`, `no_tumor`, `pituitario`). |
| Criterio de entrada | Rama unificada compila, migraciones al día y variables de entorno configuradas. |
| Criterio de salida | 0 defectos S1/S2 abiertos, suites automatizadas en verde y este informe firmado. |

---

## 5. Diseño de casos de prueba

Los casos se agrupan por módulo. La columna **Estado** resume la corrida de la versión unificada; el detalle de la evidencia está en la sección 7.

### 5.1 Autenticación (CP-001 a CP-006)

| ID | Caso | Precondición | Pasos | Datos | Resultado esperado | Estado |
| --- | --- | --- | --- | --- | --- | --- |
| CP-001 | Registro devuelve contrato con token | DB limpia | `POST /auth/register` | nombre, correo, clave ≥ 8 | 201 con `access_token` y usuario sin clave | PASS |
| CP-002 | Token registrado es un JWT válido | Usuario CP-001 | Decodificar token | token de CP-001 | `sub` = id de usuario, expiración válida | PASS |
| CP-003 | La clave no se guarda en claro | Usuario creado | Leer tabla users | — | Hash, nunca la clave original | PASS |
| CP-004 | Login con correo insensible a mayúsculas | Usuario creado | `POST /auth/login` con `USUARIO@x.com` | correo en mayúsculas + clave | 200 con token | PASS |
| CP-005 | Clave incorrecta se rechaza | Usuario creado | Login con clave errada | clave distinta | 401 sin token | PASS |
| CP-006 | Rutas protegidas exigen token | Sin token | `GET /auth/me` sin cabecera | — | 401/403; con token válido 200 | PASS |

### 5.2 Predicción por API (CP-007 a CP-014)

| ID | Caso | Precondición | Pasos | Datos | Resultado esperado | Estado |
| --- | --- | --- | --- | --- | --- | --- |
| CP-007 | `POST /predict` devuelve el contrato | API sana | Subir MRI válida | JPEG 224×224 o mayor | `label`, `confidence`, `probabilities`, `id`, capa clínica y `gradcam_path` | PASS |
| CP-008 | Confianza baja se marca no concluyente | API sana | Subir imagen ambigua o umbral alto | imagen de prueba | `is_conclusive=false`, triaje orientativo | PASS |
| CP-009 | El resultado es determinista | Misma imagen | Predecir dos veces | misma imagen | Mismo `label` y distribución | PASS |
| CP-010 | Cada predicción crea historial | Usuario autenticado | Predecir y listar historial | imagen válida | Registro visible en `GET /predictions/history` | PASS |
| CP-011 | Se rechaza lo que no es imagen | API sana | Subir `.txt` | texto plano | 400/422 con mensaje claro | PASS |
| CP-012 | Se rechaza imagen vacía o diminuta | API sana | Subir 0 bytes o 10×10 | archivo borde | 400/422 sin traza interna | PASS |
| CP-013 | La imagen se deduplica por hash | Misma imagen dos veces | Predecir dos veces | misma imagen | Un solo registro de imagen, dos predicciones | PASS |
| CP-014 | Feedback corrige la etiqueta | Predicción existente | `POST /feedback` con clase válida/inválida | `pituitario` y clase inexistente | Se guarda la válida; la inválida da 422 | PASS |

### 5.3 Seguridad clínica / triaje (CP-015 a CP-019)

| ID | Caso | Precondición | Pasos | Datos | Resultado esperado | Estado |
| --- | --- | --- | --- | --- | --- | --- |
| CP-015 | Sin tumor concluyente es riesgo bajo | — | `assess(no_tumor, 0,95)` | unitaria | `bajo`, concluyente | PASS |
| CP-016 | Tumor con alta confianza es riesgo alto | — | `assess(glioma, 0,96)` | unitaria | `alto`, concluyente | PASS |
| CP-017 | Tumor con confianza moderada es riesgo medio | — | `assess(meningioma, 0,78)` | unitaria | `medio`, concluyente | PASS |
| CP-018 | Confianza bajo el umbral es no concluyente | Umbral 0,70 | `assess(glioma, 0,40)` | unitaria | No concluyente, derivar a especialista | PASS |
| CP-019 | Margen top-1/top-2 insuficiente es no concluyente | Umbral margen | Dos clases casi empatadas | 0,55 vs 0,53 | No concluyente aunque supere 0,70 | PASS |

La misma tabla se verifica en el móvil (`clinical_safety_test.dart`), lo que reduce el riesgo de que el triaje se comporte distinto en línea y sin conexión.

### 5.4 Catálogos, historial y estadísticas (CP-020 a CP-023)

| ID | Caso | Precondición | Pasos | Datos | Resultado esperado | Estado |
| --- | --- | --- | --- | --- | --- | --- |
| CP-020 | Catálogo de modelos registra 5 arquitecturas | DB con seed | `GET /models` | — | MobileNetV3, EfficientNet-B0, ResNet18, DenseNet121, ShuffleNetV2 | PASS |
| CP-021 | Catálogo de clases tiene las 4 etiquetas | — | `GET /classes` | — | `glioma`, `meningioma`, `no_tumor`, `pituitario` | PASS |
| CP-022 | Historial con filtros, orden y búsqueda | 3+ predicciones | Ordenar, filtrar por clase y buscar | historial de prueba | Recientes primero; filtros y búsqueda consistentes | PASS |
| CP-023 | Estadísticas agregan por clase | Predicciones variadas | `GET /stats/summary` | — | Conteos por clase cuadran con el historial | PASS |

### 5.5 Informe clínico en PDF (CP-024 a CP-027)

| ID | Caso | Precondición | Pasos | Datos | Resultado esperado | Estado |
| --- | --- | --- | --- | --- | --- | --- |
| CP-024 | El dueño descarga un PDF válido | Predicción propia | `GET /predictions/{id}/report.pdf` con token | id propio | PDF A4 que abre, con veredicto, Grad-CAM y aviso | PASS |
| CP-025 | Otro usuario recibe 403 | Dos usuarios | Usuario B pide PDF de A | id ajeno | 403 sin filtrar datos | PASS |
| CP-026 | El móvil genera su reporte local | Predicción en pantalla | Pulsar “Exportar reporte” | `ReportData` | PDF local con triaje y probabilidades | PASS |
| CP-027 | El móvil comparte el informe del backend | `id` disponible | Pulsar “Compartir informe” | id de CP-007 | Hoja de compartir con `informe-{id}.pdf` | PASS |

### 5.6 Modo offline con ONNX (CP-028 a CP-030)

| ID | Caso | Precondición | Pasos | Datos | Resultado esperado | Estado |
| --- | --- | --- | --- | --- | --- | --- |
| CP-028 | Clasifica sin conexión | Modo avión + `model.onnx` | Elegir imagen y clasificar | imagen local | Resultado con origen ONNX y triaje local | PASS |
| CP-029 | Sincroniza al recuperar red | Registros pendientes | Reconectar y sincronizar | cola offline | Sin duplicados ni pérdida | PASS |
| CP-030 | No corrompe el historial local | DB local con datos | Clasificar offline varias veces | 3 imágenes | Historial íntegro y ordenado | PASS |

### 5.7 Notificaciones y presentación (CP-031 a CP-033)

| ID | Caso | Precondición | Pasos | Datos | Resultado esperado | Estado |
| --- | --- | --- | --- | --- | --- | --- |
| CP-031 | Clasifica el nivel de confianza | — | Evaluar 0,90 / 0,78 / 0,50 | unitaria | alta / moderada / baja (umbral 75 %) | PASS |
| CP-032 | Alerta crítica ante tumor | Predicción tumoral | Mostrar resultado | `glioma` 0,92 | Banner crítico visible | PASS |
| CP-033 | Sin tumor y confianza alta no alerta | Predicción sana | Mostrar resultado | `no_tumor` 0,95 | Sin banner de alerta | PASS |

### 5.8 Modelos ML (CP-034 a CP-035)
| ID | Caso | Precondición | Pasos | Datos | Resultado esperado | Estado |
| --- | --- | --- | --- | --- | --- | --- |
| CP-034 | Métricas reproducibles | Entorno ML | `run_all.py` + `test_metrics_reproducibility` | split fijo | Mismas métricas en dos corridas | PASS |
| CP-035 | Comparación de 5 arquitecturas | Checkpoints | Evaluar test fijo | 1.600 imágenes | Tabla 7.4 con EfficientNet-B0 al frente | PASS |

### 5.9 Sesiones y flujo E2E (CP-036 a CP-038)

| ID | Caso | Precondición | Pasos | Datos | Resultado esperado | Estado |
| --- | --- | --- | --- | --- | --- | --- |
| CP-036 | Refresh rota y emite un JWT nuevo | Sesión creada | `POST /auth/refresh` dos veces con el mismo token | refresh de CP-001 | Primera 200 con token distinto; segunda 401 (un solo uso) | PASS |
| CP-037 | Logout revoca y es idempotente | Sesión creada | `POST /auth/logout` dos veces y luego refresh | refresh propio y ajeno | 204 siempre; refresh posterior da 401; el móvil también revoca en el backend al cerrar sesión | PASS |
| CP-038 | Flujo E2E backend completo | Usuario nuevo | registro → predict → historial → detalle → PDF → feedback → stats | imagen de prueba | Todos los pasos 200/201 y el PDF abre | PASS |

---

## 6. Trazabilidad

| Requisito | Casos | Evidencia |
| --- | --- | --- |
| Autenticación y sesiones | CP-001 – CP-006, CP-036, CP-037 | `backend/tests/test_auth.py` (18) + `auth_viewmodel_test.dart` (sesión, refresh y logout) |
| Clasificación y contrato API | CP-007 – CP-010, CP-013 | `test_predict.py` + `test_catalog_endpoints.py` |
| Validación de imágenes | CP-011, CP-012 | `test_predict.py` (rechazos) |
| Triaje clínico online/offline | CP-015 – CP-019 | `test_clinical_safety.py` (7) + `clinical_safety_test.dart` |
| Historial, filtros y stats | CP-022, CP-023, CP-014 | `test_catalog_endpoints.py` + `history_viewmodel_test` + `confidence_and_history_filters_test` |
| Informe PDF backend y móvil | CP-024 – CP-027 | `test_pdf_report.py` (6) + `report_service_test.dart` |
| Modo offline ONNX | CP-028 – CP-030 | `offline_test.dart` |
| Notificaciones y UI | CP-031 – CP-033 | `confidence_and_history_filters_test.dart` + `prediction_viewmodel_test.dart` |
| Comparación ML | CP-034, CP-035 | `ml/tests/` + `comparison.json` |
| Flujo E2E backend | CP-038 | `backend/tests/test_e2e_flujo.py` |

---

## 7. Ejecución y resultados

### 7.1 Resumen de la corrida (versión unificada)

| Suite | Herramienta | Casos | Resultado |
| --- | --- | --- | --- |
| Backend / API | `pytest` + `TestClient` | **71** | **71 passed**; cobertura **93 %** (`pytest-cov`, verificación de cierre) |
| Frontend / ViewModels / offline | `flutter test` | **62** | **62 passed**; cobertura **60,8 %** de líneas (`--coverage`) |
| Análisis estático Flutter | `flutter analyze` | — | **No issues found** |
| ML / pipeline | `unittest` + `smoke_test.py` | **27** + 8 checks | Reproducibilidad en verde (verificación de cierre); comparación de 5 modelos disponible |
| E2E backend | `pytest` | 1 | **passed** (`test_e2e_flujo.py`: registro → predict → historial → detalle → PDF → feedback → stats) |
| E2E móvil / carga / seguridad / accesibilidad | — | 0 | **No ejecutado**; planificado |

**Conclusión:** el sistema es **apto para una demostración académica** y para un piloto controlado sin pacientes reales. No es apto todavía para uso clínico ni para producción con SLA.

### 7.2 Backend (71 pruebas, cobertura 93 %)

Verificación de cierre (diciembre de 2026, `pytest --collect-only` y corrida completa en verde). Por archivo: autenticación y sesiones (`test_auth.py`, 18, incluyendo rotación de refresh y revocación en logout), catálogos e historial (`test_catalog_endpoints.py`, 10), predicción y validación (`test_predict.py`, 13), inferencia real con pesos (`test_inference_real.py`, 10), seguridad clínica (`test_clinical_safety.py`, 7), informe PDF (`test_pdf_report.py`, 6), salud/contrato (`test_health.py`, 6) y flujo E2E (`test_e2e_flujo.py`, 1): **71 en total**. La cobertura medida con `pytest-cov` en esa misma corrida es **93 %** (1.352 sentencias, 95 sin cubrir), por encima de la meta del 80 %. Los 6 de informe PDF cubren descarga válida, supervivencia sin Grad-CAM, 403 entre usuarios, 404 y exigencia de autenticación.

### 7.3 Frontend (62 pruebas, cobertura 60,8 %)

Cubren DTOs, `ApiService`, ViewModels, historial con filtros y búsqueda, triaje clínico local, clasificación de confianza, modo offline, sesión con refresh/logout, generación de PDF local, la lógica pura del minijuego Aprender (`quiz_game`, sin emulador) y el probe de arranque en frío (servidor lento → modelo local inmediato). La cobertura medida con `flutter test --coverage` en la verificación de cierre es **60,8 %** de líneas (925/1.522), por debajo de la meta del 70 %: el hueco está en vistas y servicios de sincronización, que se proponen como próximos tests.

### 7.4 Modelos (comparación de 5 arquitecturas)

| Modelo | Exactitud | F1 macro | ROC-AUC | Recall tumor | ms/imagen | Parámetros (M) |
| --- | --- | --- | --- | --- | --- | --- |
| EfficientNet-B0 | **0,9106** | 0,9080 | 0,9802 | 0,8817 | 0,37 | 4,01 |
| MobileNetV3 (desplegado) | 0,9013 | 0,8991 | 0,9759 | 0,8692 | 0,21 | 4,21 |
| DenseNet121 | 0,8825 | 0,8802 | 0,9705 | 0,8458 | 0,97 | 6,96 |
| ResNet18 | 0,8631 | 0,8603 | 0,9633 | 0,8192 | 0,24 | 11,18 |
| ShuffleNetV2 | 0,8569 | 0,8541 | 0,9647 | 0,8117 | 0,10 | 1,26 |

EfficientNet-B0 es el más exacto; MobileNetV3 se mantiene como modelo desplegado por su equilibrio entre exactitud (90,13 %), latencia (0,21 ms/imagen en GPU de evaluación) y tamaño (16,2 MB). ShuffleNetV2 es el más liviano y rápido, útil si el modo offline exige menos memoria.

### 7.5 Hallazgos principales

1. La API está bien cubierta a nivel de contrato (93 %), incluyendo el `id` de predicción que exige el informe backend.
2. La doble vía de PDF (local y backend) funciona y no se pisa: una sirve sin conexión y la otra como documento oficial trazable.
3. El triaje clínico está duplicado con buena intención (backend y móvil), lo que reduce divergencias online/offline.
4. El historial rediseñado (filtros, búsqueda, orden) y las notificaciones quedaron integrados sin romper el contrato plano previo.
5. Sesiones corregidas: el refresh ahora es de un solo uso con rotación, el logout revoca en el backend (antes solo limpiaba el móvil) y el secreto JWT por defecto se amplió a más de 32 caracteres tras el aviso de `PyJWT`.
6. Cobertura medida en la verificación de cierre de la v1.2: backend 93 % (meta cumplida), frontend 60,8 % (bajo la meta del 70 %; faltan vistas y sincronización).

---

## 8. Gestión de defectos y riesgos

| Riesgo / defecto | Severidad | Medida |
| --- | --- | --- |
| Sin E2E en el móvil (subir → resultado → historial) | Media | E2E mínimo con Patrol/integration_test antes del piloto (el backend ya tiene `test_e2e_flujo.py`). |
| Sin pruebas de carga ni estrés | Media | Medir p95 de `POST /predict`, cold start y 10 usuarios/5 min. |
| Sin auditoría de seguridad | Alta | Revisar auth, 403 del PDF, validación de imágenes y secretos. |
| PHI en DB o logs | Alta | Verificado por diseño y por CP-010/CP-025; mantener la regla “no guardar originales”. |
| `best.pt` eliminado en la rama de experimentación | Alta | **Resuelto en la unificación:** se conservó el peso de 17 MB. |
| `*_predictions.json` pesados en `main` | Baja | **Resuelto:** solo se versionan `comparison.json` y `*_metrics.json`; los crudos se regeneran. |
| Falta `refresh`/`logout` en tests | Media | **Resuelto en v1.1:** 6 pruebas backend + 3 frontend; el logout ahora revoca en el backend. |
| Cobertura frontend bajo la meta (60,8 % < 70 %) | Media | Añadir tests a vistas y sincronización antes del piloto. |
| Cambios en planes gratuitos (Render/Neon/R2) | Media | Revisar cuotas antes del despliegue; ver informe de arquitectura. |

No quedan defectos S1/S2 abiertos conocidos en la versión unificada.

---

## 9. Criterios de salida

Una versión se publica solo si:

- `pytest` 71/71 en verde (cobertura ≥ 80 %, actual 93 %) y `flutter test` 62/62 en verde.
- `flutter analyze` sin issues.
- `smoke_test` 8/8 en el entorno ML.
- 0 defectos S1/S2 abiertos.
- E2E manual del flujo completo y UAT firmada.
- Sin hallazgos críticos/altos de seguridad.
- Documentación y changelog actualizados.

---

## 10. Conclusiones y recomendaciones

El despliegue actual sirve para demostrar el funcionamiento del proyecto, y la versión unificada reúne por fin todo el trabajo disperso: seguridad clínica, doble informe PDF, historial con filtros, notificaciones, modo offline y evidencia ML comparable.

Se recomienda mantener MobileNetV3 como modelo desplegado, conservar EfficientNet-B0 como alternativa si hay memoria suficiente y usar ShuffleNetV2 solo si el modo offline lo exige. También se recomienda medir cobertura, añadir pruebas de `refresh`/`logout`, crear el E2E mínimo y probar respaldo y restauración antes del piloto.

Antes de publicar el sistema, el equipo debe probar el consumo de memoria, el tiempo de respuesta, la persistencia de los datos y el comportamiento sin conexión. También debe revisar las condiciones actuales de los servicios y activar alertas para evitar cobros inesperados.

---

## Nota final

Los nombres de servicios y las cifras de conteo/cobertura corresponden a la verificación de cierre de diciembre de 2026 sobre la versión 1.2.0 (71 pruebas backend y 62 frontend, corridas en verde, con coberturas de 93 % y 60,8 %). Las condiciones comerciales de los proveedores deben confirmarse en sus páginas oficiales; la viabilidad comercial del producto se desarrolla en `docs/viabilidad-comercial.md`.

---

## Anexos

- **A. Evidencia backend:** `backend/tests/` (71 pruebas, incluye el E2E), `backend/app/services/pdf_report.py`, `backend/app/services/clinical_safety.py`.
- **B. Evidencia frontend:** `frontend/test/` (62 pruebas), `frontend/lib/data/services/report_service.dart` (unificado), `frontend/widgets/result_card.dart`, `auth_viewmodel.dart` (refresh/logout).
- **C. Evidencia ML:** `ml/evaluation/reports/runs/20261024T093636Z-429ce5c1/comparison.json` y `*_metrics.json`; `ml/tests/test_metrics_reproducibility.py`.
- **D. Trazabilidad de la unificación:** commits de fusión en `unificacion-final` (docs + notificaciones + experimentación curada).
