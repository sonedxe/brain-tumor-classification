# Guion de demo final · 5–7 minutos

Capturas reales del emulador en [`capturas/`](capturas/). El APK de esta
versión está en `~/Downloads/BrainTumorClassification-1.1.0/`.

## Antes de empezar (2 minutos antes)

1. Abre el backend para despertar Render:
   `https://brain-tumor-classification-33z3.onrender.com/api/v1/health`
2. Abre la app y entra a **Info → Diagnóstico del despliegue → Verificar**.
   Debe mostrar `API v1.1.0`, commit `main`, modelo `mobilenetv3-v1` y base de
   datos conectada.
3. Ten a mano una MRI de prueba en la galería del teléfono.
4. Si el proyector falla, usa las capturas de `docs/presentacion/capturas/`.

## Imágenes de prueba listas (verificadas en emulador)

Carpeta para llevar al teléfono:

```text
~/Downloads/BrainTumorClassification-1.1.0/imagenes-de-prueba/
```

Copia versionada en [`imagenes-de-prueba/`](imagenes-de-prueba/). Las cuatro
fueron probadas en el emulador con el APK final:

| Archivo | Resultado esperado | Confianza |
| --- | --- | --- |
| `01_glioma.jpg` | Glioma | 96.6 % |
| `02_meningioma.jpg` | Meningioma | 98.4 % |
| `03_pituitario.jpg` | Tumor pituitario | 99.7 % |
| `04_sin_tumor.jpg` | Sin tumor | 100.0 % |

Las capturas de esos cuatro resultados están en
[`capturas/06-resultado-glioma.png`](capturas/06-resultado-glioma.png),
`07-resultado-meningioma.png`, `08-resultado-pituitario.png` y
`09-resultado-sin-tumor.png`. Fuente: Brain Tumor MRI Dataset (Nickparvar),
CC BY 4.0; ver el `LEEME-IMAGENES-PRUEBA.txt` de la carpeta.

## Guion

### 1. Apertura (30 s)

> “Presentamos una app móvil en Flutter que clasifica MRI cerebrales en cuatro
> clases con MobileNetV3, Grad-CAM y una capa de seguridad clínica. Es una
> herramienta académica de apoyo, no un dispositivo médico.”

Muestra la pantalla **Analizar**: hero, aviso de seguridad clínica y selector
compacto de Galería/Cámara.

### 2. Verificar el despliegue en vivo (45 s) — diferenciador de ingeniería

Entra a **Info → Diagnóstico del despliegue** y pulsa **Verificar**.

> “La app consulta `/health` y muestra la versión exacta que está sirviendo
> Render: API 1.1.0, commit de `main`, modelo, base de datos y uptime. Así
> demostramos que el APK y el backend son la misma versión.”

Menciona que el health también viaja en las cabeceras `X-App-Version` y
`X-Git-Commit`.

### 3. Análisis y Grad-CAM (2 min) — núcleo del proyecto

1. **Analizar → Galería** y elige la MRI.
2. Pulsa **Clasificar imagen**.
3. Mientras carga: “El primer análisis puede tardar hasta 30 s por el plan free
   de Render; si no hay red, la app usa el mismo modelo en ONNX local.”
4. Al terminar, la app hace scroll al resultado. Señala:
   - etiqueta y confianza;
   - **triaje clínico** (riesgo alto/medio/bajo o no concluyente);
   - **comparador MRI original vs Grad-CAM**: arrastra la línea y explica que
     el rojo/amarillo indica las zonas que más activaron al modelo;
   - probabilidades por clase.
5. Abre **Ver ruta de derivación** y lee los 4 pasos.

> “Grad-CAM no dice ‘dónde está el tumor’ con certeza: dice qué miró el modelo.
> Por eso la app deriva a un especialista.”

### 4. Historial y PDF (1 min)

Entra a **Historial**. Muestra el resumen (análisis, hallazgos, pendientes,
confianza media), la búsqueda/filtros y abre el detalle.

> “El historial es táctil, tiene búsqueda por clase/modelo/fecha y permite
> exportar un informe PDF con el resultado, el triaje y el Grad-CAM.”

Si hay sesión iniciada, exporta el PDF y muestra la hoja de compartir.

### 5. Panel (45 s)

Entra a **Panel**. Muestra KPIs y la dona por clase.

> “El panel se alimenta de `GET /stats/summary`: predicciones, imágenes únicas,
> latencia, confianza media, revisiones humanas y modelos registrados.”

### 6. Modo offline y sincronización (1 min) — si el tiempo lo permite

1. Activa modo avión.
2. Analiza otra imagen: aparece el banner “Sin conexión · modelo local ONNX”.
3. Desactiva modo avión y vuelve a **Historial**.

> “La predicción queda pendiente y se sincroniza al reconectar. El backend
> vuelve a inferir y guarda el registro definitivo.”

### 7. Cierre (30 s)

> “La app cubre el flujo completo: carga, inferencia online/offline,
> interpretabilidad, triaje, historial, PDF, panel y verificación del despliegue.
> Todo está en GitHub, Render y el APK que pueden instalar.”

Recalca el aviso académico y agradece.

## Mapeo rápido con la rúbrica

| Evidencia | Dónde mostrarla |
| --- | --- |
| Comparación de modelos CNN | `docs/tabla-comparativa.md` y `ml/evaluation/reports/comparison.json` |
| Grad-CAM / interpretabilidad | Resultado → comparador MRI/Grad-CAM |
| App Flutter MVVM | `frontend/lib/` y demo de las 5 pestañas |
| API FastAPI + Render | `/docs`, `/health`, `/version` |
| Seguridad clínica | Banner + tarjeta de triaje + ruta de derivación |
| Offline / ONNX | Modo avión + sincronización |
| Pruebas | 71 backend + 62 Flutter, `docs/pruebas-software.md` |
| Despliegue reproducible | `docs/despliegue-final.md`, Dockerfile, workflow APK |
| Mercado, viabilidad y retorno | `docs/viabilidad-comercial.md` (lámina 11) + `docs/presentacion/diapositivas.md` |
| Examen oral (dominio individual) | `docs/presentacion/preguntas-frecuentes.md` (18 preguntas con respuesta verificada) |
| Índice Drive/plataforma | `docs/indice-evidencias.md` |

## Plan B

- **Render dormido o lento:** abre el health antes de la demo; si falla, usa la
  captura `05-diagnostico-deploy.png` y clasifica en modo avión (ONNX local).
  La app ya no se cuelga esperando: probe de 4 s y caída inmediata a local,
  con sincronización automática al despertar el servidor.
- **Sin teléfono útil:** el README de GitHub es la demo completa —galería
  Analizar/Grad-CAM/Historial/Panel y el minijuego Aprender con su Grad-CAM
  precalculado (`10-`, `11-` y `12-aprender-*.png`).
- **Sin proyector:** usa las capturas de `capturas/`.
- **Sin WiFi:** todo el flujo de análisis funciona offline; el panel y el
  historial remoto muestran la caché.
- **El APK no instala:** desinstala la versión anterior (firma distinta) e
  instala `-arm64-v8a.apk`; si persiste, usa `-universal.apk`.
