# Clasificación de Tumores Cerebrales en Imágenes de Resonancia Magnética

Aplicativo móvil con Deep Learning para la clasificación multiclase de tumores
cerebrales en imágenes de resonancia magnética (MRI).

Comparación de cuatro arquitecturas CNN ligeras (**MobileNetV3**, **EfficientNetB0**,
**ShuffleNetV2**, **DenseNet121**) contra **ResNet18** como modelo de referencia,
con evaluación de interpretabilidad mediante **Grad-CAM**.

> Aviso: esta herramienta es de apoyo académico y **no constituye un dispositivo
> médico ni sustituye el criterio de un radiólogo**.

## La app en capturas — respaldo de la demo

Capturas reales tomadas en emulador con el APK 1.1.0 (flujo principal) y
1.2.0 (minijuego Aprender). **Si el teléfono o el backend fallan durante la
sustentación, esta galería es el Plan B**: se recorre en orden (Analizar →
Resultado/Grad-CAM → Historial → Panel → Diagnóstico → Aprender) y las
cuatro clases quedan demostradas abajo.

<p align="center">
  <img src="docs/presentacion/capturas/01-analizar.png" width="230" alt="Pantalla Analizar: elegir una MRI y clasificarla">
  <img src="docs/presentacion/capturas/02-resultado-gradcam.png" width="230" alt="Resultado con etiqueta, confianza, triaje clínico y comparador MRI original vs Grad-CAM">
  <img src="docs/presentacion/capturas/03-historial.png" width="230" alt="Historial de análisis con filtros y búsqueda">
  <img src="docs/presentacion/capturas/04-panel.png" width="230" alt="Panel con indicadores y distribución por clase">
  <img src="docs/presentacion/capturas/05-diagnostico-deploy.png" width="230" alt="Diagnóstico del despliegue: versión de API, commit, modelo y base de datos">
</p>

<p align="center">
  <img src="docs/presentacion/capturas/06-resultado-glioma.png" width="230" alt="Resultado glioma 96,6 %">
  <img src="docs/presentacion/capturas/07-resultado-meningioma.png" width="230" alt="Resultado meningioma 98,4 %">
  <img src="docs/presentacion/capturas/08-resultado-pituitario.png" width="230" alt="Resultado tumor pituitario 99,7 %">
  <img src="docs/presentacion/capturas/09-resultado-sin-tumor.png" width="230" alt="Resultado sin tumor 100 %">
</p>

<p align="center">
  <img src="docs/presentacion/capturas/10-aprender-pregunta.png" width="230" alt="Minijuego Aprender: MRI de práctica y 4 opciones para adivinar la categoría">
  <img src="docs/presentacion/capturas/11-aprender-respuesta-ia.png" width="230" alt="Respuesta correcta con puntos y racha, análisis de la IA precalculado con barras de probabilidad y Grad-CAM">
  <img src="docs/presentacion/capturas/12-aprender-ficha.png" width="230" alt="Ficha modal de una clase al tocar su chip">
</p>

| Fila 1 (flujo) | Fila 2 (una imagen verificada por clase) | Fila 3 (minijuego, v1.2.0) |
| --- | --- | --- |
| Analizar una MRI → resultado con confianza, **triaje clínico** y comparador arrastrable **MRI vs. Grad-CAM** → Historial → Panel → Diagnóstico del despliegue (`/health` v1.2.0) | Glioma 96,6 % · Meningioma 98,4 % · Pituitario 99,7 % · Sin tumor 100 % (imágenes de prueba en `docs/presentacion/imagenes-de-prueba/`) | Aprender jugando: primero responde el estudiante, después ve la IA — **12 casos precalculados con Grad-CAM empaquetado**, sin red ni esperas |

## Criterio 1 del examen — dónde está cada cosa

Documento único: [`docs/viabilidad-comercial.md`](docs/viabilidad-comercial.md)

