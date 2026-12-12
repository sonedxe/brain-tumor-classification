# Banco de preguntas para el examen oral

Respuestas cortas y verificables para ensayar. Regla de oro: **una sola
verdad** — métricas de la corrida final de checkpoints
(`runs/20261024T093636Z-.../comparison.json`), 71 pruebas backend y 54
frontend. Cada integrante debe poder responder **cualquier** pregunta, no solo
las de su capa.

## Problema y solución

**1. ¿Qué problema real resuelven?**
Con honestidad: ninguno clínico hoy. La carga es real (1.616 casos nuevos de
cáncer de cerebro/SNC al año en el Perú, GLOBOCAN 2024; ~495 radiólogos,
MINSA), pero esta app no puede dar una segunda lectura ni un tamizaje: es un
simulador educativo y prototipo de investigación que demuestra el pipeline
completo (CNN + Grad-CAM + API + app) sobre un dataset público. Decir que
resuelve el déficit de radiólogos sería falso.

**2. ¿Quién lo usaría realmente? ¿Quién pagaría?**
Hoy, nadie como herramienta clínica: ninguna institución debería aceptar
esto para pacientes sin validación clínica, DICOM, registro DIGEMID e
integración al flujo asistencial. El uso realista actual es docencia e
investigación sin pacientes (universidades, laboratorios), donde no hay un
comprador clínico. Un mercado clínico solo existiría tras cumplir esa ruta
completa (viabilidad §5).

**3. ¿Cuál es el retorno de la inversión?**
No es estimable hoy, y presentarlo con números sería inventarlo: no hay
comprador legítimo sin registro sanitario; el radiólogo debe leer el estudio
completo de todos modos (revisar la app puede sumar tiempo, no ahorrarlo);
y el costo dominante sería la validación/cumplimiento, no la nube. Retiramos
el cálculo anterior de “punto de equilibrio” basado en minutos y precios
supuestos. Retorno solo podría medirse tras un piloto de investigación con
tiempos reales (`docs/viabilidad-comercial.md` §4).

**4. ¿Por qué no es un dispositivo médico si apoya un diagnóstico?**
Porque el uso declarado es académico/de apoyo con disclaimer permanente y
human-in-the-loop. Si mañana se buscara uso clínico diagnóstico, entraría a
la ruta SaMD/dispositivos médicos ante DIGEMID (clasificación por riesgo y
registro sanitario, Ley 29459 / D.S. 003-2020-SA). No fingimos esa ruta.

## Modelo de IA

**5. ¿Qué modelo ganó? ¿Por qué despliegan MobileNetV3 si no ganó?**
EfficientNetB0 ganó en exactitud de test (91,06 %). Desplegamos MobileNetV3
(90,13 %) porque tiene menor latencia medida (0,21 vs. 0,37 ms/imagen en la
GPU de evaluación), está diseñado para móvil y su ONNX (IR 9) ya está
verificado en emulador en el APK 1.1.0. EfficientNetB0 queda como alternativa
documentada. Criterio en `docs/tabla-comparativa.md` (OE2).

**6. Antes los informes decían DenseNet121 87,56 %. ¿Cuál es la verdad?**
Esa era la corrida histórica extraída de los notebooks. Al re-evaluar los
checkpoints finales con el manifiesto fijo se obtuvo la corrida oficial
actual (85,69 %–91,06 %), que es la **única** que citan ahora el informe, el
paper, la tabla y la API (`GET /models`). Las cifras viejas quedan solo como
antecedente en `*_notebook_metrics.json`.

**7. ¿Por qué no ShuffleNetV2, si es el más liviano y rápido?**
Porque su *recall* tumoral es 81,17 % frente a 86,92 % de MobileNetV3: más
falsos negativos. En apoyo diagnóstico, un falso negativo (decir “sin tumor”
habiendo tumor) pesa más que ahorrar 0,11 ms/imagen o 11 MB.

**8. ¿Cómo evitaron la fuga de datos entre train y test?**
Solo `Training/` se divide 80/20 (train/validación, seed 42); `Testing/`
(1.600 imágenes, 400/clase) permanece aislado y nunca selecciona checkpoints:
el checkpoint se elige por `val_accuracy` y test se evalúa una sola vez.
Manifiesto con fingerprint en `ml/data/processed/splits.json`.

**9. Glioma es la clase más difícil. ¿Qué hacen con eso?**
Recall por clase de glioma: 0,71–0,75 en todos los modelos; meningioma y
pituitario rinden mejor, `no_tumor` ≥ 0,99. Por eso el *recall tumoral*
agregado (86,92 % en el modelo desplegado) está dominado por glioma y por eso
existe la capa de seguridad clínica: si confianza < 0,70 o margen < 0,10, el
resultado se marca **no concluyente** y se deriva, no se fuerza una clase.

**10. ¿Qué prueba realmente Grad-CAM?**
Muestra qué zonas activaron más la clase elegida (gradientes respecto de la
última capa convolucional, capa objetivo por arquitectura). No prueba dónde
está el tumor con certeza clínica: la coherencia zona/lesión solo se revisó
cualitativamente en la demo y lo declaramos como limitación.

