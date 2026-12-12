# Informe de arquitectura cloud computing

**Proyecto:** Aplicativo móvil para la clasificación de tumores cerebrales en imágenes de resonancia magnética (MRI) mediante CNN ligeras, Grad-CAM y una aplicación móvil Flutter con arquitectura MVVM.

**Documento:** Alternativas de despliegue con planes gratuitos.

| Campo | Valor |
| --- | --- |
| Versión | 1.0 (informe académico, verificado al cierre) |
| Fecha | Diciembre de 2026 |
| Estado | Propuesta para revisión académica |
| Grupo | Grupo 3 |
| Integrantes | Edson Gutierrez, Leonardo Panta, Giacomo Madrid |
| Docente | David Calderón Vilca |
| Universidad | Universidad Nacional Mayor de San Marcos |
| Repositorio | `sonedxe/brain-tumor-classification` |

> **Aviso de uso responsable.** Esta arquitectura corresponde a una herramienta
> académica de apoyo. **No constituye un dispositivo médico ni sustituye el
> criterio de un radiólogo.**

---

# Resumen

Este informe presenta una propuesta sencilla para desplegar en la nube
una aplicación móvil que clasifica tumores cerebrales a partir de
imágenes de resonancia magnética. El sistema utiliza Flutter, una API
desarrollada con FastAPI y un modelo de inteligencia artificial basado
en PyTorch. También cuenta con ONNX Runtime para realizar predicciones
desde el dispositivo cuando no hay conexión.

La propuesta busca mantener los costos mensuales en cero durante el uso
académico. Para ello, se plantea usar una máquina virtual gratuita de
Oracle Cloud como opción principal, PostgreSQL en Neon para guardar los
datos y Cloudflare R2 para almacenar archivos generados por el sistema.
Google Cloud Run se considera una alternativa si la máquina principal no
está disponible. Los límites de los planes gratuitos pueden cambiar, por
lo que deben revisarse antes del despliegue.

# 1. Introducción

## 1.1 Contexto

El proyecto permite analizar imágenes de resonancia magnética y mostrar
una clasificación junto con una visualización Grad-CAM, que ayuda a
observar qué zonas de la imagen influyeron en la predicción.
Actualmente, la aplicación móvil consume una API y también puede
trabajar sin conexión mediante un modelo ONNX.

Para que el sistema pueda usarse desde distintos dispositivos, es
necesario elegir dónde ejecutar la API, dónde guardar el historial y
cómo conservar los archivos del modelo sin generar gastos innecesarios.

## 1.2 Objetivo

Proponer una arquitectura de nube económica, segura y fácil de mantener
para publicar el sistema y permitir su uso durante las pruebas y
demostraciones académicas.

## 1.3 Alcance y limitaciones

Este documento presenta una propuesta de diseño; no significa que los
servicios ya estén contratados ni que se hayan realizado pruebas de
carga. Las cifras de capacidad son aproximadas y deben comprobarse con
el sistema funcionando. La aplicación es una herramienta académica de
apoyo y no reemplaza la evaluación de un profesional médico.

> **Estado al cierre (diciembre de 2026).** El despliegue de demostración
> vigente sigue siendo Render (plan gratuito) con SQLite y el APK 1.1.0.
> Oracle Cloud, Neon PostgreSQL y Cloudflare R2 **no están contratados**:
> son la arquitectura propuesta para un piloto, no el despliegue actual.
> No confundir ambos en la sustentación.

# 2. Estado actual del sistema

| **Componente** | **Tecnología** | **Situación actual** |
|----|----|----|
| Aplicación móvil | Flutter y ONNX Runtime | Permite cargar imágenes, consultar resultados y trabajar sin conexión. |
| API | FastAPI y PyTorch | Realiza las predicciones y genera las visualizaciones Grad-CAM. |
| Datos | SQLite | El historial se guarda localmente, lo que puede causar pérdida de información al reiniciar ciertos servicios. |
| Archivos del modelo | best.pt y model.onnx | Los pesos deben administrarse por separado porque no conviene guardarlos directamente en Git. |
| Automatización | GitHub Actions | Ya se utiliza para probar y publicar la aplicación móvil. |

