## 0.0.1

- Initial release of `storeship` (Milestones 1–3):
  - **Core & Domain**: Pure Dart domain model (`StoreshipConfig`, `PlayTargetConfig`, `AppModuleConfig`, value objects, and Play Store policies).
  - **Config & I/O**: `storeship.yaml` loader, JSON Schema (`schema/storeship.schema.json`), binary PNG header inspector, and offline validation use cases.
  - **Google Play Adapter**: `androidpublisher v3` client and gateway supporting listings, graphics, `wearScreenshots`, `.aab` + ProGuard/R8 `mapping.txt` upload, and atomic multi-module `Edit` transactions.
  - **CLI & Reusable Workflows**: `storeship` CLI (`init`, `validate`, `status`, `pull`, `sync`, `deploy`, `version`) with `--json` output, repository CI/publish workflows, and reusable `deploy_android.yml` / `sync_store_assets.yml` GitHub Actions workflows.
