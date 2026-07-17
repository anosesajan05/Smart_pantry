# One-hour deep-work plan

## 00–10 minutes — prepare the project

1. Extract the project.
2. Open the folder in VS Code.
3. Run:

```powershell
flutter create .
flutter pub get
flutter analyze
```

4. Fix only genuine environment errors; do not redesign the scope.

## 10–25 minutes — run and verify web

```powershell
flutter run -d chrome
```

Test: add, edit, search, category filter, sort, use one, delete, theme, smart tips and restart persistence.

## 25–40 minutes — Windows and Android evidence

```powershell
flutter config --enable-windows-desktop
flutter run -d windows
flutter devices
flutter run -d <android-device-id>
```

Take screenshots of dashboard, item editor, inventory and smart tips.

## 40–50 minutes — GitHub

1. Create `smart-pantry-flutter` repository.
2. Push the complete project.
3. Copy the final repository URL.
4. Replace the GitHub placeholder on slide 1.

## 50–60 minutes — presentation rehearsal

1. Replace all team-member placeholders.
2. Follow the six-step live-demo sequence on slide 10.
3. Keep Chrome, Windows and Android ready before speaking.
4. Keep a screenshot backup in case a device fails.

## Submission gate

- Team names correct
- GitHub link opens
- Web demonstration works
- Windows demonstration works
- Android debug demonstration attempted
- Presentation and documentation ready for ILIAS