La principal dificultad del despliegue actual es que algunos servicios
gratuitos tienen poca memoria, se suspenden por inactividad o no
conservan los archivos locales. Esto puede afectar el arranque de
PyTorch, el historial de predicciones y las imágenes Grad-CAM.

# 3. Comparación de servicios

Se compararon las opciones por recursos disponibles, persistencia,
facilidad de despliegue y posibilidad de mantener el servicio sin pagos
mensuales.

| **Servicio** | **Uso propuesto** | **Evaluación resumida** |
|----|----|----|
| Oracle Cloud Always Free | Ejecutar la API en una máquina virtual con Docker. | Opción principal: ofrece más memoria y evita la suspensión típica de los servicios gratuitos por inactividad. Requiere administrar el servidor y puede no tener capacidad disponible. |
| Google Cloud Run | Ejecutar la misma imagen Docker como alternativa. | Opción de respaldo. Simplifica la operación, pero puede tener arranques en frío y requiere vigilar el consumo. |
| Render Free | Pruebas y demostraciones sencillas. | No es ideal como destino principal por la memoria limitada, la suspensión por inactividad y la falta de disco persistente. |
| Neon PostgreSQL | Guardar historial y datos del sistema. | Alternativa recomendada para separar los datos de la máquina que ejecuta la API. |
| Cloudflare R2 | Guardar archivos Grad-CAM y versiones de los modelos. | Permite separar los archivos del servidor y configurar su eliminación después de un tiempo. |
| GitHub Actions | Ejecutar pruebas y automatizar publicaciones. | Permite automatizar el proceso de actualización del backend y de la aplicación. |

Los planes y sus límites cambian con frecuencia. Antes de desplegar, se
deben confirmar los recursos, requisitos de tarjeta, límites de consumo
y condiciones de cada proveedor.

# 4. Arquitectura propuesta

La arquitectura mantiene la aplicación móvil como cliente y separa el
procesamiento, la base de datos y los archivos. Esto evita que la
información importante dependa del disco de una máquina que puede
reiniciarse.

| **Parte** | **Servicio o tecnología** | **Función** |
|----|----|----|
| Aplicación | Flutter + ONNX Runtime | Muestra resultados y puede clasificar imágenes sin conexión. |
| API principal | Oracle Cloud + Docker + FastAPI | Ejecuta PyTorch, procesa imágenes y genera Grad-CAM. |
| Alternativa | Google Cloud Run | Permite desplegar la misma imagen Docker si la opción principal falla. |
| Base de datos | Neon PostgreSQL | Conserva historial y datos entre reinicios. |
| Archivos | Cloudflare R2 | Guarda temporalmente Grad-CAM y almacena los pesos versionados. |
| Automatización | GitHub Actions | Ejecuta pruebas y despliega versiones nuevas. |

## 4.1 Flujo de una predicción

1\. La aplicación verifica si la API está disponible.

2\. Si hay conexión, envía la imagen a la API, que la valida y ejecuta
el modelo.

3\. El sistema devuelve la clasificación y la visualización Grad-CAM;
los archivos necesarios se guardan en R2.

4\. Si no hay conexión, la aplicación usa el modelo ONNX local y deja el
registro pendiente para sincronizarlo después.

## 4.2 Manejo de datos y privacidad

Se recomienda guardar los datos de historial en PostgreSQL y dejar los
archivos fuera del servidor de la API. Las imágenes originales deben
procesarse en memoria y descartarse, sin almacenarlas de forma
permanente. Para identificar imágenes repetidas puede conservarse su
hash y los metadatos técnicos necesarios.

## 4.3 Seguridad y mantenimiento

La API debe usar HTTPS, limitar los orígenes permitidos, validar el tipo
y tamaño de las imágenes, y proteger las rutas que requieren
autenticación. Las claves y contraseñas deben guardarse en variables de
entorno o en el sistema de secretos del proveedor, nunca dentro del
código. También se recomienda monitorear la salud de la API, revisar los
registros y activar alertas de consumo.

# 5. Costos y capacidad estimada

