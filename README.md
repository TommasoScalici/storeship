# storeship

Pure Dart CLI and library for Google Play release, metadata, and screenshot automation with multi-module and Wear OS support.

## Features

- **Offline Validation**: Validates Play Store text character limits (`title`, `short_description`, `full_description`, `whatsnew`), PNG dimensions via native binary header inspection, and multi-module `versionCode` uniqueness.
- **Google Play `androidpublisher v3` Sync**: Pulls live localized store listings (`pull`) and atomically synchronizes listings, icons, feature graphics, and screenshots (including `wearScreenshots`) in a single `Edit` transaction (`sync`).
- **Atomic Multi-Module Deployments**: Uploads `.aab` bundles, ProGuard/R8 `mapping.txt` files, and multi-language release notes across single-module or multi-module (`mobile` + `wearable`) apps inside a single atomic `Edit` with automatic rollback on failure (`deploy`).
- **Version Management**: Checks `versionName` alignment and `versionCode` collisions, prints build numbers for CI, and bumps versions cleanly across `pubspec.yaml` files (`version`).
- **Reusable GitHub Actions**: Parameterized `deploy_android.yml` and `sync_store_assets.yml` workflows (`on: workflow_call`) with SHA-pinned actions.

## Installation

```sh
dart pub global activate storeship
```

Or install directly from Git:

```sh
dart pub global activate --source git https://github.com/TommasoScalici/storeship.git
```

## CLI Commands

| Command | Description |
|---|---|
| `storeship init` | Generates a starter `storeship.yaml` for the current workspace |
| `storeship validate` | Validates metadata, PNG assets, `whatsnew`, and module versions offline |
| `storeship status` | Inspects live store listings and release tracks on Google Play Console |
| `storeship pull` | Downloads live localized store listings into `distribution_dir` |
| `storeship sync` | Synchronizes listings and/or graphics in an atomic `Edit` |
| `storeship deploy` | Uploads `.aab`, `mapping.txt`, and release notes to target tracks |
| `storeship version` | Runs `check`, `print-build-number`, or `bump` across modules |

All commands support `--config`, `--credentials`, `--json`, and `--verbose`.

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

See [example/alnetto_storeship.yaml](example/alnetto_storeship.yaml) and [example/tax_code_storeship.yaml](example/tax_code_storeship.yaml) for complete single-module and multi-module Wear OS configurations.

## Architecture

- `domain/`: Pure Dart entities, value objects, Play Store validation policies, and gateway ports.
- `application/`: Single-purpose use cases for validation, version management, status, pull, sync, and deploy.
- `infrastructure/`: YAML configuration loader, `package:file` I/O adapters, binary PNG header inspector, and Google Play `androidpublisher v3` client/gateway.
- `cli/`: `CommandRunner`-based CLI entrypoint (`bin/storeship.dart`) and console/JSON reporters.
