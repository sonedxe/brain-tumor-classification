# Viabilidad: evaluación honesta (mercado, beneficios y retorno)

**Proyecto:** Aplicativo móvil académico para clasificar imágenes MRI
cerebrales en cuatro clases con CNN ligeras y Grad-CAM, con app Flutter MVVM.

| Campo | Valor |
| --- | --- |
| Versión | 2.0 (corrección de cierre) |
| Fecha | Diciembre de 2026 |
| Grupo | Grupo 3 |
| Integrantes | Edson Gutierrez, Leonardo Panta, Giacomo Madrid |
| Docente | David Calderón Vilca |
| Universidad | Universidad Nacional Mayor de San Marcos |

> **Conclusión por adelantado.** Como producto **clínico** (segunda lectura,
> tamizaje o apoyo diagnóstico en pacientes), esta app **hoy no es viable y
> ninguna institución seria debería aceptarla**: no tiene validación clínica,
> no procesa DICOM, no está calibrada por equipo ni por población, no tiene
> registro sanitario ni responsabilidad legal definida. Lo que sí es viable
> hoy es como **simulador educativo e prototipo de investigación**. Este
> documento corrige versiones anteriores que presentaban un retorno calculado
> sobre supuestos inventados (minutos ahorrados, precios de licencia): esos
> supuestos **se retiran** porque no resistirían la primera pregunta de un
> comprador real.

---

## 1. El problema de salud no es nuestro mercado (todavía)

Que haya **1.616 casos nuevos y 1.147 muertes por cáncer de cerebro/SNC en
el Perú en 2024** (GLOBOCAN 2024) y solo ~495 médicos radiólogos (MINSA, con
concentración en Lima) dimensiona una carga de enfermedad y un déficit de
especialistas. **No** dimensiona demanda de esta app:

- La carga de enfermedad no se convierte en mercado sin un producto que un
  comité clínico y legal pueda aprobar.
- Un falso negativo aquí no es un error de software inocuo: es un retraso
  diagnóstico en un tumor cerebral. El estándar para influir —aunque sea
  poco— en esa decisión es altísimo, y este proyecto no lo cumple ni lo
  pretende en su estado actual.
- Existen en el mundo sistemas CAD regulados y aprobados para apoyo en
  imagen; eso demuestra que la categoría no es imposible, pero también marca
  la distancia: aprobación regulatoria, validación multicéntrica, integración
  a PACS y vigilancia posmercado. Nada de eso existe aquí.

El problema que **esta** app sí ataca hoy es formativo y de demostración
tecnológica: ¿puede un pipeline completo (datos → CNN → API → app →
explicabilidad) construirse y probarse con rigor? Eso ya está demostrado.

## 2. Mercado objetivo realista

| Uso | ¿Quién lo aceptaría hoy? | ¿Pagaría como producto clínico? |
| --- | --- | --- |
| **Simulador educativo** (docencia de ingeniería de software e IA en salud, formación con imágenes de un dataset público) | Universidades, cursos, laboratorios de innovación | No aplica pago clínico; a lo sumo licencias educativas simbólicas, sin evidencia de disposición a pagar |
| **Prototipo de investigación** (benchmark de arquitecturas CNN, interpretabilidad) | Grupos de investigación, comités de ética para estudios *sin* uso en pacientes | No vende un producto: es infraestructura de un estudio |
| **Segunda lectura / apoyo diagnóstico en pacientes** | **Ninguna institución hoy** | **No. Ni debe.** Sin validación clínica, DICOM, registro DIGEMID, integración al flujo PACS/RIS, gestión de riesgo y responsabilidad definida, aceptarlo expondría a la institución y al médico |

Usuario honesto hoy: estudiante/investigador que clasifica imágenes de un
dataset público y estudia el mapa Grad-CAM. Comprador clínico: no existe
mientras no se cumpla el §5.

**Implementado en la v1.2.0 (pantalla Aprender):** un minijuego donde el
estudiante primero identifica la categoría de una de 12 MRI reales de
práctica entre las 4 opciones, recibe feedback inmediato (acierto/error,
puntos, racha y ficha de la clase correcta) y recién después revela el
análisis de la IA —probabilidades por clase y Grad-CAM— **precalculado** al
preparar la demo (`ml/evaluation/prepare_game_demo.py`): sin cómputo en
caliente, sin servidor y sin esperas. Es la única propuesta de uso realista
y responsable de esta app hoy: enseñar a mirar, no delegar el diagnóstico.

## 3. Qué es y qué no es la salida del modelo

- La app **no da una segunda opinión**. Muestra la clase más probable de un
  clasificador entrenado en un dataset Kaggle de JPG de 224 px.
- La llamada “capa de seguridad clínica” es una **compuerta de confianza**
  (si confianza < 0,70 o margen < 0,10 → “no concluyente”): evita mostrar
  una clase marginal como conclusión, pero **no** es un triaje clínico
  validado, no está calibrada en la población real y no sustituye ninguna
  lectura.