La meta es mantener el costo recurrente en USD 0 mientras el uso se
mantenga dentro de las cuotas gratuitas. La estimación depende del
tamaño de las imágenes, el tiempo de inferencia, la generación de
Grad-CAM y la cantidad de consultas.

| **Servicio** | **Costo mensual esperado** | **Condición** |
|----|----|----|
| Oracle Cloud Always Free | USD 0 | La máquina debe mantenerse dentro de los recursos gratuitos disponibles. |
| Google Cloud Run | USD 0 como respaldo | El consumo debe permanecer dentro de la cuota; activar alertas y límites. |
| Neon PostgreSQL | USD 0 | No exceder el uso gratuito de almacenamiento y cómputo. |
| Cloudflare R2 | USD 0 | Controlar el almacenamiento y eliminar archivos temporales antiguos. |
| GitHub Actions | USD 0 | Depende de los límites del plan y del uso del repositorio. |
| Dominio | Variable | Puede ser opcional; revisar alternativas gratuitas. |

Como referencia de diseño, el cálculo original estima que Cloud Run
podría atender alrededor de 300 000 predicciones mensuales dentro de la
cuota gratuita bajo los supuestos planteados. Esta cifra no es una
garantía: debe validarse con pruebas de carga y con los precios
vigentes. Si se supera el límite, pueden generarse cargos.

# 6. Riesgos principales

| **Riesgo** | **Medida recomendada** |
|----|----|
| Cambios en los planes gratuitos | Revisar las condiciones periódicamente y mantener una alternativa de despliegue. |
| Falta de memoria o lentitud | Medir consumo y tiempo de respuesta; evitar instancias demasiado pequeñas. |
| Pérdida de datos al reiniciar | Usar PostgreSQL y almacenamiento externo, no depender del disco temporal. |
| Cargos inesperados | Activar alertas, establecer límites y revisar el consumo cada mes. |
| Exposición de imágenes o secretos | No guardar imágenes originales, proteger credenciales y limitar accesos. |
| Arranque lento de la API | Monitorear la disponibilidad y aprovechar el modo offline de la aplicación. |

# 7. Plan de implementación

| **Etapa** | **Actividades** | **Resultado esperado** |
|----|----|----|
| 1\. Revisar el sistema | Medir memoria, latencia y arranque; revisar configuración y secretos. | Diagnóstico del estado actual. |
| 2\. Separar datos y archivos | Migrar SQLite a PostgreSQL, mover Grad-CAM a R2 y versionar los pesos. | Datos persistentes y archivos organizados. |
| 3\. Preparar Docker | Crear y probar una imagen del backend que pueda ejecutarse en ambos proveedores. | Despliegue reproducible. |
| 4\. Publicar en Oracle | Configurar la máquina, HTTPS, monitoreo y despliegue automatizado. | Versión de pruebas disponible. |
| 5\. Probar y preparar respaldo | Realizar pruebas de carga y seguridad, y dejar Cloud Run como alternativa. | Servicio validado y plan de recuperación. |

# 8. Conclusiones y recomendaciones

El despliegue actual sirve para demostrar el funcionamiento del
proyecto, pero no es suficiente para un uso más estable si depende de
almacenamiento local o de un servicio con poca memoria.

Se recomienda usar Oracle Cloud Always Free como primera opción, Neon
para la base de datos y Cloudflare R2 para los archivos. Google Cloud
Run puede funcionar como alternativa si se necesita cambiar de
plataforma. La inferencia local con ONNX también es importante porque
permite usar la aplicación sin conexión y reduce la necesidad de enviar
imágenes a la nube.

Antes de publicar el sistema, el equipo debe probar el consumo de
memoria, el tiempo de respuesta, la persistencia de los datos y el
comportamiento sin conexión. También debe revisar las condiciones
actuales de los servicios y activar alertas para evitar cobros
inesperados.

# Nota final

Los nombres de servicios y las cifras incluidas corresponden a la
propuesta verificada al cierre, en diciembre de 2026. No se incluyen referencias
académicas extensas para mantener el documento como informe práctico;
las condiciones comerciales deben confirmarse directamente en las
páginas oficiales de cada proveedor.
