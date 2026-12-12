# Directory Update Log

## 2026-12-12
* **Update**: [Testing strategy](/reference/testing-strategy.md) now lists the storage, screen and theme tests.
* **Update**: Google Play prep — the [platform build matrix](/reference/platform-build-matrix.md) records the Android application ID, API levels and upload-key signing; the [dependency inventory](/reference/dependencies.md) notes that the font is now bundled.

## 2026-12-05
* **Update**: App Store release prep (1.0.0+13) — the [platform build matrix](/reference/platform-build-matrix.md) now records the iOS 15.0 minimum and the registered bundle ID.

## 2026-06-21
* **Update**: Added per-fill pricing — [FillRecord](/models/fill-record.md) gains a nullable `pricePerLiter`, the [LogEntryScreen](/screens/log-entry.md) exposes an editable price/litre (defaulted from the last fill), [RecordsProvider](/state/records-provider.md) resolves volume from the per-fill price (`getFuelPriceForRecord`, `lastFuelPriceForVehicleFuelType`), and [`_migrateFillRecordPrices`](/reference/migrations.md) freezes legacy volumes. Streamlining step: "kill the configuration tax."
* **Update**: [HomeScreen](/screens/home-screen.md) care panel now surfaces this month's spend in place of the raw log-entry count (streamlining step: "make Home the home").
* **Update**: Unified the capture flow — added the [LogEntryScreen](/screens/log-entry.md) concept and removed the separate add-fuel, edit-fuel, and add/edit-service screen concepts (9 screens total). Re-pointed inbound links in [home](/screens/home-screen.md), [maintenance](/screens/maintenance-screen.md), [navigation map](/reference/navigation-map.md), and [product vision](/reference/product-vision.md); recorded the new `lastFuelTypeIdForVehicle`/`lastServiceTypeForVehicle` helpers on [RecordsProvider](/state/records-provider.md).
* **Creation**: Added the [Product Vision](/reference/product-vision.md) concept (mirroring `docs/VISION.md`) — the north star, principles, three-loop model, and streamlining roadmap — and linked it from the [system overview](/system.md).
* **Update**: Expanded the [Stats screen](/screens/stats-screen.md) with spending, cadence, spend-by-fuel-type, refill-forecast, and cost-of-ownership sections. Extended [Overall Stats](/metrics/overall-stats.md) with `spendByFuelType`, `maxFillCost`/`minFillCost`, `costPerKm`, `costPerLiter`, and `fillsPerMonth`, and added the `fl_chart` [dependency](/reference/dependencies.md).
* **Creation**: Added [Documentation Maintenance Convention](/reference/documentation-maintenance.md) to the reference section, recording the rule (from `CLAUDE.md`) that `docs/ARCHITECTURE.md` and this bundle are kept synchronized and updated in the same commit as any significant change.
* **Initialization**: Created the OKF bundle for Vehicle Logbook (`petrol_log`) at app version 1.0.0+3, derived from [docs/ARCHITECTURE.md](https://github.com/neotamizhan/petrol_log/blob/main/docs/ARCHITECTURE.md). Established the [system overview](/system.md); four [models](/models/index.md); the [RecordsProvider](/state/records-provider.md) state container; [StorageService](/services/storage-service.md) and [ImportService](/services/import-service.md); 11 [screens](/screens/index.md); three [metrics](/metrics/index.md); and the [reference](/reference/index.md) section.
