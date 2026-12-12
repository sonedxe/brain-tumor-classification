# Diseno de pantallas (Flutter)

Pantallas consolidadas de la aplicacion movil, su estado por pantalla y su
correspondencia con la arquitectura MVVM. Evidencia el punto "interaccion y
diseno de pantallas consolidadas en Flutter".

## Navegacion general

`AppShell` (`frontend/lib/views/app_shell.dart`) concentra la navegacion con un
`NavigationBar` de cinco destinos. Las pantallas se mantienen vivas con un
`IndexedStack`, de modo que no se pierde el estado al cambiar de pestana (por
ejemplo, la imagen ya elegida en "Analizar").

```
┌──────────────────────────────────────────┐
│  AppBar: titulo de la pestana actual      │
├──────────────────────────────────────────┤
│                                          │
│            (cuerpo de la vista)          │
│                                          │
├──────────────────────────────────────────┤
│ Analizar | Historial | Panel | Info | Cuenta │
└──────────────────────────────────────────┘
```

## 1. Analizar (HomeView)

- **Archivo:** `lib/views/home_view.dart`
- **Proposito:** elegir una MRI, clasificarla y ver el resultado.
- **Estados:**
  - `idle` — sin imagen: la tarjeta de carga incluye "Galeria" y "Camara"
    visibles sin scroll; muestra formatos y limite de 10 MB.
  - `imagen elegida` — vista previa + boton "Clasificar".
  - `loading` — boton deshabilitado con indicador "Analizando..." y aviso de
    cold start de Render.
  - `success` — scroll automatico al resultado; `ResultCard` con etiqueta,
    confianza, triaje, probabilidades y comparador interactivo MRI/Grad-CAM.
  - `error` — banner rojo con el mensaje normalizado.
- **ViewModel:** `PredictionViewModel` (estado + intents, con token de request
  para descartar respuestas viejas si el usuario limpia o cambia de imagen).
- **Widgets:** `ImagePickerButton`, `ResultCard`, `GradCamComparison`.

## 2. Historial (HistoryView)

- **Archivo:** `lib/views/history_view.dart`
- **Proposito:** listar las ultimas predicciones (`GET /history`).
- **Estados:**
  - `loading` — indicador centrado.
  - `success` con datos — resumen (total, hallazgos, pendientes, confianza
    media), busqueda, filtros y tarjetas tocables (etiqueta, confianza, modelo,
    fecha).
  - `success` vacio — mensaje "Aun no hay predicciones".
  - `error` — mensaje + boton "Reintentar".
  - Todos los estados admiten pull-to-refresh.
  - Tocar una tarjeta o "Ver detalle" abre `PredictionDetailView`
    (`GET /predictions/{id}` con las 4 probabilidades, Grad-CAM y feedback).
- **ViewModel:** `HistoryViewModel` + `DetailViewModel`.
- **Nota MVVM:** la vista NO hace HTTP ni parsea JSON; eso ocurre en
  `HistoryRepository`/`DetailRepository`/`ApiService`.

## 3. Panel (StatsView)

- **Archivo:** `lib/views/stats_view.dart`
- **Proposito:** dashboard de uso (`GET /stats/summary`): KPIs (predicciones,
  imágenes únicas, latencia/confianza medias, revisiones, modelos), dona de
  distribución por clase con leyenda y barras de confianza.
- **ViewModel:** `StatsViewModel` + `StatsRepository`.
- **Valor para la sustentación:** es la pantalla más vistosa para mostrar avance
  sin cambiar el contrato del backend.

## 4. Aprender (LearnView)

- **Archivo:** `lib/views/learn_view.dart` (fusiona la antigua Info).
- **Proposito:** minijuego educativo para estudiantes. Se muestra una MRI de
  práctica (12 casos del split Testing empaquetados con su predicción IA y
  Grad-CAM precalculados), el estudiante elige una de las 4 categorías con su
  propio ojo, recibe feedback inmediato (puntos/racha) y recién después puede
  revelar el análisis de la IA con barras de probabilidad y Grad-CAM. Nada
  se computa en caliente: funciona sin servidor.
- **Fichas de clases:** chips sutiles; al tocar uno se abre un modal inferior
  con la descripción (sin ocupar media pantalla como antes).
- **Diagnóstico del despliegue:** se conserva al final de esta pantalla
  (tarjeta viva con `GET /health`): permite verificar en la demo que Render
  sirve la versión correcta.
- **Lógica/ViewModel:** `QuizGame` puro (`core/quiz_game.dart`, testeado sin
  emulador) + `SystemStatusViewModel` + `HealthRepository`.

## 5. Cuenta (AuthView)

- **Archivo:** `lib/views/auth_view.dart`
- **Proposito:** login/registro opcional (RF-01/02/03). La clasificacion
  funciona sin cuenta.
- **Estados:** formulario (login o registro) / sesion activa.
- **ViewModel:** `AuthViewModel`.
- **Endpoints:** `POST /auth/register`, `POST /auth/login` (JWT real) y
  `GET /auth/me`.

## Pantallas auxiliares

- **ResultView** (`lib/views/result_view.dart`): detalle del resultado,
  reutilizable si mas adelante se abre desde el historial. Comparte el
  `PredictionViewModel`, no duplica estado.
- **PredictionDetailView** (`lib/views/prediction_detail_view.dart`): detalle
  real desde el historial (`GET /predictions/{id}`) + feedback humano
  (`POST /predictions/{id}/feedback` con correcto/corregir, clase y comentario).

## Correspondencia MVVM

| Capa | Ubicacion | Responsabilidad |
| --- | --- | --- |
| Model (DTO) | `lib/data/models/` | Contrato de datos puro |
| Repository | `lib/data/repositories/` | Une modelo y servicio |
| Service | `lib/data/services/` | Unico punto que conoce la URL/HTTP |
| ViewModel | `lib/viewmodels/` | Estado, reglas y notificacion |
| View | `lib/views/` + `lib/widgets/` | Presentacion y captura de intents |
| Tema | `lib/core/theme.dart` | Colores y tipografia centralizados |

El flujo de una accion es siempre:

```
View  --intent-->  ViewModel  --peticion-->  Repository  -->  Service  --> API
  ^                                                                        |
  └───────────────── notifyListeners() <── estado <───────────────────────┘
```

## Tema y accesibilidad

- Un unico `AppTheme` (Material 3) con `seedColor` azul (`0xFF0F4C81`).
- Colores por clase centralizados en `AppTheme.classColors` (no se repiten en
  las vistas).
- Aviso medico visible en `ResultCard` (`_Disclaimer`).
