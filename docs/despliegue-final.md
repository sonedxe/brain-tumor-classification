# Despliegue final y entrega del APK

Runbook corto para la presentación y el lanzamiento. Evita pasos ambiguos el
día de la demo.

## URLs oficiales

| Recurso | URL |
| --- | --- |
| API en Render | `https://brain-tumor-classification-33z3.onrender.com` |
| Health con versión | `https://brain-tumor-classification-33z3.onrender.com/api/v1/health` |
| Versión sin depender del modelo | `https://brain-tumor-classification-33z3.onrender.com/api/v1/version` |
| Documentación interactiva | `https://brain-tumor-classification-33z3.onrender.com/docs` |
| Repositorio | `https://github.com/sonedxe/brain-tumor-classification` |

Render despliega la rama `main` según su configuración de auto-deploy. Si el
servicio tiene build filters, un push que solo toca `frontend/` puede no
reconstruir el backend: eso es normal y no afecta la app. Verifica siempre el
commit real en `/health` antes de la demo.

## Verificar que el deploy es el correcto

```bash
curl -sS https://brain-tumor-classification-33z3.onrender.com/api/v1/health | jq
```

Debe devolver, como mínimo:

```json
{
  "status": "ok",
  "version": "1.1.0",
  "model_ready": true,
  "model_version": "mobilenetv3-v1",
  "model_architecture": "mobilenetv3",
  "database": "ok",
  "build": {
    "git_commit": "<commit desplegado>",
    "git_branch": "main",
    "environment": "production"
  }
}
```

Comprobaciones rápidas:

```bash
# La versión también viaja en cabeceras
curl -sSI https://brain-tumor-classification-33z3.onrender.com/api/v1/health \
  | grep -i -E "x-app-version|x-git-commit"

# Comparar el commit desplegado con el local
git rev-parse --short=12 HEAD
```

Si `model_ready` es `false`, Render aún está cargando el modelo o el arranque
falló. Revisa los logs del servicio. Si `database` es `error`, el disco SQLite
no está accesible.

> El plan free de Render suspende el servicio por inactividad. El primer
> análisis tras un periodo dormido puede tardar hasta ~30 s. La app ya usa un
> timeout de 60 s y, si la red falla, cae al modelo ONNX local.

## Build del APK de producción

Requisitos: Flutter 3.41.6, Java 17 y Android SDK.

```bash
cd frontend
flutter pub get
flutter analyze
flutter test

flutter build apk --release \
  --dart-define=API_BASE_URL=https://brain-tumor-classification-33z3.onrender.com/api/v1 \
  --dart-define=APP_VERSION=1.1.0 \
  --dart-define=APP_BUILD=2

flutter build apk --release --split-per-abi \
  --dart-define=API_BASE_URL=https://brain-tumor-classification-33z3.onrender.com/api/v1 \
  --dart-define=APP_VERSION=1.1.0 \
  --dart-define=APP_BUILD=2
```

Salidas:

- `frontend/build/app/outputs/flutter-apk/app-release.apk` (universal)
- `.../app-arm64-v8a-release.apk` (recomendado para teléfonos modernos)
- `.../app-armeabi-v7a-release.apk`
- `.../app-x86_64-release.apk`

### Firma

El proyecto usa una firma release local si existe
`frontend/android/key.properties` y su keystore. Ambos están en `.gitignore` y
**no deben subirse al repositorio**.

Para CI, configura estos secretos en GitHub Actions:

| Secreto | Contenido |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | keystore en base64 |
| `ANDROID_STORE_PASSWORD` | contraseña del keystore |
| `ANDROID_KEY_PASSWORD` | contraseña de la clave (misma en PKCS12) |
| `ANDROID_KEY_ALIAS` | alias, por defecto `braintumor` |

Si los secretos no existen, el workflow compila con firma debug para no
bloquear la demo. Un APK release-signed y otro debug-signed no se pueden
actualizar entre sí: desinstala la versión anterior antes de cambiar de firma.

Generar el base64 del keystore:

```bash
base64 -i frontend/android/app/release-keystore.jks | pbcopy
```

## Smoke test en el dispositivo

1. Instala el APK `arm64-v8a` (o el universal si no conoces la arquitectura).
2. Abre la app y entra a **Info → Diagnóstico del despliegue**.
3. Comprueba que la versión de la API, el commit y el modelo coinciden.
4. Analiza una MRI con conexión: debe devolver etiqueta, confianza, triaje,
   probabilidades y Grad-CAM comparativo.
5. Activa el modo avión y analiza otra imagen: debe usar ONNX local y mostrar
   el banner «Sin conexión».
6. Desactiva el modo avión y revisa **Historial**: la predicción pendiente se
   sincroniza y aparece el detalle.
7. Exporta el PDF (requiere sesión) y compártelo.
8. Revisa **Panel**: KPIs y distribución por clase.

## Checklist pre-push

- [ ] `backend/.venv/bin/python -m pytest` en verde.
- [ ] `flutter analyze` sin issues.
- [ ] `flutter test` en verde.
- [ ] `git status` sin archivos accidentales (`.env`, keystore, builds).
- [ ] `APP_VERSION` del backend y `pubspec.yaml` alineados.
- [ ] `/api/v1/health` local devuelve `version`, `build` y `database`.
- [ ] El APK instala y abre en un dispositivo/emulador limpio.

## Rollback

Si el deploy rompe producción:

```bash
git revert <commit>
git push origin main
```

Render volverá a desplegar. Como la base SQLite es efímera en el plan free, el
rollback no recupera historial; para la demo basta con volver a clasificar.
