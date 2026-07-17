# Smart Pantry

Smart Pantry is a responsive Flutter application for managing food and
household products. It helps users track stock, expiry dates, storage
locations, and products that should be used soon.

## Features

- Add, edit, delete, search, filter, and sort pantry products
- Track quantities, categories, storage locations, and expiry dates
- Highlight fresh, expiring soon, and expired products
- Show dashboard statistics and a pantry health score
- Save data locally with `shared_preferences`
- Support light, dark, and system themes
- Run on Web and Windows from the same Flutter codebase

## Requirements

Install the following tools before running the project:

- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- Google Chrome or Microsoft Edge for the web version
- Visual Studio with **Desktop development with C++** for the Windows version

Check the Flutter installation:

```powershell
flutter doctor
```

## Open the project directory

Open PowerShell and move to the folder that contains `pubspec.yaml`.

Example:

```powershell
cd "C:\path\to\Smart_pantry"
```

All commands below must be run from this directory.

## Install dependencies

```powershell
flutter pub get
```

## Run the web application

The easiest option is to run the application in Chrome:

```powershell
flutter run -d chrome
```

Alternatively, start a local web server:

```powershell
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8080
```

Then open <http://127.0.0.1:8080> in a browser.

Press `q` or `Ctrl+C` in the terminal to stop the application.

## Run the Windows application

Enable Windows desktop support once:

```powershell
flutter config --enable-windows-desktop
```

Then run:

```powershell
flutter run -d windows
```

Windows Developer Mode may need to be enabled for Flutter plugins.

## Run tests and analysis

```powershell
flutter analyze
flutter test
```

## Create release builds

Web:

```powershell
flutter build web --release
```

The output is created under `build/web/`.

Windows:

```powershell
flutter build windows --release
```

The executable is created under `build/windows/`.

## Data storage

The application does not require an account or external server. Pantry data is
stored locally on the device using `shared_preferences`.