| La rúbrica pide | Dónde está |
| --- | --- |
| Problema real cuantificado | Viabilidad §1 — GLOBOCAN 2024 (Perú: 1.616 casos nuevos de cáncer de cerebro/SNC) y 495 radiólogos MINSA; también informe §5 |
| **Mercado objetivo real** | Viabilidad §2 — hoy: **estudiantes e investigadores** (simulador educativo con el minijuego Aprender, sin pacientes); clínico: ninguno sin validación ni registro |
| Propuesta de valor (honesta) | Viabilidad §2-§3 — **simulador educativo e prototipo de investigación**: pipeline completo y explicable sobre un dataset público. **No** es una segunda lectura ni un tamizaje utilizable en pacientes |
| **Viabilidad comercial** | Viabilidad §2 y §5 — como producto clínico, **hoy no viable**: ninguna institución debería aceptarla sin validación clínica, DICOM, registro DIGEMID e integración asistencial. Viable hoy solo como demo académica (USD 0) |
| **Beneficios económicos** | Viabilidad §4 — **no estimables hoy**: el radiólogo debe leer el estudio completo de todos modos (revisar la app puede sumar tiempo) y no existe comprador legítimo sin registro sanitario |
| **Potencial retorno de la inversión** | Viabilidad §4 — **no calculable sin inventar cifras**; se retiró el cálculo anterior basado en supuestos. Solo tendría sentido tras un piloto de investigación que mida tiempos reales y costos de cumplimiento |
| Barreras (regulatorio, validación, privacidad) | Viabilidad §5 — checklist completo (DICOM/PACS, validación externa, estudio con lectores, calidad SaMD, DIGEMID Ley 29459 / D.S. 003-2020-SA, Ley 29733) |

> Honestidad para la sustentación: la carga de enfermedad (GLOBOCAN/MINSA)
> **no** es demanda de esta app. Defenderemos el prototipo y sus límites,
> no un retorno comercial que no existe.

## Novedades 1.2.0

- **Minijuego Aprender (enfoque educacional):** la antigua pantalla Info se
  fusiona en una pantalla de práctica para estudiantes — adivinar la
  categoría de 12 MRI reales entre 4 opciones, con puntos/racha, feedback
  inmediato y revelado posterior de la IA. Los **12 casos traen predicción y
  Grad-CAM precalculados** (`ml/evaluation/prepare_game_demo.py`), sin
  computar en caliente. Las fichas de las 4 clases son chips que abren un
  modal sutil al tocarlas.
- **Arranque en frío sin cuelgues (Render free):** probe de salud de 4 s
  antes de clasificar; si el servidor tarda en despertar, se clasifica al
  instante con el ONNX local (mensaje honesto en pantalla y banner), y la
  sincronización reintenta en segundo plano con probe corto cada 30 s
  cuando haya cola — sin ocultar el cold start. El diagnóstico del
  despliegue responde en ≤ 8 s con el mismo criterio.

## Novedades 1.1.0

- **Comparador Grad-CAM interactivo:** MRI original vs. mapa de calor con una
  línea arrastrable, para explicar la interpretabilidad en la demo.
- **Diagnóstico del despliegue en la app:** versión de la API, commit, entorno,
  modelo, base de datos, uptime y latencia desde `GET /api/v1/health`.
- **Health versionado:** `/health` y `/version` exponen la versión y el build;
  además viajan en las cabeceras `X-App-Version` y `X-Git-Commit`.
- **Historial y panel más útiles:** resumen de actividad, tarjetas tocables,
  dona de distribución por clase y confianza media.
- **Identidad visual:** icono propio, splash de marca y contrastes AA.
- **Producción:** firma release opcional, Dockerfile con el modelo incluido,
  sync offline más robusta y APK por ABI.

## Arquitectura

```
┌──────────────────────┐        HTTP / JSON        ┌─────────────────────────┐
│  frontend/           │  ───────────────────────► │  backend/               │
│  Flutter (MVVM)      │   POST /api/v1/predict    │  FastAPI                │
│                      │  ◄─────────────────────── │  + SQLite               │
│  Model / ViewModel / │   { label, confidence,    │  + inferencia           │
│  View                │     probabilities,        │  + Grad-CAM             │
└──────────┬───────────┘     gradcam_path }         └───────────┬─────────────┘
           │                                                  │
           │  la imagen se carga,                             │  lee pesos
           │  nunca se envía datos                           ▼
           │  del paciente                        ┌─────────────────────────┐
           │                                     │  ml/                    │
           │                                     │  PyTorch + torchvision │
           │                                     │  dataset / training /   │
           │                                     │  evaluation / models    │
           └─────────────────────────────────────►└─────────────────────────┘
                                                   SQLite (historial)
```

El backend guarda únicamente el hash SHA-256 de la imagen. No se almacenan
nombres de pacientes, metadatos DICOM ni ningún dato que permita reidentificar
a un sujeto.

