# Vehicle Logbook – Technical Architecture

> **Last updated:** 2026-12-12
> **Version:** 1.0.0+13
> **Stack:** Flutter (Dart 3.0+) · Provider · SharedPreferences

---

## Table of Contents

1. [System Overview](#1-system-overview)
2. [C4 Level 1 – System Context](#2-c4-level-1--system-context)
3. [C4 Level 2 – Container Diagram](#3-c4-level-2--container-diagram)
4. [C4 Level 3 – Component Diagram](#4-c4-level-3--component-diagram)
5. [Data Models](#5-data-models)
6. [State & Data Flow](#6-state--data-flow)
7. [Screen Navigation Map](#7-screen-navigation-map)
8. [Persistence Layer](#8-persistence-layer)
9. [Analytics & Forecasting](#9-analytics--forecasting)
10. [Platform Support & Build Matrix](#10-platform-support--build-matrix)
11. [Dependency Inventory](#11-dependency-inventory)
12. [Testing Strategy](#12-testing-strategy)
13. [Directory Reference](#13-directory-reference)

---

## 1. System Overview

Vehicle Logbook is a **fully offline, single-user mobile/desktop application** built with Flutter. It stores all data locally on the device using SharedPreferences. There are no backend services, no external APIs, and no network calls at runtime.

Core responsibilities:
- Record service, repair, inspection, and reminder activity per vehicle
- Record and persist fuel fill events per vehicle
- Calculate mileage, cost trends, and efficiency metrics
- Predict the next refill date using a weighted-average forecasting model
- Track vehicle maintenance schedules with due-date alerting
- Support multi-vehicle and multi-fuel-type configurations

---

## 2. C4 Level 1 – System Context

Shows the system and its relationships with users and external elements.

```mermaid
C4Context
  title System Context – Vehicle Logbook

  Person(driver, "Driver", "Primary user. Logs vehicle maintenance,\nfuel fills, and views analytics.")

  System(petrolLog, "Vehicle Logbook", "Flutter app that tracks vehicle maintenance,\nfuel consumption, service schedules, and\nnext refill date. Runs fully offline.")

  System_Ext(csvFile, "CSV File", "External data file for\nbulk historical import.")
  System_Ext(deviceStorage, "Device Storage", "OS-managed local storage\n(SharedPreferences / file system).")

  Rel(driver, petrolLog, "Logs vehicle activity, views stats,\nmanages vehicles & maintenance")
  Rel(petrolLog, deviceStorage, "Reads / writes all app data")
  Rel(driver, csvFile, "Provides for import")
  Rel(petrolLog, csvFile, "Parses on import request")
```

> **Key point:** Vehicle Logbook has no network dependency at runtime. All data lives on-device.

---

## 3. C4 Level 2 – Container Diagram

Shows the major runtime containers (Flutter layers) inside the application.

```mermaid
C4Container
  title Container Diagram – Vehicle Logbook

  Person(driver, "Driver")

  Container_Boundary(app, "Vehicle Logbook (Flutter App)") {

    Container(ui, "UI Layer", "Flutter Widgets\n(Material 3)", "9 screens + 2 reusable widgets.\nHandles all user interaction\nand data display.")
    Container(state, "State Layer", "Provider / ChangeNotifier", "RecordsProvider: single source of truth\nfor all app state. Exposes reactive\ngetters and analytics methods.")
    Container(services, "Service Layer", "Dart", "StorageService: CRUD over SharedPreferences.\nImportService: CSV parse & map to domain models.")
    Container(models, "Domain Models", "Dart", "FillRecord · FuelType · Vehicle\n· MaintenanceRecord\nImmutable value objects with\nJSON serialization.")
    Container(theme, "Theme & Utils", "Dart", "AppTheme (Material 3 tokens).\nCurrencyUtils (decimal formatting).")
  }

  ContainerDb(prefs, "SharedPreferences", "Key-Value Store", "On-device persistence.\nStores JSON-encoded lists for\nrecords, vehicles, fuel types,\nmaintenance, and settings.")

  Rel(driver, ui, "Interacts with")
  Rel(ui, state, "Reads via Consumer<RecordsProvider>\nand calls provider methods")
  Rel(state, services, "Delegates persistence\nand import operations")
  Rel(state, models, "Operates on")
  Rel(services, prefs, "Reads / writes JSON")
  Rel(ui, theme, "Uses for styling")
```

---

## 4. C4 Level 3 – Component Diagram

Drills into the three main containers: State Layer, Service Layer, and UI Layer.

### 4a. State Layer – RecordsProvider

```mermaid
C4Component
  title Component Diagram – RecordsProvider (State Layer)

  Container_Boundary(provider, "RecordsProvider (lib/providers/records_provider.dart)") {

    Component(init, "Initializer", "async _loadAll()", "Loads all data from StorageService on startup.\nRuns migrations and sanitization.")
    Component(recordMgmt, "Fill Record Management", "addRecord / updateRecord / deleteRecord", "Maintains sorted list of FillRecords.\nUpdates vehicle odometer on add.")
    Component(fuelMgmt, "Fuel Type Management", "addFuelType / updateFuelType / deleteFuelType", "Manages available fuel types,\nincluding price and per-type currency.\nSoft-deletes types that have records.")
    Component(vehicleMgmt, "Vehicle Management", "addVehicle / updateVehicle / deleteVehicle", "Manages vehicle registry.\nSoft-deletes vehicles with existing records.")
    Component(mainMgmt, "Maintenance Management", "addMaintenanceRecord / updateMaintenanceRecord\n/ deleteMaintenanceRecord", "Manages maintenance event log.\nNewer records supersede older records\nwith the same vehicle/service schedule.")
    Component(analytics, "Analytics Engine", "getOverallStats / getRefillForecast\n/ getMaintenanceOverview / getMaintenanceDueStatus", "Pure computation over in-memory state.\nNo I/O. Returns Maps for UI consumption.\nMaintenance due status is evaluated only\nfor the newest record in each schedule.")
    Component(settings, "Settings Management", "setCurrency / setThemeMode / setFuelPrice", "Persists user preferences.")
    Component(sanitize, "Data Sanitizer", "_sanitizeFuelTypes / _sanitizeVehicles\n/ _normalizeRecordFuelTypes", "Ensures referential integrity after\nloading or migrations.")
  }

  Rel(init, recordMgmt, "Populates")
  Rel(init, fuelMgmt, "Populates")
  Rel(init, vehicleMgmt, "Populates")
  Rel(init, mainMgmt, "Populates")
  Rel(init, sanitize, "Triggers after load")
  Rel(recordMgmt, analytics, "Data consumed by")
  Rel(vehicleMgmt, analytics, "Data consumed by")
  Rel(mainMgmt, analytics, "Data consumed by")
```

### 4b. Service Layer

```mermaid
C4Component
  title Component Diagram – Service Layer

  Container_Boundary(services, "Service Layer (lib/services/)") {

    Component(storage, "StorageService", "storage_service.dart", "Wraps SharedPreferences.\nExposes typed CRUD for each entity.\nContains migration logic for legacy data.")
    Component(importer, "ImportService", "import_service.dart", "Presents file picker dialog.\nParses CSV with flexible date formats.\nReturns ImportResult (records + status message).")
    Component(migration, "Migration Logic", "Inside StorageService", "_migrateLegacyFuelSettings(): converts\nold pricePerLiter key -> FuelType list.\n_migrateToVehicleSupport(): creates\ndefault vehicle for pre-vehicle data.")
  }
```

### 4c. UI Layer – Screen Inventory

```mermaid
C4Component
  title Component Diagram – UI Layer (Screens)

  Container_Boundary(ui, "UI Layer (lib/screens/)") {

    Component(splash, "SplashScreen", "splash_screen.dart", "Animated entry screen.\n1.7 s delay then navigate to Home.")
    Component(home, "HomeScreen", "home_screen.dart", "Vehicle logbook dashboard.\nShows selected vehicle, maintenance status,\nnext-step cards, and combined service/fuel timeline.")
    Component(logEntry, "LogEntryScreen", "log_entry_screen.dart", "Unified Log screen: Fuel/Service toggle,\ncreate or edit, shared + type-specific fields,\neditable per-fill price (default from last fill),\nsmart defaults, delete. Replaces the separate\nadd/edit-fuel and add/edit-service screens.")
    Component(vehicles, "VehiclesScreen", "vehicles_screen.dart", "List of vehicles with status indicators.")
    Component(addVehicle, "AddVehicleScreen", "add_vehicle_screen.dart", "Form: name, make, model, year,\nplate, starting odometer.")
    Component(editVehicle, "EditVehicleScreen", "edit_vehicle_screen.dart", "Pre-filled form. Adds Delete action.")
    Component(maintenance, "MaintenanceScreen", "maintenance_screen.dart", "Service history per vehicle.\nStatus badges: Overdue / Due Soon / On Track.\nMark done on due items.")
    Component(stats, "StatsScreen", "stats_screen.dart", "Analytics dashboard (fl_chart).\nOverview grid, spending, efficiency, spend-by-fuel-type donut,\nmonthly-spend bars, cadence, refill forecast, cost of ownership.\nFilters by vehicle and fuel type.")
    Component(settings, "SettingsScreen", "settings_screen.dart", "Fuel pricing, per-type currency,\nglobal currency, theme,\nfuel type management, CSV import.")
  }
```

---

## 5. Data Models

All models are **immutable value objects** with `copyWith()`, `toJson()`, `fromJson()`, and equality by ID.

### Entity Relationship Diagram

```mermaid
erDiagram
  Vehicle {
    String id PK
    String name
    String make
    String model
    int year
    String plateNumber
    double currentOdometer
    bool isDefault
    bool active
    DateTime createdAt
  }

  FuelType {
    String id PK
    String name
    double pricePerLiter
    String currency
    bool active
  }

  FillRecord {
    String id PK
    DateTime date
    double odometerKm
    double cost
    String notes
    String fuelTypeId FK
    String vehicleId FK
    double pricePerLiter "nullable; per-fill price"
  }

  MaintenanceRecord {
    String id PK
    String vehicleId FK
    String serviceType
    String category
    DateTime serviceDate
    double odometerKm
    double cost
    String notes
    double nextDueOdometerKm
    DateTime nextDueDate
    DateTime createdAt
  }

  Vehicle ||--o{ FillRecord : "has"
  Vehicle ||--o{ MaintenanceRecord : "has"
  FuelType ||--o{ FillRecord : "used in"
```

### Model Field Summary

| Model | Key Computed Properties |
|---|---|
| `FillRecord` | `getDistanceSinceLastFill()`, `getFuelAddedLiters()`, `getMileage()`, `getDaysSinceLastFill()` |
| `FuelType` | `normalizeId()` – sanitizes raw name to a stable key; also stores `pricePerLiter` + display `currency` |
| `Vehicle` | `currentOdometer` updated by provider on each fill add |
| `MaintenanceRecord` | `hasDueTarget`, `normalizedServiceType`, `scheduleKey` |

### SharedPreferences Storage Keys

| Key | Type | Description |
|---|---|---|
| `fill_records` | JSON array | All `FillRecord` objects |
| `fuel_types` | JSON array | All `FuelType` objects, including per-type currency |
| `selected_fuel_type_id` | String | Currently active fuel type |
| `vehicles` | JSON array | All `Vehicle` objects |
| `selected_vehicle_id` | String | Currently selected vehicle |
| `maintenance_records` | JSON array | All `MaintenanceRecord` objects |
| `currency_symbol` | String | Currency symbol (default: `₹`) |
| `theme_mode` | String | `light` / `dark` / `system` |
| `fuel_price_per_liter` | double | Legacy key (migrated to FuelType) |

---

## 6. State & Data Flow

### Reactive Update Cycle

```mermaid
sequenceDiagram
  actor Driver
  participant Screen as Screen (Widget)
  participant Provider as RecordsProvider
  participant Storage as StorageService
  participant Prefs as SharedPreferences

  Driver->>Screen: Taps "Save" on LogEntryScreen (Fuel)
  Screen->>Provider: addRecord(fillRecord)
  Provider->>Provider: Append to _records list
  Provider->>Provider: Update vehicle currentOdometer
  Provider->>Storage: saveRecords(_records)
  Storage->>Prefs: prefs.setString('fill_records', json)
  Provider->>Provider: notifyListeners()
  Provider-->>Screen: Rebuild via Consumer<RecordsProvider>
  Screen-->>Driver: Updated UI (new record visible)
```

### App Startup Sequence

```mermaid
sequenceDiagram
  participant App as main.dart
  participant Provider as RecordsProvider
  participant Storage as StorageService
  participant Prefs as SharedPreferences

  App->>Provider: ChangeNotifierProvider created
  Provider->>Provider: _loadAll() called in constructor
  Provider->>Storage: getRecords()
  Provider->>Storage: getFuelTypes()
  Provider->>Storage: getVehicles()
  Provider->>Storage: getMaintenanceRecords()
  Storage->>Prefs: Read all keys
  Storage-->>Provider: Raw data returned
  Provider->>Storage: _migrateLegacyFuelSettings() if needed
  Provider->>Storage: _migrateToVehicleSupport() if needed
  Provider->>Provider: _sanitizeFuelTypes()
  Provider->>Provider: _sanitizeVehicles()
  Provider->>Provider: _normalizeRecordFuelTypes()
  Provider->>Provider: Set _isLoading = false and call notifyListeners()
  Provider-->>App: UI renders with data
```

### Multi-Dimensional Filtering

Records can be filtered simultaneously by vehicle and fuel type. The helper `_filteredRecordsByFuelTypeAndVehicle()` applies both filters and is used by all analytics methods.

```
null / 'all'  → no filter applied on that dimension
specific ID   → filter to matching records only
```

---

## 7. Screen Navigation Map

```mermaid
flowchart TD
  A([App Launch]) --> B[SplashScreen\n1.7s animated]
  B --> C[HomeScreen\nVehicle logbook dashboard]

  C --> C1[Selected vehicle switcher]
  C --> C2[Care status panel\nOdometer · Open items · Log entries]
  C --> C3[Next-step cards\nMaintenance status · Fuel forecast]
  C --> C4[Combined activity timeline\nService entries + fuel logs]

  C -->|Log Activity FAB| E[LogEntryScreen\nFuel default · Service toggle]
  C3 -->|Log service / forecast card| D[LogEntryScreen\nService mode]
  C -->|Header insights| F[StatsScreen\nAnalytics with filters]
  C -->|Header settings| G[SettingsScreen\nPreferences · Fuel types · CSV import]
  C1 -->|Manage vehicles| H[VehiclesScreen]

  C4 -->|Tap service entry| I[LogEntryScreen\nService · edit]
  C4 -->|Tap fuel entry| J[LogEntryScreen\nFuel · edit]
  C3 -->|Tap maintenance card| K[MaintenanceScreen]
  C3 -->|Mark done| D
  K -->|Mark done| D

  H -->|FAB| L[AddVehicleScreen]
  H -->|Tap vehicle| M[EditVehicleScreen]
  K -->|FAB / tap service| D

  D -->|Save| C
  E -->|Save| C
  I -->|Save| C
  J -->|Save / Delete| C
  L -->|Save| H
  M -->|Save / Delete| H
```

---

## 8. Persistence Layer

### StorageService Architecture

```mermaid
flowchart LR
  subgraph StorageService
    direction TB
    A[getRecords / saveRecords] --- AA[sorted by date desc]
    B[getFuelTypes / saveFuelTypes]
    C[getVehicles / saveVehicles]
    D[getMaintenanceRecords / saveMaintenanceRecords]
    E[Settings: currency · theme · selected IDs]
    F[Migration: _migrateLegacyFuelSettings\n_migrateToVehicleSupport]
  end

  StorageService <--> Prefs[(SharedPreferences\nJSON strings)]
```

### Migration Strategy

| Migration | Trigger | Action |
|---|---|---|
| `_migrateLegacyFuelSettings` | `fuel_price_per_liter` key exists on load | Creates a `Regular` FuelType using the stored price and current global currency; removes old key |
| `_migrateFuelTypeCurrencies` | Stored `fuel_types` entries are missing `currency` | Backfills each fuel type with the current global currency so existing records keep a usable display currency |
| `_migrateToVehicleSupport` | `vehicles` key empty but `fill_records` exist | Creates a `My Vehicle` default vehicle; sets `vehicleId` on all existing records |
| `_migrateFillRecordPrices` | `fill_records` exist with no `pricePerLiter` | Stamps each legacy fill with its fuel type's current price, freezing historical volumes against later price changes |

---

## 9. Analytics & Forecasting

### Overall Stats (`getOverallStats`)

Aggregates across filtered records:

| Output | Calculation |
|---|---|
| `totalSpent` | Sum of all `FillRecord.cost` |
| `totalFuelLiters` | Sum of `cost / pricePerLiter` per record (the fill's own `pricePerLiter` when set, else the fuel type's, via `getFuelPriceForRecord`) |
| `totalDistance` | Sum of `getDistanceSinceLastFill()` across consecutive pairs |
| `averageMileage` | `totalDistance / totalFuelLiters` |
| `bestMileage` / `worstMileage` | Max/min per-record mileage with associated record |
| `monthlySpending` | `Map<"YYYY-MM", double>` keyed by fill month |
| `spendByFuelType` | `Map<fuelTypeId, double>` of cost summed per fuel type (powers the spend-breakdown donut) |
| `maxFillCost` / `minFillCost` | Most/least expensive single fill, with `maxFillRecord` / `minFillRecord` |
| `costPerKm` | `totalSpent / totalDistance` |
| `costPerLiter` | `totalSpent / totalFuelLiters` (average price actually paid) |
| `fillsPerMonth` | `totalRecords / (totalDays / 30)` |

### Refill Forecast (`getRefillForecast`)

```mermaid
flowchart TD
  A[Take last 6 fill intervals\ndays between fills] --> B[Compute weighted average\nrecency weights: 1..6]
  B --> C[Compute coefficient of variation\nCV = stddev / mean]
  C --> D[Consistency score = max0, 1 - CV]
  D --> E[Confidence =\n0.7 × consistency + 0.3 × sampleScore]
  E --> F[forecastDays = weighted avg days]
  F --> G[nextRefillDate = lastFill + forecastDays]
  G --> H{Days since last vs forecastDays}
  H -->|< 80%| I[status: on_track]
  H -->|80–100%| J[status: soon]
  H -->|> 100%| K[status: overdue]
```

**Confidence range:** 0.20 – 0.95
**Minimum records needed:** 2 (for at least one interval)

### Maintenance Due Status (`getMaintenanceDueStatus`)

Due targets are entered as repeat intervals ("5,000 km", "6 months") and stored as an absolute `nextDueOdometerKm` and `nextDueDate`. A new entry starts with the interval last used for that vehicle and service type.

Maintenance schedules are keyed by vehicle and normalized service type. If a newer maintenance record exists for the same schedule, older records are treated as superseded history and return `completed` instead of recalculating overdue status from stale due targets.

For the newest schedule record, odometer and date are evaluated independently. The more urgent dimension wins.

| Condition | Status |
|---|---|
| Newer record exists for same vehicle/service schedule | `completed` |
| No due target set | `completed` |
| Past due odometer **or** past due date | `overdue` |
| Within 500 km **or** within 14 days | `due_soon` |
| Has target and not near | `on_track` |

---

## 10. Platform Support & Build Matrix

| Platform | Status | Build Command |
|---|---|---|
| Android | Supported (min API 24, target API 36, `com.siddhu.petrollog`) | `flutter build appbundle --release` |
| iOS | Supported (iOS 15.0+, `com.siddhu.petrollog`) | `flutter build ipa --release` |
| macOS | Supported | `flutter build macos --release` |
| Web | Supported | `flutter build web --release` |
| GitHub Pages product site | Supported | Static site served from `docs/` |

All app platforms share the same Dart codebase. Platform-specific folders (`android/`, `ios/`, `macos/`, `web/`) contain only native configuration. The public product website and store-review legal pages are static HTML/CSS under `docs/` for GitHub Pages hosting.

Android release builds are signed with the upload key named in `android/key.properties` (not in git), created by `tools/create_upload_keystore.sh`. Without that file they fall back to the debug key, which Google Play rejects.

---

## 11. Dependency Inventory

| Package | Version | Purpose |
|---|---|---|
| `provider` | ^6.1.1 | Reactive state management (ChangeNotifier) |
| `shared_preferences` | ^2.2.2 | On-device key-value persistence |
| `google_fonts` | ^8.1.0 | Space Grotesk typography, loaded only from `assets/fonts/` (runtime fetching disabled) |
| `intl` | ^0.20.2 | Date/number formatting, localization |
| `csv` | ^8.0.0 | CSV parsing for historical import |
| `file_picker` | ^11.0.2 | Cross-platform file selection dialog |
| `fl_chart` | ^1.2.0 | Bar and pie charts on the Stats screen (monthly spend, spend-by-fuel-type) |
| `cupertino_icons` | ^1.0.6 | iOS-style icon set |
| `flutter_lints` | ^6.0.0 | Dev: lint rules |
| `mocktail` | ^1.0.4 | Dev: test mocking |

No network packages. No analytics SDKs. No crash reporting SDKs.

---

## 12. Testing Strategy

### Test Coverage Map

| Layer | Test File | Key Scenarios |
|---|---|---|
| `FillRecord` model | `test/models/fill_record_test.dart` | Distance, mileage, volume, days calculations |
| `FuelType` model | `test/models/fuel_type_test.dart` | ID normalization, serialization, per-type currency round-trip |
| `Vehicle` model | `test/models/vehicle_test.dart` | Equality, serialization |
| `MaintenanceRecord` | `test/models/maintenance_record_test.dart` | Due status, scheduleKey |
| `RecordsProvider` | `test/providers/records_provider_test.dart` | Analytics, filtering, CRUD, fuel-type currency resolution |
| `ImportService` | `test/services/import_service_test.dart` | Date format variants, edge cases |
| `CurrencyUtils` | `test/utils/currency_utils_test.dart` | Decimal places, formatting |
| `StorageService` | `test/services/storage_service_test.dart` | Per-fill price backfill migration |
| Log entry screen | `test/screens/log_entry_screen_test.dart` | Fuel and service save, presets, edit mode |
| Stats screen | `test/screens/stats_screen_test.dart` | Stat sections render without errors |
| `AppTheme` | `test/theme/app_theme_font_test.dart` | Bundled font loads with runtime fetching disabled |
| Mark done | `test/screens/mark_done_test.dart` | Follow-up service from Home and Services clears the alert |
| `service_interval` | `test/utils/service_interval_test.dart` | Month arithmetic for reminders |

### Running Tests

```bash
flutter test              # all tests
flutter test --coverage   # with coverage report
flutter analyze           # static analysis
dart format lib test      # format before commit
```

---

## 13. Directory Reference

```
petrol_log/
├── lib/
│   ├── main.dart                        # App entry: ChangeNotifierProvider + MaterialApp
│   ├── models/
│   │   ├── fill_record.dart             # Fuel fill event
│   │   ├── fuel_type.dart               # Fuel type with price and currency
│   │   ├── vehicle.dart                 # Vehicle entity
│   │   └── maintenance_record.dart      # Service/maintenance event
│   ├── providers/
│   │   └── records_provider.dart        # Central state (about 1200 lines)
│   ├── services/
│   │   ├── storage_service.dart         # SharedPreferences CRUD + migrations
│   │   └── import_service.dart          # CSV import with file picker
│   ├── screens/
│   │   ├── splash_screen.dart
│   │   ├── home_screen.dart             # Vehicle logbook dashboard + combined timeline
│   │   ├── log_entry_screen.dart        # Unified Log: fuel/service, create/edit
│   │   ├── add_vehicle_screen.dart
│   │   ├── edit_vehicle_screen.dart
│   │   ├── vehicles_screen.dart
│   │   ├── maintenance_screen.dart
│   │   ├── stats_screen.dart
│   │   └── settings_screen.dart
│   ├── widgets/
│   │   ├── record_card.dart             # Fuel log display card
│   │   ├── glass_panel.dart             # Glassmorphism container
│   │   └── repeat_reminder_fields.dart  # "Remind me again" interval choices
│   ├── theme/
│   │   └── app_theme.dart               # Material 3 light/dark themes
│   └── utils/
│       ├── currency_utils.dart          # Currency decimal handling
│       └── service_interval.dart        # Month arithmetic for reminders
├── test/                                # Mirrors lib/ structure
│   ├── models/
│   ├── providers/
│   ├── screens/
│   ├── services/
│   ├── theme/
│   └── utils/
├── assets/                             # App icons, branding and the bundled font (fonts/)
├── tools/
│   ├── generate_app_store_assets.py    # Icon and launch image generator
│   └── create_upload_keystore.sh       # Google Play upload key (run by the owner)
├── output/app_store/                   # App Store icons, screenshots, listing text
├── output/play_store/                  # Google Play graphics, listing and console steps
├── android/ ios/ macos/ web/           # Platform-specific native config
├── docs/
│   ├── index.html                      # GitHub Pages product landing page
│   ├── privacy.html                    # Public privacy policy URL
│   ├── support.html                    # Public app support URL
│   ├── terms.html                      # Terms of use
│   ├── data-control.html               # Local data deletion / privacy choices
│   ├── 404.html                        # GitHub Pages not-found page
│   ├── robots.txt
│   ├── sitemap.xml
│   ├── assets/                         # Site CSS, app icon, store screenshots
│   ├── specs/                          # Feature specs
│   ├── superpowers/plans/              # Implementation plans
│   └── ARCHITECTURE.md                 # This file
├── okf/                                # Agent-facing documentation bundle
├── pubspec.yaml
├── analysis_options.yaml
├── AGENTS.md                           # Repo guidelines for AI agents
├── CLAUDE.md                           # Instructions for Claude: constraints and doc rules
└── README.md                           # Product overview
```

---

## Changelog

| Date | Version | Change |
|---|---|---|
| 2026-12-12 | 1.0.0+13 | Service logging: repeat-interval reminders, "Mark done" on due items, failed saves reveal their error, Services screen keeps the chosen vehicle. |
| 2026-12-12 | 1.0.0+13 | Brought the testing strategy and directory reference up to date with the code. |
| 2026-12-12 | 1.0.0+13 | Google Play prep: Android application ID `com.siddhu.petrollog`, upload-key signing, adaptive launcher icon, Space Grotesk bundled with runtime font fetching disabled. |
| 2026-12-05 | 1.0.0+13 | App Store release prep: iOS minimum raised to 15.0 (required by Xcode 27.2), light-mode status bar fix in `AppTheme`, mock screenshots replaced by real simulator captures, screenshot and listing generation removed from the asset script. |
| 2026-06-21 | 1.0.0+3 | Added per-fill pricing: `FillRecord.pricePerLiter` (nullable), an editable Price/litre field on the Log screen (defaulted from the last fill), `getFuelPriceForRecord` now prefers the per-fill price, and `_migrateFillRecordPrices` freezes legacy volumes. Kills the recurring "edit price in Settings" tax and stops price edits rewriting historical volumes. |
| 2026-06-21 | 1.0.0+3 | Surfaced this month's spend on the Home care panel (replacing the log-entry count). |
| 2026-06-21 | 1.0.0+3 | Unified the fuel and maintenance entry screens into one `LogEntryScreen` (Fuel/Service toggle, create/edit, smart defaults); removed the three old entry screens (11→9 screens); added `lastFuelTypeIdForVehicle`/`lastServiceTypeForVehicle` provider helpers. |
| 2026-06-21 | 1.0.0+3 | Expanded the Stats screen with spending, cadence, spend-by-fuel-type, refill forecast, and cost-of-ownership panels; extended `getOverallStats` outputs and added the `fl_chart` dependency. |
| 2026-05-13 | 1.0.0+3 | Added fuel-type-level currency support for pricing, persistence, and fuel record displays. |
| 2026-05-03 | 1.0.0+3 | Added GitHub Pages product website with privacy, support, terms, and data-control pages for app store review. |
| 2026-05-01 | 1.0.0+3 | Fixed maintenance due status so newer service entries supersede older overdue schedules. |
| 2026-04-30 | 1.0.0+3 | Reframed the product as Vehicle Logbook with a maintenance-first home workflow, one Log Activity entry point, and a combined service/fuel timeline. |
| 2026-02-21 | 1.0.0+3 | Fixed Mermaid syntax in “App Startup Sequence” by replacing a semicolon-delimited action label with parser-safe wording. |
| 2026-02-21 | 1.0.0+3 | Fixed Mermaid C4 syntax in §4b and §4c by converting multiline `Component(...)` declarations to single-line statements and normalizing special symbols for parser compatibility. |
| 2026-02-21 | 1.0.0+3 | Fixed Mermaid C4 container/component syntax by putting `Container(...)`, `ContainerDb(...)`, and `Component(...)` definitions on single lines for parser compatibility. |
| 2026-02-21 | 1.0.0+3 | Initial architecture document created. Covers C4 L1–L3, ERD, data flow, navigation, persistence, analytics, platform matrix. |
