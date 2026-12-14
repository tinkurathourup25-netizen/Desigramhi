# DesiGram

DesiGram is a Flutter-based social media application.

## Build APK using GitHub Actions

1. Open your GitHub repository.
2. Go to the Actions tab.
3. Select **Build DesiGram APK**.
4. Click **Run workflow**.
5. Wait for the build to complete.
6. Open the completed workflow run.
7. Download the `DesiGram-APK` artifact.

## Build Information

- Project: DesiGram
- Platform: Android
- Framework: Flutter
- Build type: Release APK

## Important

- Keep `Desigram-Flutter-App-REPAIRED.zip` in the repository root.
- The workflow extracts the ZIP and searches for `pubspec.yaml`.
- It installs Flutter dependencies and builds the release APK.
- This build process does not automatically complete or test every app feature.