## Backend, móvil y seguridad

**11. ¿Cómo funciona la capa de seguridad clínica?**
`assess()`: confianza ≥ 0,70 **y** margen top-1/top-2 ≥ 0,10 para ser
concluyente; si es tumor y confianza ≥ 0,90 → riesgo alto, tumor con menos
confianza → medio, sin tumor concluyente → bajo; si no cumple, no concluyente
y derivación. Está duplicada en backend y móvil para que online/offline
coincidan, y se prueba en ambos (`test_clinical_safety.py`,
`clinical_safety_test.dart`).

**12. ¿Online y offline dan lo mismo?**
Es el mismo modelo: el `best.pt` activo se exporta a ONNX (IR 9, opset
compatible con el runtime Android; sin ese ajuste fallaba con “Unsupported
model IR version: 10”) con idéntico preprocesamiento (224×224, normalización
ImageNet, mismas 4 clases de `labels.json`). Offline no hay Grad-CAM ni PDF
del servidor; al reconectar, el backend re-infiere y guarda el registro
definitivo.

**13. ¿Qué pasa con la privacidad del paciente?**
No se guarda la imagen original ni datos identificables ni metadatos DICOM:
solo el hash SHA-256 (deduplicación) y metadatos técnicos de la predicción.
La cuenta es opcional, con JWT y refresh token rotativo/revocable (logout
revoca en backend, verificado en CP-036/037).

**14. ¿Por qué MVVM y qué rompieron una vez?**
Para testear la lógica sin UI y concentrar la red en un solo punto
(`ApiService`). El historial violaba MVVM (la vista hacia HTTP): se creó
`HistoryViewModel` + repositorio y quedó fijado con pruebas
(`docs/informe-universitario.md` §10, `docs/diseno-pantallas.md`).

**15. ¿Cuántas pruebas tienen y qué falta?**
71 backend (cobertura 93 %) y 62 frontend (60,8 %), `flutter analyze` limpio,
más 1 E2E de backend (registro → predicción → historial → PDF → feedback →
stats) en `test_e2e_flujo.py`. Falta, y lo declaramos: E2E móvil
automatizado, prueba de carga y auditoría formal de seguridad
(`docs/pruebas-software.md` §8).

## Scrum, despliegue y equipo

**16. ¿Cómo trabajaron con Scrum si dependían del modelo?**
Sprints semanales con Product Backlog MoSCoW (US-01…US-17) y Definition of
Done común. En S4–S7 la inferencia fue un mock temporal para que la app
avanzara en paralelo; hoy está eliminado y el backend exige el `best.pt`
real y falla en voz alta si falta. Historial en `docs/scrum/sprints.md`.

**17. ¿Cómo sé que la demo en vivo es la misma versión que el código?**
La app abre **Info → Diagnóstico del despliegue** y consulta
`GET /api/v1/health`: versión 1.1.0, commit, modelo `mobilenetv3-v1`, BD y
uptime; los mismos datos viajan en `X-App-Version`/`X-Git-Commit`. El plan
free de Render duerme (~30 s al despertar); Plan B: capturas + modo avión
ONNX del guion.

**18. ¿Y el minijuego Aprender? ¿Por qué precalculado?**
Es el enfoque educacional: el estudiante mira una MRI de práctica, elige una
de las 4 categorías con su propio ojo y solo después revela la IA. Trae 12
casos (3 por clase, del split Testing) con predicción y Grad-CAM ya
calculados y empaquetados (`prepare_game_demo.py`), porque computar en
caliente durante la exposición es inviable (cold start + inferencia). La IA
acierta 11/12 en esos casos —el caso 06 (meningioma que la IA dijo
“sin tumor”) se mantiene a propósito para enseñar que también puede fallar.
Las fichas de las 4 clases son chips: un toque abre un modal, sin ocupar
media pantalla.

**19. ¿Qué pasa cuando Render está dormido? ¿Se cuelga la app?**
No. Antes de clasificar hay un probe de salud de 4 s: si el servidor no
responde (arranque en frío del plan gratuito), se clasifica al instante con
el ONNX local, la pantalla lo dice honestamente (“el servidor tarda en
despertar… se sincronizará solo”) y el banner global refleja el estado. La
sincronización reintenta en segundo plano cada 30 s con probe corto solo si
hay cola pendiente, así que al despertar el servidor todo se sube sin que el
usuario espere nada. El diagnóstico del despliegue también corta a los 8 s
con el mismo mensaje. La cola vive en el teléfono (SQLite local), así que un
reinicio del servidor no pierde el trabajo del estudiante.

**20. ¿Qué hizo cada integrante?**
Preparar antes del examen 2 minutos por capa: (a) datos/entrenamiento y
selección OE2, (b) API/seguridad clínica/PDF y sesiones, (c) app MVVM,
offline/sincronización y UX. El repositorio atribuye los commits; en el oral
cada uno defiende también las otras dos capas con este banco.