## Estructura

| Ruta | Contenido |
| --- | --- |
| `ml/` | Dataset, entrenamiento (PyTorch + torchvision), evaluación, Grad-CAM y pesos |
| `backend/` | API FastAPI, inferencia, persistencia SQLite |
| `frontend/` | App Flutter con arquitectura MVVM |
| `docs/` | Paper, tesis, notas de corrección y tabla comparativa |
| `docs/scrum/` | Metodología Scrum: backlog, sprints y Definition of Done |
| `docs/paper_laccei/` | Avance del artículo científico (formato LACCEI) |

## Clases

Definidas en un único archivo, `ml/configs/labels.json`, que es la fuente de
verdad compartida entre el entrenamiento y el backend para evitar que se
desincronicen:

`glioma` · `meningioma` · `pituitario` · `no_tumor`

## Contrato de la API

```http
POST /api/v1/predict
Content-Type: multipart/form-data
field: file
```

```json
{
  "label": "meningioma",
  "confidence": 0.97,
  "probabilities": {
    "glioma": 0.01,
    "meningioma": 0.97,
    "pituitario": 0.01,
    "no_tumor": 0.01
  },
  "gradcam_path": "/static/gradcam/9f2a.png",
  "model_version": "mobilenetv3-v1",
  "inference_ms": 82.4
}
```

Otros endpoints: `GET /api/v1/health` (verifica que el modelo esté cargado y
expone versión, commit y estado de la base de datos), `GET /api/v1/version`
(versión del despliegue aunque el modelo aún esté cargando),
`GET /api/v1/history` (historial de predicciones),
`GET /api/v1/predictions/{id}` (detalle con las cuatro probabilidades),
`POST /api/v1/predictions/{id}/feedback` (revisión humana del resultado),
`GET /api/v1/models` (los cinco modelos registrados, con sus métricas),
`GET /api/v1/classes` (catálogo de clases) y
`GET /api/v1/stats/summary` (conteo por clase y latencia media).

El health de la versión 1.1.0 responde así (los campos históricos se
conservan para clientes anteriores):

```json
{
  "status": "ok",
  "service": "Brain Tumor Classification API",
  "version": "1.1.0",
  "model_ready": true,
  "model_version": "mobilenetv3-v1",
  "model_architecture": "mobilenetv3",
  "classes": ["glioma", "meningioma", "pituitario", "no_tumor"],
  "database": "ok",
  "build": {
    "git_commit": "d6f5fde",
    "git_branch": "main",
    "environment": "production",
    "started_at": "2026-12-04T22:00:00+00:00",
    "uptime_seconds": 42.1,
    "python_version": "3.12.13"
  }
}
```

La versión también se envía en las cabeceras `X-App-Version` y
`X-Git-Commit`, útiles para un smoke test del despliegue.

La cuenta es opcional y usa **JWT real con sesiones revocables**:
`POST /api/v1/auth/register`, `POST /api/v1/auth/login` (devuelven
`{ access_token, token_type, name, email, expires_in, refresh_token }`),
`POST /api/v1/auth/refresh` (rota el refresh token), `POST /api/v1/auth/logout`
y `GET /api/v1/auth/me` (valida el token). El `AuthViewModel` persiste la sesión
con `SharedPreferences`. Documentación interactiva en `/docs` cuando el servidor
está corriendo.

## Modelo de datos

Ocho tablas normalizadas (SQLAlchemy sobre SQLite). Los catálogos se siembran al
arrancar: las clases desde `ml/configs/labels.json` y los modelos desde las
métricas de `ml/evaluation/reports/comparison.json`.

| Tabla | Propósito |
| --- | --- |
| `users` | cuentas (rol, borrado lógico) |
| `ml_models` | registro de los cinco modelos (arquitectura, versión, accuracy) |
| `lesion_classes` | catálogo de las clases (`glioma`, `meningioma`, `pituitario`, `no_tumor`) |
| `images` | imagen por SHA-256 (deduplicación), solo metadatos técnicos |
| `predictions` | predicción: imagen + modelo + clase + confianza + Grad-CAM |
| `prediction_scores` | las cuatro probabilidades de cada predicción |
| `prediction_feedback` | revisión humana del resultado (human-in-the-loop) |
| `auth_sessions` | sesiones con refresh token (hash, expiración, revocación) |

