# Avance del artículo científico (formato LACCEI)

> Estado: **borrador v0.3 para sustentación**. Secciones I–VI desarrolladas. Los
> resultados provienen de la corrida final de checkpoints
> (`ml/evaluation/reports/runs/20261024T093636Z-429ce5c1/comparison.json`).

## Clasificación de tumores cerebrales en imágenes de resonancia magnética
## mediante CNN ligeras y Grad-CAM

**Autores.** Edson Gutierrez · Leonardo Panta · Giacomo Madrid — Universidad Nacional Mayor de San Marcos (Grupo 3).
**Área temática.** Ingeniería de software, inteligencia artificial aplicada a la salud.

### Resumen

Se propone un aplicativo móvil que apoya la clasificación multiclase de tumores
cerebrales (glioma, meningioma, tumor pituitario y ausencia de tumor) en
imágenes de resonancia magnética. Se comparan cuatro arquitecturas CNN ligeras
(MobileNetV3, EfficientNetB0, ShuffleNetV2 y DenseNet121) contra ResNet18 como
referencia, todas por *transfer learning* con pesos ImageNet y bajo un mismo
protocolo. La interpretabilidad se aborda con Grad-CAM y el despliegue con una
API REST consumida por una app Flutter con arquitectura MVVM. Los resultados
cuantitativos se incorporan en la versión final del manuscrito.

**Palabras clave.** tumores cerebrales, aprendizaje profundo, CNN, Grad-CAM,
aplicación móvil.

### Abstract

We propose a mobile application that supports multiclass classification of
brain tumors (glioma, meningioma, pituitary tumor, and no tumor) in MRI
images. Four lightweight CNN architectures (MobileNetV3, EfficientNetB0,
ShuffleNetV2, and DenseNet121) are compared against ResNet18 as a baseline,
all by transfer learning with ImageNet weights under a single protocol.
Interpretability uses Grad-CAM, and deployment uses a REST API consumed by a
Flutter app with MVVM architecture. On the held-out test split (1,600 images),
EfficientNetB0 reaches 91.06% accuracy and the deployed MobileNetV3 reaches
90.13% with lower measured latency.

**Keywords.** brain tumors, deep learning, CNN, Grad-CAM, mobile application.

## I. Introducción

Los tumores cerebrales primarios son una causa relevante de mortalidad y su
diagnóstico depende de la lectura de imágenes de resonancia magnética (MRI) por
un radiólogo. La escasez de especialistas en zonas con recursos limitados
motiva herramientas de apoyo al diagnóstico que prioricen la accesibilidad.

Este trabajo estudia si **arquitecturas CNN ligeras** pueden clasificar MRI de
cerebro con exactitud competitiva y costo de inferencia apto para un
dispositivo móvil, y si su decisión es **explicable** mediante mapas de calor.
El objetivo no es reemplazar al radiólogo sino ofrecer un apoyo educativo con
un aviso explícito de uso responsable.

**Objetivos específicos:**

- **OE1.** Identificar y evaluar arquitecturas CNN ligeras para la
  clasificación multiclase.
- **OE2.** Seleccionar la más adecuada según exactitud, tiempo de inferencia e
  interpretabilidad.
- **OE3.** Integrarla en un aplicativo móvil mediante comunicación
  cliente-servidor.
- **OE4.** Validar el rendimiento en un conjunto de prueba independiente y
  compararlo con el estado del arte.

## II. Trabajo relacionado

La revisión bibliográfica se registra en `docs/literatura/` y comprende los
trabajos [11]–[24] del manuscrito base. Los enfoques revisados usan
`ImageDataGenerator` (Keras/TensorFlow) como capa de aumento de datos; este
trabajo se aparta de esa elección por una razón de cobertura de modelos (ver
§III.C y `docs/notas-correccion-paper.md` §1).

## III. Metodología

### A. Dataset

Se usa el *Brain Tumor MRI Dataset* de Kaggle (Nickparvar): 5.600 imágenes de
entrenamiento + 1.600 de prueba, con cuatro clases nativas. Las subcategorías
de glioma se colapsan a `glioma`, de modo que las etiquetas coinciden con
`ml/configs/labels.json`. Solo el conjunto `Training/` se divide, con una
permutación global (`randperm`, `seed=42`), en **80 % entrenamiento / 20 %
validación**; las 1.600 imágenes de `Testing/` se conservan íntegras como
prueba. El manifiesto queda en `ml/data/processed/splits.json` para garantizar
reproducibilidad.

