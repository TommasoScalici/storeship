# storeship

Pure Dart CLI and library for Google Play release, metadata, and screenshot automation with multi-module and Wear OS support.

## Features (Roadmap)

- **Milestone 1 (Implemented — `v0.0.1`)**: Pure Dart Clean Architecture core, `storeship.yaml` configuration + JSON Schema, native PNG header inspection, and offline validation for Play Store text limits, image dimensions, release notes (`whatsnew`), and multi-module `versionCode` collision checks.
- **Milestone 2 (Planned)**: Google Play Developer API (`androidpublisher v3`) adapter for listings, graphics, `wearScreenshots`, `.aab` + R8/ProGuard `mapping.txt` upload, and atomic multi-module `Edit` transactions.
- **Milestone 3 (Planned)**: Full `storeship` CLI (`init`, `validate`, `status`, `pull`, `sync`, `deploy`, `version`) and reusable GitHub Actions workflows.

## Installation

```sh
dart pub global activate storeship
```

## Quick `storeship.yaml` Example

```yaml
# yaml-language-server: $schema=https://raw.githubusercontent.com/TommasoScalici/storeship/main/schema/storeship.schema.json
app_name: My App
locales: [it-IT, en-US]

play:
  package_name: com.example.app
  distribution_dir: distribution/play_store
  whatsnew_dir: distribution/whatsnew
  modules:
    mobile:
      pubspec: pubspec.yaml
      track_prefix: ""
      aab_path: build/app/outputs/bundle/release/app-release.aab
      mapping_path: build/app/outputs/mapping/release/mapping.txt
```

## Architecture

- `domain/`: Pure Dart entities, value objects, Play Store validation policies, and gateway ports (zero external I/O dependencies).
- `application/`: Single-purpose use cases (`ValidateAssetsUseCase`, `ValidateReleaseNotesUseCase`, `CheckVersionUseCase`).
- `infrastructure/`: Config (`YamlStoreshipConfigLoader`), I/O (`PngHeaderInspector`, `FilePubspecVersionReader`, `FileDistributionReader`), and upcoming store adapters.
- `cli/`: Command-line interface entrypoint (`bin/storeship.dart`).