- Grad-CAM muestra qué regiones activaron la clase; **no** demuestra que la
  zona corresponda a la lesión (su coherencia solo se revisó
  cualitativamente en la demo).
- La exactitud 90,13 % es sobre el split *Testing* de ese dataset (1.600
  imágenes balanceadas 400/clase, cosa que ningún centro real tiene). No es
  transferible a equipos, protocolos ni prevalencia reales sin revalidar.

## 4. Beneficios económicos y retorno: no estimables hoy (y por qué)

Cualquier ROI que se presente ahora sería falso, por tres motivos:

1. **No hay ahorro de tiempo demostrable.** El radiólogo responsable debe
   leer el estudio completo de todos modos; revisar además la salida de la
   app puede *sumar* tiempo, no restarlo. Suponer “10 minutos ahorrados por
   estudio” sin medirlo con profesionales es inventar el beneficio.
2. **No hay comprador legítimo.** Sin registro sanitario ni validación, no
   existe precio de licencia defendible: una institución no puede presupuestar
   un insumo que su marco legal no le permite usar en pacientes.
3. **El costo dominante no es la nube (USD 0 en la demo).** Es el camino de
   validación y cumplimiento del §5 —estudios, auditorías, calidad de
   software, asesoría legal—, cuyo costo y plazo desconocemos y que ningún
   retorno de licencias educativas cubriría en el corto plazo.

Por eso se retiran las tablas anteriores de “punto de equilibrio”
(licencia × minutos × estudios/año): eran aritmética sobre supuestos, no
evidencia. El retorno potencial **solo** podría estimarse tras un piloto de
investigación (§6) que mida tiempo real *incluyendo* la revisión de la
salida del modelo e incorpore el costo completo de cumplimiento.

Lo que sí puede afirmarse sin inventar: el costo marginal de la demo es
USD 0 recurrente en planes gratuitos, y el valor entregado hasta aquí es
académico (un sistema completo, probado y explicable como objeto de estudio).

## 5. Qué exigiría una institución real antes de aceptar algo así

1. **Datos reales:** ingesta DICOM desde los equipos/PACS, no JPG de Kaggle.
2. **Validación externa:** desempeño por equipo, protocolo, sede y subgrupo;
   calibración y análisis de fallos (en especial glioma, recall 0,71–0,75).
3. **Estudio con lectores:** radiólogos leyendo con y sin asistencia,
   midiendo exactitud, tiempo total y cambios de decisión — no solo
   exactitud del modelo solo.
4. **Calidad y riesgo de software:** ciclo de vida, gestión de riesgo,
   trazabilidad requisito↔prueba y vigilancia (la base de un SaMD).
5. **Marco regulatorio peruano:** clasificación de riesgo y registro sanitario
   de dispositivos médicos ante DIGEMID (Ley N.° 29459; D.S. N.° 003-2020-SA),
   comité de ética si hay pacientes, protección de datos de salud (Ley N.° 29733).
6. **Responsabilidad e integración:** quién responde ante un falso negativo,
   integración al flujo RIS/PACS, soporte, SLA y monitoreo de deriva del modelo.

Hasta cumplir lo anterior, la respuesta honesta a “¿lo usaría un hospital?”
es: **como segunda opinión clínica, no; como prototipo de investigación sin
pacientes, quizá, con aprobación de un comité.**

## 6. Ruta honesta de aquí en adelante

1. **Hoy (declarado):** simulador educativo e prototipo de investigación. La
   sustentación defiende el pipeline y sus límites, no un producto clínico.
2. **Investigación:** validación retrospectiva con DICOM anonimizado de una
   institución, con comité de ética, sin decisión clínica.
3. **Solo si** esa validación es sólida: estudio con lectores y evaluación de
   la ruta regulatoria y su costo real. Recién ahí tendría sentido hablar de
   mercado clínico, beneficios económicos medidos y retorno.

## Fuentes

- IARC, GLOBOCAN 2024 — *Perú fact sheet* (Brain, CNS):  
  https://gco.iarc.who.int/today/en/fact-sheets-populations/604/peru
- MINSA, Observatorio de Recursos Humanos en Salud (495 médicos radiólogos;
  concentración en Lima), citado por Panamericana TV (2025):  
  https://panamericana.pe/locales/459222-cuatro-regiones-cierran-2025-patologos-lima-concentra-casi-mitad-oncologos
- DIGEMID — Dispositivos médicos y registro sanitario:  
  https://www.digemid.minsa.gob.pe/webDigemid/registro-sanitario/dispositivos-medicos/
- Evidencia técnica y limitaciones: `docs/pruebas-software.md`
- Costos de infraestructura de la demo (no del producto clínico):
  `docs/arquitectura-cloud.md`
