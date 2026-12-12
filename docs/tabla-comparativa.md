# Tabla comparativa (OE2)

Resultados de test de las cinco arquitecturas sobre el split `Testing`
(1.600 imagenes, aislado de la seleccion de checkpoints). Esta tabla, el
informe universitario, el paper y el catalogo `GET /models` usan **una sola
fuente**: la corrida final de checkpoints
`ml/evaluation/reports/runs/20261024T093636Z-429ce5c1/comparison.json`,
regenerada con `ml/evaluation/fill_table.py`. Las metricas extraidas de los
notebooks (`ml/evaluation/reports/comparison.json`, corrida historica con
exactitudes de 82,56 %-87,56 %) quedan solo como antecedente en
`*_notebook_metrics.json` y **ya no se citan** en ningun documento.

## Tabla principal

<!-- BEGIN:principal -->
| Modelo | Params (M) | Tamano (MB) | Exactitud test | Macro F1 test | Recall tumor | ROC-AUC OVR | ms/imagen | Apto movil |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| MobileNetV3 | 4.21 | 16.25 | 90.13 % | 89.91 % | 86.92 % | 0.9759 | 0.21 | **Alta (desplegado)** |
| EfficientNetB0 | 4.01 | 15.59 | 91.06 % | 90.80 % | 88.17 % | 0.9802 | 0.37 | Alta (alternativa) |
| ShuffleNetV2 | 1.26 | 4.96 | 85.69 % | 85.41 % | 81.17 % | 0.9647 | 0.10 | Alta (liviano) |
| DenseNet121 | 6.96 | 27.12 | 88.25 % | 88.02 % | 84.58 % | 0.9705 | 0.97 | Media |
| **ResNet18 (ref.)** | 11.18 | 42.72 | 86.31 % | 86.03 % | 81.92 % | 0.9633 | 0.24 | Baja |
<!-- END:principal -->

## Matrices de confusion

Una por modelo, generadas en `ml/evaluation/reports/`. Orden de las clases
segun `ml/configs/labels.json`:

```
                 pred: glioma  meningioma  pituitario  no_tumor
real: glioma
     meningioma
     pituitario
     no_tumor
```

## Seleccion del checkpoint por validacion

La seleccion del checkpoint usa exclusivamente `val_accuracy`. Test se conserva
aislado y se evalua una vez terminada la seleccion.

<!-- BEGIN:checkpoint -->
| Modelo | Mejor val_accuracy | Epoca |
| --- | --- | --- |
| MobileNetV3 | 93.75 % | 91 |
| EfficientNetB0 | 94.55 % | 100 |
| ShuffleNetV2 | 90.98 % | 98 |
| DenseNet121 | 91.79 % | 93 |
| ResNet18 | 90.98 % | 77 |
<!-- END:checkpoint -->

## Interpretabilidad

<!-- BEGIN:interpretabilidad -->
| Modelo | Grad-CAM generado | Zona de activacion coherente con la lesion |
| --- | --- | --- |
| MobileNetV3 | Si (backend + captura de demo) | Revision cualitativa en demo |
| EfficientNetB0 | Si (servicio Grad-CAM) | Sin medicion formal |
| ShuffleNetV2 | Si (servicio Grad-CAM) | Sin medicion formal |
| DenseNet121 | Si (servicio Grad-CAM) | Sin medicion formal |
| ResNet18 | Si (servicio Grad-CAM) | Sin medicion formal |
<!-- END:interpretabilidad -->

El mapa se genera en `backend/app/services/gradcam.py` (y en
`ml/evaluation/gradcam.py` para evaluacion), con la capa objetivo por
arquitectura. La coherencia zona/lesion solo se reviso cualitativamente en la
demo del modelo desplegado; no existe una medicion formal de esa coherencia.

## Criterio de seleccion

El modelo elegido debe ponderarse en este orden:

1. **Exactitud y Macro F1** en el test independiente, junto con la mejor exactitud de validacion.
2. **Recall de la clase tumoral**: en un apoyo diagnostico, el falso negativo
   es mas grave que el falso positivo.
3. **Tiempo de inferencia por imagen** medido en el mismo hardware que se
   documentara en la app.
4. **Tamano del modelo** y facilidad de exportacion a ONNX para la version
   on-device actual (TFLite queda como opcion futura, script ya disponible).
5. **Calidad del mapa de calor** de Grad-CAM, valorada sobre un conjunto fijo
   de imagenes de prueba.

**Decision final (OE2).** EfficientNetB0 obtiene la mejor exactitud de test
(91,06 %), macro F1 (90,80 %) y recall tumoral (88,17 %). Se despliega
**MobileNetV3 (90,13 % / 89,91 % / 86,92 %)** porque, con metricas casi
equivalentes, registra la menor latencia medida entre los modelos de alta
exactitud (0,21 vs. 0,37 ms/imagen en la GPU de evaluacion), es una
arquitectura disenada para movil y su exportacion a ONNX (IR 9) ya esta
verificada en emulador con el APK 1.1.0. ShuffleNetV2 es el mas liviano y
rapido (4,96 MB, 0,10 ms/imagen), pero su recall tumoral (81,17 %) implica
mas falsos negativos, el error mas grave en este apoyo; DenseNet121 se
descarta por tamano (27,12 MB) y latencia (0,97 ms/imagen). EfficientNetB0
queda registrada como alternativa si el despliegue dispone de memoria y se
reexporta/verifica su ONNX movil. Los `ms/imagen` corresponden a la GPU de
evaluacion, no a un telefono: sirven para comparar arquitecturas entre si.
