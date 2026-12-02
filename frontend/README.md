# MediLens app

Flutter app for MediLens (Android first). It reads a printed prescription on the
phone, lets the user check the recognised text, and shows one card per medicine
from the MediLens backend.

```bash
flutter pub get
flutter test
flutter run --dart-define=API_URL=http://10.0.2.2:8000   # Android emulator -> local backend
```
