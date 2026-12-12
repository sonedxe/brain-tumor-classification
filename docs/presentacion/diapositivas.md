# Diapositivas de sustentación (guion visual)

12 diapositivas en ~12 minutos + demo. Cada una indica qué mostrar en pantalla;
el texto hablado sale del guion-demo y del FAQ. Sin animaciones: fondo limpio,
una idea por lámina, capturas reales de `docs/presentacion/capturas/`.

| # | Título | Qué mostrar en pantalla | Idea en 20 segundos |
| --- | --- | --- | --- |
| 1 | Portada | Escudo UNMSM, título, Grupo 3, docente, “herramienta académica de apoyo, no dispositivo médico” | Qué es y qué no es |
| 2 | El problema (y nuestro alcance) | 1.616 casos nuevos/año (GLOBOCAN 2024, Perú) vs. 495 radiólogos, mayoría en Lima | La carga es real; esta app **no** la resuelve clínicamente (sin validación ni registro) |
| 3 | La solución | Diagrama app → API → modelo + ONNX offline (README/informe §8.1) | Clasifica 4 clases con explicación, online y sin red |
| 4 | Comparación de modelos (OE1/OE2) | Tabla única: EfficientNetB0 91,06 %, MobileNetV3 90,13 % desplegado, ShuffleNetV2 85,69 % | Por qué MobileNetV3: latencia 0,21 vs. 0,37 ms y ONNX verificado |
| 5 | Interpretabilidad | Comparador MRI vs. Grad-CAM (`02-resultado-gradcam.png`) + 4 capturas por clase | Qué miró el modelo; no es certeza clínica |
| 6 | Compuerta de confianza | Tarjeta de triaje + ruta de derivación (confianza < 0,70 o margen < 0,10 ⇒ no concluyente) | Salvaguarda del prototipo, **no** un triaje clínico validado |
| 7 | App Flutter MVVM | Capturas Analizar/Historial/Panel + regla “ninguna vista hace HTTP” | Arquitectura testeable por capas |
| 8 | Demo en vivo | Flujo del guion-demo (5–7 min) con imágenes de prueba verificadas | Online con Grad-CAM, historial/PDF, offline con modo avión |
| 9 | Calidad | 71 pruebas backend (93 %) + 54 frontend (56,8 %) + `analyze` limpio; falta E2E móvil/carga | Lo probado y lo que falta, sin inflar |
| 10 | Scrum | Backlog MoSCoW + sprints S0–S8 + mock histórico hoy eliminado | Paralelismo sin bloquearse por el modelo |
| 11 | Mercado y viabilidad (honesto) | Hoy: educación/investigación sin pacientes. Clínico: ninguna institución debería aceptarla aún; ROI no estimable sin inventar cifras | Lo viable es el prototipo; el producto clínico exigiría DICOM, validación, DIGEMID e integración (§5 viabilidad) |
| 12 | Cierre y limitaciones | Lo que no es: sin validación clínica, sin registro DIGEMID, dataset Kaggle no DICOM, glioma difícil | Siguiente paso: piloto retrospectivo con radiólogos |

**Anexo (si preguntan):** portada con el índice de evidencias
(`docs/indice-evidencias.md`), informe de pruebas §8 (riesgos) y arquitectura
cloud (propuesta de piloto vs. Render actual).