### B. Preprocesamiento y aumento de datos

Las imágenes se redimensionan a **224×224** y se convierten a RGB. Las cinco
arquitecturas comparten la **normalización de ImageNet**
(`mean=[0.485,0.456,0.406]`, `std=[0.229,0.224,0.225]`), declarada en
`ml/configs/<modelo>.yaml`. El tensor de entrada de PyTorch es `3×224×224`. El
aumento de datos usa `torchvision.transforms`: *flip* horizontal (`p=0.5`) y
rotación de hasta 10°; validación y prueba usan solo *resize*, *tensor* y la
misma normalización.

### C. Arquitecturas y protocolo de entrenamiento

Cinco modelos, todos provistos por **torchvision** con pesos ImageNet y la
misma cabeza lineal de 4 clases:

| Modelo | Arquitectura torchvision | Capa objetivo Grad-CAM |
| --- | --- | --- |
| MobileNetV3 | `mobilenet_v3_large` | `features[-1]` |
| EfficientNetB0 | `efficientnet_b0` | `features[-1]` |
| ShuffleNetV2 | `shufflenet_v2_x1_0` | `conv5` |
| DenseNet121 | `densenet121` | `features.denseblock4` |
| ResNet18 (ref.) | `resnet18` | `layer4[-1]` |

Protocolo común (`ml/training/train.py`): *transfer learning* con el
*backbone* congelado durante todo el entrenamiento —solo se optimiza la capa
de salida nueva—, optimizador **Adam** (`lr=1e-3`), `CrossEntropyLoss`, batch
64, hasta **100 épocas**, `seed=42`. La época se selecciona por *accuracy* de
validación. Se usó torchvision de forma uniforme porque provee las cinco
arquitecturas con pesos ImageNet equivalentes.

### D. Validación y métricas

Validación *holdout* **80/20** sobre `Training/` (la partición de prueba quedó
aislada). Se reportan: exactitud, macro precisión/recall/F1, F1 ponderado,
*recall* de la clase tumoral, ROC-AUC multiclase (uno-contra-resto), matriz de
confusión, milisegundos por imagen y número de parámetros. La
interpretabilidad se evalúa cualitativamente con Grad-CAM sobre un conjunto
fijo de imágenes de prueba.

### E. Integración móvil

El modelo ganador se expone como servicio REST (FastAPI, contrato JSON) y se
persiste solo el **hash SHA-256** de cada imagen junto a etiqueta, confianza,
versión del modelo y tiempo de inferencia. La app Flutter consume la API con
arquitectura **MVVM** (Model–View–ViewModel) y ofrece cuatro pantallas
consolidadas. La carga del modelo real (pesos torchvision + Grad-CAM) está implementada en el
backend y en funcionamiento con el modelo elegido, sin cambiar el contrato HTTP.
La cuenta es opcional y usa **JWT real** con sesión persistente en el dispositivo.

## IV. Resultados

Los cinco modelos se evaluaron una única vez sobre el conjunto de prueba
(1.600 imágenes) tras seleccionar la época por *accuracy* de validación. La
tabla siguiente resume el desempeño; la fuente completa y las matrices de
confusión están en `docs/tabla-comparativa.md` y `ml/evaluation/reports/`.

| Modelo | Params (M) | Tamaño (MB) | Exactitud | Macro F1 | Recall tumor | ROC-AUC OVR |
| --- | --- | --- | --- | --- | --- | --- |
| EfficientNetB0 | 4.01 | 15.59 | **91.06 %** | **90.80 %** | **88.17 %** | **0.9802** |
| MobileNetV3 | 4.21 | 16.25 | 90.13 % | 89.91 % | 86.92 % | 0.9759 |
| DenseNet121 | 6.96 | 27.12 | 88.25 % | 88.02 % | 84.58 % | 0.9705 |
| ResNet18 (ref.) | 11.18 | 42.72 | 86.31 % | 86.03 % | 81.92 % | 0.9633 |
| ShuffleNetV2 | 1.26 | 4.96 | 85.69 % | 85.41 % | 81.17 % | 0.9647 |

Fuente: corrida final de checkpoints
(`ml/evaluation/reports/runs/20261024T093636Z-429ce5c1/comparison.json`),
única fuente oficial de métricas del manuscrito, el informe y la API.

Observaciones:

