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

Common flags (`--config`, `--target`, `--credentials`, `--json`, `--verbose`) are accepted both before and after any subcommand.

## Google Play Service Account Setup

1. In Google Play Console (**Users and permissions**), invite a Google Cloud Service Account with **Release to production / testing tracks** and **Manage store presence** permissions for your app.
2. Download the JSON key and provide it via any of the following (in priority order):
   - `--credentials=<path/to/service-account.json>`
   - `PLAY_STORE_CREDENTIALS_JSON` environment variable (raw JSON string, recommended in CI secrets)
   - `GOOGLE_APPLICATION_CREDENTIALS` environment variable (file path)
   - `credentials_paths` in `storeship.yaml`
   - Local fallback `android/play-store-credentials.json` or `play-store-credentials.json`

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

## Reusable GitHub Actions Workflows

Caller repositories only need thin wrapper workflows:

```yaml
jobs:
  deploy:
    uses: TommasoScalici/storeship/.github/workflows/deploy_android.yml@main
    with:
      track: internal
      build_modules_json: '[{"module":"mobile","working_dir":"mobile","android_dir":"mobile/android"},{"module":"wearable","working_dir":"wearable","android_dir":"wearable/android"}]'
    secrets:
      PLAY_STORE_CREDENTIALS_JSON: ${{ secrets.PLAY_STORE_CREDENTIALS_JSON }}
      KEYSTORE_BASE64: ${{ secrets.KEYSTORE_BASE64 }}
      KEYSTORE_PASSWORD: ${{ secrets.KEYSTORE_PASSWORD }}
      KEY_ALIAS: ${{ secrets.KEY_ALIAS }}
      KEY_PASSWORD: ${{ secrets.KEY_PASSWORD }}
      EXTRA_FILES_JSON: ${{ secrets.EXTRA_FILES_JSON }}
```

- `EXTRA_FILES_JSON` (optional) maps relative workspace file paths to base64-encoded contents (for example `google-services.json` or `firebase_options.dart`), written before `pre_build_command` and removed in `if: always()`.
- `STORESHIP_EXTRA_BUILD_ARGS` (optional environment variable, e.g. set via `$GITHUB_ENV` in `pre_build_command`) appends dynamic flags such as `--dart-define=...` to `flutter build appbundle`.

## Architecture

- `domain/`: Pure Dart entities, value objects, Play Store validation policies, and gateway ports.
- `application/`: Single-purpose use cases for validation, version management, status, pull, sync, and deploy.
- `infrastructure/`: YAML configuration loader, `package:file` I/O adapters, binary PNG header inspector, and Google Play `androidpublisher v3` client/gateway.
- `cli/`: `CommandRunner`-based CLI entrypoint (`bin/storeship.dart`) and console/JSON reporters.
