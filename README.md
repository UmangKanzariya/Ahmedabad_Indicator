# Ahmedabad Indicator

Offline-first public transit guide for **Ahmedabad & Gandhinagar** covering **AMTS City Buses**, **BRTS Janmarg**, and the **Ahmedabad Metro** network across 3,258+ stops and 637+ routes.

## Key Features
- **Offline-First Routing Engine:** Instant route search, 1-transfer intermodal planning (AMTS ⇄ BRTS ⇄ Metro), and fare/time estimation with zero internet dependency.
- **Smart Nearby Direct Bus Banner:** Automatically scans walking-radius sister stops across all 3,258 stops when no direct bus runs from the selected origin.
- **Bilingual Support:** Full **English & Gujarati** UI + stop names (`ગુજરાતી`).
- **Over-The-Air (OTA) Data Sync:** Lightweight GZIP route/stop updates (~157 KB) with atomic file persistence, 12-hour cooldown guard, and self-healing cache rollback.

## Publishing an OTA Route Update
1. Edit `assets/data/transit_full.json` locally.
2. Generate validated release assets:
   ```bash
   dart run tool/generate_ota_release.dart --version 2 --url https://YOUR_HOST/transit_data.json.gz
   ```
3. Upload `version.json` and `transit_data.json.gz` to your CDN / GitHub hosting and configure `OtaConfig.otaManifestUrl` in `lib/core/ota_config.dart`.