- Las cuatro CNN ligeras superan a la referencia ResNet18 en exactitud y macro
  F1, con menos parámetros y menor tamaño de checkpoint.
- **Glioma es la clase más difícil** para todos los modelos (recall por clase
  0,71–0,75); *no tumor* es la más fácil (recall ≥ 0,99). El *recall* tumoral
  agregado está dominado por la detección de glioma.
- El Grad-CAM (`ml/evaluation/gradcam.py` y `backend/app/services/gradcam.py`)
  genera mapas por arquitectura; la validación cualitativa de coherencia con la
  lesión queda como revisión manual sobre un conjunto fijo de imágenes.

## V. Discusión

**Selección del modelo.** EfficientNetB0 obtiene las mejores métricas brutas
(exactitud 91,06 %, macro F1 90,80 %, *recall* tumoral 88,17 %). Siguiendo el
criterio declarado —exactitud/F1, *recall* tumoral, tiempo de inferencia,
tamaño, facilidad de exportación a ONNX y calidad del mapa de calor— se
despliega **MobileNetV3** (90,13 % / 89,91 % / 86,92 %): es casi tan exacto como
el líder, registra menor latencia medida (0,21 vs. 0,37 ms/imagen en la GPU de
evaluación), está diseñado explícitamente para dispositivos móviles y su
exportación a ONNX ya fue verificada en emulador con el APK 1.1.0. ShuffleNetV2,
el más liviano (4,96 MB, 0,10 ms/imagen), se descarta por su menor *recall*
tumoral (81,17 %): en un apoyo diagnóstico, el falso negativo pesa más que el
ahorro de cómputo. Los ms/imagen corresponden a la GPU de evaluación y solo
sirven para comparar arquitecturas entre sí.

**Integración.** El backend carga el checkpoint (`best.pt`) y ejecuta la
inferencia real y el Grad-CAM sin cambiar el contrato HTTP. Así, la capa de
modelo y la de software evolucionan de forma independiente.

**Limitaciones.** Los resultados provienen de una única partición de prueba; no
se realizó validación cruzada ni validación clínica con pacientes o radiólogos.
Las métricas corresponden a la corrida final de checkpoints evaluada con el
manifiesto fijo de partición; la coherencia del Grad-CAM solo se revisó de
forma cualitativa en la demo, sin medición formal.

## VI. Conclusiones

1. Se compararon cinco arquitecturas bajo un protocolo homogéneo y reproducible
   (224×224, normalización ImageNet, *transfer learning* con *backbone*
   congelado, Adam, una partición fija con `seed=42`).
2. Las CNN ligeras alcanzan una exactitud competitiva (hasta 91,06 % con
   EfficientNetB0) sin *fine-tuning* del *backbone*; MobileNetV3 (90,13 %) se
   despliega por su equilibrio exactitud/latencia/tamaño y su ONNX verificado
   en dispositivo.
3. La decisión del modelo se interpreta con Grad-CAM por arquitectura, y el
   sistema se integra de extremo a extremo (datos → modelo → API → app).
4. Trabajo futuro: conversión a TFLite para inferencia *on-device*, validación
   cruzada, un conjunto de prueba más amplio y la re-evaluación de los
   *checkpoints* desplegados.

## Referencias

Se mantendrán en el formato de la plantilla LACCEI. La lista base (arquitecturas
y Grad-CAM) está en `docs/literatura/README.md`, junto con las referencias de
contexto usadas en la versión final: IARC/GLOBOCAN 2024 (Perú: 1.616 casos
nuevos de cáncer de cerebro/SNC) y MINSA, Observatorio de Recursos Humanos en
Salud (495 médicos radiólogos). Las notas de corrección entre el paper original
y el repositorio están en `docs/notas-correccion-paper.md`.

## Apéndice A — Correspondencia con el repositorio

| Sección del paper | Artefacto del repositorio |
| --- | --- |
| III.A Dataset | `ml/dataset/`, `docs/ml-training-handoff.md` |
| III.B Preprocesamiento | `ml/dataset/preprocessing.py`, `ml/configs/*.yaml` |
| III.C Arquitecturas | `ml/configs/`, `ml/training/train.py` |
| III.D Validación | `ml/training/train.py`, `ml/evaluation/metrics.py` |
| III.E Integración | `backend/`, `frontend/`, `docs/diseno-pantallas.md` |
| IV Resultados | `docs/tabla-comparativa.md`, `ml/evaluation/reports/` |
