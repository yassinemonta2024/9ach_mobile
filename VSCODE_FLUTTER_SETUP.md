# Flutter development in VS Code

This workspace is configured for Flutter 3.47.7 on Windows and does not require Android Studio to be opened. It uses the already installed Android SDK and the existing `Medium_Phone_API_37.0` AVD.

## Daily workflow

1. Open this folder in VS Code **after it contains the Flutter project root** (the directory with `pubspec.yaml`).
2. Run `Flutter: Pub Get` from **Terminal > Run Task**.
3. Press `F5` and select **Flutter: Debug on Android emulator**. The task opens the emulator in its own window, waits for it to boot, then VS Code starts debugging. Save Dart files to format and hot reload automatically.
4. During a debug session, use **Flutter: Open DevTools** from the Command Palette. DevTools opens beside the editor. The Flutter Inspector and Property Editor are available from the Flutter extension views.
5. For isolated UI work, open the **Flutter Widget Preview** view. Flutter 3.47 supports this feature. Add narrowly scoped `@Preview` annotations from `package:flutter/widget_previews.dart` only to widgets that do not invoke native plugins, `dart:io`, or `dart:ffi`. The previewer runs through Flutter Web; keep device-specific behavior in the normal app path.

## Tasks

| Task | Purpose |
| --- | --- |
| `Start Android Emulator` | Starts the existing 2 GB RAM, 4-core AVD without the Android Studio UI and waits for boot. |
| `Stop Android Emulator` | Gracefully stops active emulator instances. |
| `Flutter: Analyze`, `Test`, `Build Debug APK` | Runs the corresponding Flutter quality/build command. |
| `Flutter: Validate Workspace` | Runs analyze, test, and the debug APK build in sequence. |
| `Flutter: Start Widget Previewer` | Starts the standalone previewer when the VS Code preview view is unavailable. |

## Device options

For a physical Android phone, enable Developer Options and USB debugging, connect it, approve the RSA prompt, then run `adb devices`. It will appear in the VS Code device picker. This is the lowest-overhead option for real device testing.

For fast UI checks that do not require Android APIs or plugins, use **Flutter: Debug in Chrome**. Verify final Android behavior on the emulator or physical device.

## Current machine status

- Flutter, Dart, DevTools, VS Code, Android SDK, platform-tools, emulator, and two Android Virtual Devices are already installed.
- `Medium_Phone_API_37.0` is selected because it is current, x86_64, Google Play enabled, and already tuned to 2 GB RAM / 4 cores. The existing 1080x2400 display is preserved for representative mobile layout testing. It uses snapshots and disables the boot animation for faster starts.
- `emulator -accel-check` confirms that Windows Hypervisor Platform (WHPX) is installed and usable. The emulator can use hardware acceleration; no Android Studio process is required.
- `JAVA_HOME` and Flutter point to the existing Android Studio bundled JBR (JDK 25), which satisfies the Android command-line tools. The project is absent, so its Android Gradle Plugin version cannot be checked. If it requires JDK 17, install a user-scoped JDK 17 and point `JAVA_HOME` and `flutter config --jdk-dir` to it rather than upgrading Gradle or Android dependencies.

## Scope and limitations

The folder was empty when this workspace was configured; there is no `pubspec.yaml`, `lib/`, or `android/` directory yet. Therefore `flutter pub get`, analysis, tests, APK build, app launch, and hot reload cannot be validated until the actual project files are placed here (or this `.vscode` directory is copied to the real project root).

No Android or Flutter SDK packages were changed, no licenses need acceptance, and no application source, Gradle configuration, or dependencies were modified.
