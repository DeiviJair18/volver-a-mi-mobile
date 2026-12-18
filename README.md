# Volver a Mí — App Móvil (Flutter)

Aplicación móvil en **Flutter + Dart (Material 3)** para **Volver a Mí**, conectada a la API REST `volver_a_mi_api` (Laravel + Sanctum) y diseñada siguiendo el sistema de diseño cálido y minimalista de Stitch AI.

## Arquitectura (`lib/`)

- `core/` — `theme.dart`, `constants.dart`, `api_client.dart` (Dio + Bearer Sanctum + manejo de 401/422/red), `router.dart` (`go_router`).
- `models/` — `user.dart`, `user_context.dart`, `daily_message.dart`, `daily_checkin.dart`, `conversation.dart`, `message.dart`, `post.dart`, `post_comment.dart`.
- `services/` — `auth_service.dart`, `onboarding_service.dart`, `daily_progress_service.dart`, `chat_service.dart`, `community_service.dart`.
- `providers/` — `auth_provider.dart`, `home_provider.dart`, `chat_provider.dart`, `community_provider.dart`.
- `widgets/` — `mascot_widget.dart` (mascota original en `CustomPainter` con animación suave), `app_button.dart`, `app_card.dart`, `mood_pill.dart`, `loading_overlay.dart`.
- `screens/` — `auth/`, `onboarding/`, `home/`, `ai_chat/`, `community/`, `profile/`.

## Ejecución local

1. Levanta el backend `volver_a_mi_api` (MySQL activo en XAMPP):
   ```powershell
   php artisan serve --host=0.0.0.0 --port=8000
   ```
2. Instala dependencias y ejecuta en el emulador Android:
   ```powershell
   flutter pub get
   flutter run
   ```
   - En Android Emulator apunta por defecto a `http://10.0.2.2:8000/api`.
   - En Flutter Web / escritorio apunta por defecto a `http://127.0.0.1:8000/api`.
   - Puedes sobrescribir la URL con:
     ```powershell
     flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api
     ```

## Usuario QA de prueba

- **Email:** `qa@volverami.local`
- **Contraseña:** `Password123!`

## Pruebas y análisis

```powershell
flutter analyze
flutter test
```
