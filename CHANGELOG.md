## 0.0.2

- Fixed `ProcessCommandExecutor` on Linux/macOS to invoke `/bin/sh -c <command>` (and `cmd /c <command>` on Windows) so multi-argument commands execute properly.
- Fixed Bash syntax error in `.github/workflows/deploy_android.yml` when `cleanup_command` is empty by moving it to a dedicated conditional step.
- Upgraded `actions/upload-artifact` to `v7.0.2` (Node 24) and updated default `storeship_ref` to `0.0.2` in reusable workflows.

## 0.0.1

- Initial release of `storeship`:
  - **Core & Domain**: Pure Dart domain model (`StoreshipConfig`, `PlayTargetConfig`, `AppModuleConfig`, value objects, and Play Store policies).
  - **Config & I/O**: `storeship.yaml` loader, JSON Schema (`schema/storeship.schema.json`), binary PNG header inspector, and offline validation use cases.
  - **Google Play Adapter**: `androidpublisher v3` client and gateway supporting listings, graphics, `wearScreenshots`, `.aab` + ProGuard/R8 `mapping.txt` upload, and atomic multi-module `Edit` transactions.
  - **CLI & Reusable Workflows**: `storeship` CLI (`init`, `validate`, `status`, `pull`, `sync`, `deploy`, `version`) with `--json` output, repository CI/publish workflows, and reusable `deploy_android.yml` / `sync_store_assets.yml` GitHub Actions workflows.
