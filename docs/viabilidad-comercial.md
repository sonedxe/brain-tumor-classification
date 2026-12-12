# Viabilidad comercial, mercado y retorno potencial

**Proyecto:** Aplicativo móvil para la clasificación de tumores cerebrales en
imágenes de resonancia magnética (MRI) mediante CNN ligeras, Grad-CAM y una
aplicación móvil Flutter con arquitectura MVVM.

| Campo | Valor |
| --- | --- |
| Versión | 1.0 (cierre) |
| Fecha | Diciembre de 2026 |
| Grupo | Grupo 3 |
| Integrantes | Edson Gutierrez, Leonardo Panta, Giacomo Madrid |
| Docente | David Calderón Vilca |
| Universidad | Universidad Nacional Mayor de San Marcos |

> **Alcance honesto.** Esto es una **herramienta académica de apoyo**: no es un
> dispositivo médico, no tiene clientes ni ventas y no ha sido validada con
> pacientes ni con radiólogos en ejercicio. Todo precio, ahorro o retorno de
> este documento es un **supuesto explícito a validar en un piloto**, no una
> cifra verificada. Aviso permanente en la app: no sustituye al radiólogo.

---

## 1. Problema real, cuantificado

En el Perú, el cáncer de cerebro y sistema nervioso central sigue estimándose
en **1.616 casos nuevos y 1.147 muertes en 2024** (GLOBOCAN 2024; población
34,2 millones; prevalencia a 5 años: 5.545 personas). La detección y
clasificación de estos tumores depende de la lectura de MRI por un radiólogo,
y la oferta de especialistas es escasa y está centralizada: el Observatorio de
Recursos Humanos en Salud del MINSA reporta **495 médicos radiólogos** en el
país, con más de la mitad en Lima; varias regiones no tienen ningún
especialista en diagnóstico por imágenes de apoyo.

Consecuencia práctica: un estudio de MRI cerebral —sospechado o no de tumor—
espera lectura manual porque no hay segunda lectura disponible, y la derivación
a un centro con especialista consume tiempo. La herramienta ataca esa espera
con una **primera clasificación explicable en minutos**, no con un diagnóstico.

*Nota de método:* los 1.616 casos/año son una **cota inferior** de la demanda
de lectura de neuroimagen, no el tamaño total del mercado: todo estudio
neurológico por MRI (con o sin tumor) requiere lectura.

## 2. Mercado objetivo

| | Primario | Secundario |
| --- | --- | --- |
| Cliente (comprador) | Dirección médica/administrativa de **centros de diagnóstico por imágenes, clínicas y hospitales regionales** sin neurorradiólogo de guardia permanente | Universidades y servicios de formación en radiología |
| Usuario directo | Tecnólogo médico en radiología, médico general o radiólogo revisor | Docente/estudiante |
| Dolor que paga | Cola de estudios sin primera lectura; derivaciones para “una segunda opinión” | Falta de casos guiados con explicabilidad paso a paso |
| Momento de uso | Recepción del estudio en el centro, antes de la lectura definitiva | Laboratorio de simulación |

El paciente final **no** es el comprador: el modelo de negocio es
institucional (B2B), la venta es software + despliegue + soporte, nunca
diagnóstico al paciente.

## 3. Propuesta de valor

> **Segunda lectura de apoyo, explicable y disponible sin conexión, a costo
> marginal casi cero, para centros que no tienen radiólogo permanente.**

| Frente a… | Nuestra diferencia verificable hoy |
| --- | --- |
| Lectura manual en espera | Clasificación + probabilidades + PDF trazable en el momento de recibir el estudio |
| Derivar el caso a otro centro | La app prioriza con triaje (alto/medio/bajo/no concluyente) y deriva **solo lo no concluyente** (confianza < 0,70 o margen top-1/top-2 < 0,10) |
| Modelos de investigación “solo notebook” | Producto completo: API real, app MVVM, historial, informe PDF e **inferencia offline ONNX con el mismo modelo** verificado en emulador |
| Caja negra sin explicar | Grad-CAM comparador (original vs. mapa de calor) y aviso explícito de que Grad-CAM muestra qué miró el modelo, no dónde está el tumor con certeza |
| Sistemas CAD integrados a PACS (caros) | Despliegue ligero (Docker + planes gratuitos en demo); el costo crece con el uso, no con una licencia por equipo |

**Utilidad práctica demostrada hoy:** flujo completo carga → inferencia →
Grad-CAM → triaje → historial → PDF, en línea y sin conexión, con 71 pruebas
backend y 54 frontend en verde (`docs/pruebas-software.md`).

## 4. Viabilidad técnica y de costos (hoy)

| Escenario | Costo de infraestructura | Estado |
| --- | --- | --- |
| Demo actual (Render plan gratuito + APK) | **USD 0 recurrente** | Vigente; límites: suspensión por inactividad (~30 s de arranque), SQLite efímero |
| Piloto propuesto (Oracle Cloud Always Free + Neon + R2, o Cloud Run de respaldo) | **USD 0 mientras se respeten cuotas gratuitas** (`docs/arquitectura-cloud.md`) | **Propuesta no contratada**; verificar precios/cuotas vigentes antes de desplegar |
| Producción con SLA | Pago por cómputo/almacenamiento según volumen (fórmula §5) | No cotizado; requiere prueba de carga |