El diagrama está en `docs/paper_laccei/figuras/figura-01-modelo-datos.png` y su
fuente versionable en `docs/paper_laccei/figuras/modelo-datos.mmd`.

## Puesta en marcha

### 1. Modelo (Python 3.12)

En Windows, desde la raíz del repositorio, sigue la guía de instalación ML en
[`docs/ml-training-handoff.md`](docs/ml-training-handoff.md). Crea el entorno
`.venv` en la raíz y usa siempre su `python.exe` para instalar dependencias y
ejecutar los scripts. La guía incluye comandos PowerShell para CUDA 13.0 y CPU.

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install --upgrade pip
```

### 2. Backend

```bash
cd backend
python3.12 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
cp ../.env.example .env
uvicorn app.main:app --reload
```

La inferencia es **real**: instala `torch` + `torchvision` (vienen en
`backend/requirements.txt`; usa la variante CPU/CUDA del índice oficial de
PyTorch) y coloca el `best.pt` del modelo elegido en la ruta de `MODEL_PATH`.
En producción define además un `JWT_SECRET` propio.

### 3. Frontend

```bash
cd frontend
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

`10.0.2.2` es el alias del host desde el emulador de Android. En iOS Simulator
usar `http://localhost:8000/api/v1`; en dispositivo físico, la IP local de la
máquina. En **Chrome/Web**:

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000/api/v1
```

El CORS del backend ya permite `http://localhost:*` para el desarrollo web.

## Modo offline

La app funciona sin conexión con **el mismo modelo del backend**. El `best.pt`
activo se exporta a ONNX y se empaqueta como asset:

```bash
# Requiere onnx + onnxscript en el venv del backend
backend/.venv/bin/python ml/export_mobile_onnx.py --model mobilenetv3 --verify
# -> frontend/assets/models/model.onnx (unico archivo, ~16 MB)
```

> El script rebaja la IR de ONNX a v9 y usa un opset compatible con el runtime
> Android del APK. Sin ese ajuste, el modo offline falla con
> `Unsupported model IR version: 10`.

Comportamiento sin red:

- **Predicción:** inferencia local (ONNX Runtime) con el mismo preprocesamiento
  (224x224, normalización ImageNet) y las mismas 4 clases de
  `ml/configs/labels.json`. El Grad-CAM no se genera offline.
- **Historial:** muestra la caché de `GET /history` más las predicciones
  pendientes, marcadas como «Pendiente de sincronizar».
- **Registro y login:** se resuelven contra el almacén local (contraseña
  cifrada en base64 solo para poder replicar el alta; es una demo académica).
- **Sincronización:** al recuperar la conexión se registran las cuentas
  pendientes, se envían los feedbacks en cola y se reenvían las imágenes
  pendientes a `POST /predict`; el backend vuelve a inferir y guarda el
  registro definitivo.

Prueba manual: activa el modo avión, clasifica una imagen (usa el banner «Sin
conexión · modelo local ONNX»), revisa el historial y desactiva el modo avión
para ver la sincronización.

## Generar el APK

Requisitos: Flutter 3.41.6, Java 17 y Android SDK.

```bash
cd frontend
flutter pub get
flutter analyze
flutter test

# Universal (un solo archivo para cualquier dispositivo)
flutter build apk --release \
  --dart-define=API_BASE_URL=https://brain-tumor-classification-33z3.onrender.com/api/v1 \
  --dart-define=APP_VERSION=1.1.0 \
  --dart-define=APP_BUILD=2

# Variantes por ABI (instalación más liviana)
flutter build apk --release --split-per-abi \
  --dart-define=API_BASE_URL=https://brain-tumor-classification-33z3.onrender.com/api/v1 \
  --dart-define=APP_VERSION=1.1.0 \
  --dart-define=APP_BUILD=2
```

Salida en `frontend/build/app/outputs/flutter-apk/`:
`app-release.apk` (universal) y `app-arm64-v8a-release.apk` (recomendado para
dispositivos modernos). Para apuntar a otro backend, cambia `API_BASE_URL`.

La firma release usa `frontend/android/key.properties` + su keystore local si
existen (ambos ignorados por Git). Sin ellos, el build cae a firma debug para
no bloquear la demo. Para CI, configura los secretos
`ANDROID_KEYSTORE_BASE64`, `ANDROID_STORE_PASSWORD`,
`ANDROID_KEY_PASSWORD` y `ANDROID_KEY_ALIAS`; el workflow los decodifica antes
de compilar. El runbook completo está en
[`docs/despliegue-final.md`](docs/despliegue-final.md).

## Descargar el APK oficial

Cada versión se publica automáticamente como **GitHub Release** al empujar un
tag. El enlace fijo para la última versión es:

```
https://github.com/sonedxe/brain-tumor-classification/releases/latest
```

Publicar una versión nueva:

```bash
git tag v1.0.1
git push origin v1.0.1
```

El workflow `.github/workflows/android-release.yml` corre análisis y pruebas,
compila el APK universal y las variantes por ABI, y adjunta los binarios y
`SHA256SUMS.txt` al release. La URL del backend se toma de la variable de
repositorio `API_BASE_URL` (Settings → Variables → Actions) o, si no existe, del
valor por defecto de Render.

> La firma es de desarrollo (demo académica). No es apta para Google Play y
> puede requerir desinstalar una compilación anterior antes de instalar.

## Documentación

- `docs/informe-universitario.md` — informe universitario completo del proyecto.
- `docs/viabilidad-comercial.md` — evaluación honesta: carga de enfermedad vs. mercado realista (hoy: educación/investigación; clínico: no viable sin validación ni registro), por qué beneficios/ROI no son estimables hoy y qué exigiría una institución real.
- `docs/indice-evidencias.md` — índice de evidencias por criterio de rúbrica para Google Drive y plataforma educativa, con checklist de cierre.
- `docs/presentacion/preguntas-frecuentes.md` — banco de preguntas del examen oral con respuestas verificadas (métricas y conteos únicos).
- `docs/presentacion/diapositivas.md` — estructura de la sustentación (12 láminas) y qué mostrar en cada una.
- `docs/arquitectura-cloud.md` / `docs/pruebas-software.md` — informes formales de arquitectura cloud y de pruebas (con PDF en la misma carpeta).
- `docs/scrum/` — aplicación de Scrum: roles, ceremonias, product backlog,
  historial de sprints y Definition of Done.
- `docs/diseno-pantallas.md` — las pantallas consolidadas (Analizar, Historial,
  Panel, Info, Cuenta y el detalle) y su correspondencia con MVVM.
- `docs/paper_laccei/avance-paper.md` — avance del artículo científico (LACCEI).
- `docs/ml-training-handoff.md` — guía para entrenar los cinco modelos.
- `docs/notas-correccion-paper.md` — desviaciones entre el repositorio y el
  manuscripto, y qué línea del paper corresponde a cada una.
- `docs/tabla-comparativa.md` — formato de la tabla de resultados del OE2.
- `docs/mejora-capa-seguridad-clinica.md` — capa de seguridad clínica (triaje
  por confianza y margen), su justificación, alineación con los ODS y guion de
  demostración.
- `docs/flujograma.md` — fases del proyecto y su correspondencia con los
  objetivos específicos.
- `docs/paper_laccei/figuras/` — figuras del artículo (modelo de datos,
  endpoints y pantallas móviles) con su procedencia y cómo regenerarlas.

## Estado actual (nivel de madurez)

- **Frontend (MVVM):** capas `models`, `repositories`, `services`, `viewmodels`
  y `views`; cuatro pantallas consolidadas y consumo de `predict`, `history` y
  `auth` desde Flutter. El único punto que conoce la URL es `ApiService`, y la
  sesión se persiste con `SessionStore` (`SharedPreferences`).
- **Backend:** contrato estable (`predict`, `history`, `health`, `models`,
  `classes`, `stats`, `auth`) con inferencia real (carga de `best.pt` +
  Grad-CAM), autenticación JWT con sesiones revocables y un modelo de datos de
  ocho tablas (ver «Modelo de datos»). La respuesta de `predict` incluye una
  **capa de seguridad clínica** (triaje por confianza y margen top-1/top-2) que
  marca el resultado como no concluyente y recomienda derivación cuando
  corresponde. Los pesos se colocan en `MODEL_PATH`; sin ellos el arranque
  falla con un mensaje claro.
- **ML:** el pipeline comparativo está listo y los cinco modelos están
  entrenados y evaluados (`ml/evaluation/reports/`). Los `best.pt` ya se
  integraron localmente (excluidos de Git por tamaño) y el backend ejecuta la
  inferencia real y el Grad-CAM sin cambiar el contrato HTTP.