Costos no monetarios ya asumidos en el proyecto: desarrollo con herramientas
de código abierto (Flutter, FastAPI, PyTorch), modelo entrenado con recursos
propios y dataset público Kaggle (CC BY 4.0 para las imágenes de demo).

## 5. Modelo económico: supuestos, punto de equilibrio y retorno

**Sin clientes ni ventas a la fecha.** Lo que sigue es un modelo paramétrico
para la sustentación: cada cifra es un supuesto declarado, listo para ser
reemplazado por datos de un piloto.

### Supuestos de trabajo (a validar)

| Variable | Valor del escenario | Cómo se valida |
| --- | --- | --- |
| Precio de licencia institucional por sede/año | A: S/ 3.600 · B: S/ 12.000 · C: S/ 30.000 (con SLA y soporte) | Entrevistas de disposición a pagar con 5–10 centros |
| Costo de la hora profesional que revisa | S/ 40/h (supuesto) | Planilla del centro piloto |
| Tiempo de revisión ahorrado por estudio | 5 / 10 / 15 min (supuesto) | Medición antes/después con profesionales en el piloto |
| Estudios MRI cerebrales por sede/año | 1.200 / 1.800 / 3.600 (del punto de equilibrio) | Registro del centro piloto |

### Punto de equilibrio (licencia B = S/ 12.000/año)

Ahorro por estudio = (minutos ahorrados ÷ 60) × S/ 40. Estudios/año necesarios
para que el ahorro en tiempo iguale la licencia:

| Tiempo ahorrado por estudio | Ahorro por estudio | Estudios/año que pagan la licencia B |
| --- | --- | --- |
| 5 min | S/ 3,33 | 3.600 |
| 10 min | S/ 6,67 | 1.800 |
| 15 min | S/ 10,00 | 1.200 |

**ROI del comprador** = (beneficio anual − licencia anual) ÷ licencia anual,
donde beneficio = estudios/año × ahorro/estudio + derivaciones evitadas
(costo a medir). Con los supuestos conservadores de arriba, el retorno
monetario directo **solo es positivo en sedes con ≥ 1.200–3.600 estudios/año
según el tiempo real ahorrado**; por eso el primer segmento comercial son
centros de volumen medio/alto fuera de Lima, y el valor no monetario
(priorización de la cola, trazabilidad, formación) sostiene la etapa piloto.

**Retorno del proveedor** (punto de partida): con infraestructura en planes
gratuitos, 1 sede en escenario B (S/ 12.000/año) cubre el costo recurrente y
financia mantenimiento básico; el salto a escenario C exige SLA, respaldo y
pruebas de carga/auditoría de seguridad hoy pendientes
(`docs/pruebas-software.md` §8).

## 6. Barreras y riesgos comerciales

| Barrera | Situación |
| --- | --- |
| Regulatoria | Si se busca uso diagnóstico clínico, el software entra en la ruta de **dispositivos médicos / SaMD ante DIGEMID** (Ley N.° 29459 y D.S. N.° 003-2020-SA: clasificación por riesgo, registro sanitario). Hoy el uso declarado es académico, sin registro |
| Validación clínica | Sin estudio retrospectivo DICOM ni concordancia con radiólogos; el dataset es Kaggle (JPG 224 px), no DICOM de equipos reales |
| Privacidad | Datos de salud sensibles (Ley N.° 29733): por diseño no se almacenan imágenes originales ni datos identificables, solo hash SHA-256 |
| Técnica | Deriva de dominio (equipos/protocolos distintos), clase glioma con recall 0,71–0,75, sin E2E móvil automatizado ni prueba de carga |
| Comercial | Firma de desarrollo no apta para Google Play, planes gratuitos con cuotas cambiantes, disposición a pagar sin validar |

## 7. Ruta de validación comercial (después del examen)

1. **Piloto académico sin pacientes:** medir con profesionales el tiempo de
   revisión con/sin apoyo y la concordancia; entrevistar disposición a pagar.
2. **Piloto retrospectivo institucional:** imágenes DICOM anonimizadas de un
   centro, sin decisión clínica, para medir la generalización por equipo/protocolo.
3. **Piloto controlado** con lectura del radiólogo como referencia y el triaje
   de la app como salvaguarda (lo no concluyente siempre se deriva).
4. Solo con esa evidencia, evaluar registro sanitario y modelo de pago real.

## Fuentes

- IARC, GLOBOCAN 2024 — *Perú fact sheet* (Brain, CNS):  
  https://gco.iarc.who.int/today/en/fact-sheets-populations/604/peru
- MINSA, Observatorio de Recursos Humanos en Salud (495 médicos radiólogos; concentración en Lima), citado por Panamericana TV (2025):  
  https://panamericana.pe/locales/459222-cuatro-regiones-cierran-2025-patologos-lima-concentra-casi-mitad-oncologos
- DIGEMID — Dispositivos médicos y registro sanitario:  
  https://www.digemid.minsa.gob.pe/webDigemid/registro-sanitario/dispositivos-medicos/
- Arquitectura y costos de despliegue propuestos: `docs/arquitectura-cloud.md`
- Evidencia técnica y limitaciones: `docs/pruebas-software.md`
