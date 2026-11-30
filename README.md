# Macro Tracker

A local-first Flutter nutrition diary for Android and iOS. Personal targets, food logs and measurements live on the device. The interface uses native system type, flat colors and Material controls.

## Run

Install Flutter 3.38.5 (Dart 3.10) and Python 3.9+. Configure the Android SDK or, on macOS, Xcode. From the repository root:

```sh
python tool/bootstrap.py
flutter pub get
flutter run
```

The bootstrap generates the standard Android and iOS runners using the installed Flutter SDK. It can be run again safely. Device builds use the package identifier prefix `app.macrotracker`. Run `flutter analyze`, `flutter test`, then `flutter build apk --release --split-per-abi` for smaller architecture-specific Android releases. Distribution requires your own signing configuration.

## Milestones

- Set up the mobile project, reproducible native runner generation and release verification workflow.
- Bundle 8,790 searchable USDA Standard Reference foods, including calories, protein, carbohydrate, fat, fiber, sodium and available household portion weights. The bootstrap builds a compact SQLite asset locally from the checked-in extract.

## Data sources

The offline catalog uses USDA National Nutrient Database for Standard Reference, Release 28. Values are per 100 g of edible portion. Food forms such as cooked, dry and raw are separate records. Blank optional nutrients mean unreported. Household measures refer to the weight shown. USDA abbreviations are retained. [USDA documentation](https://www.ars.usda.gov/ARSUserFiles/80400525/Data/SR/SR28/sr28_doc.pdf) · [Exact source CSV blob](https://api.github.com/repos/wcedmisten/foodFinder/git/blobs/d101f43e92d68f3539607c0a41863d9c1e80af83)

Open Food Facts product lookups send only the requested barcode to its public HTTPS API. Product data is contributor-maintained and available under the [Open Database License](https://opendatacommons.org/licenses/odbl/1-0/). Compare packaged food values with the label. [Open Food Facts](https://world.openfoodfacts.org/)
- Add SQLite storage for dated meal entries, personal targets, weight history, favorites and reusable foods. Catalog searches stay offline. Explicit barcode lookups validate label units, use HTTPS and limit response size and request frequency.
- Add offline food search, favorites and recent foods, manual barcode entry, custom foods and a portion editor with household measures and live nutrient totals.

## Version 1

- Diary. Pick a day, add a food to a meal, enter grams or select a household measure, and see the portion's nutrition before saving. Tap an entry to change its amount or meal. Favorite frequent foods, copy a whole meal to another day or save a meal as a reusable recipe using its final cooked weight.
- Daily targets. Set manual calorie and macro goals. The diary shows consumed amounts, remaining energy and progress toward each gram target.
- Progress. See seven calendar days of intake, averages across logged days, dated weigh-ins and a seven-day weight mean. Missing days are explicitly marked.
- Future plans. A dedicated tab lists adaptive expenditure and coaching, camera and AI logging, recipe import, regional catalog expansion, broader nutrient and habit tracking, body measurements, integrations and data portability. This is an independently developed tracker.

The app follows system light/dark appearance. No account, analytics SDK, downloaded fonts or advertising libraries are required. Diary data uses the platform application sandbox and SQLite. There is no app-level database encryption. Backups follow platform policy; Android app backup is disabled. Uninstalling can remove diary history.

## Verification

GitHub Actions runs Flutter analysis and widget tests, builds per-architecture Android APKs, and compiles the iOS simulator target. An Android emulator installs the x86_64 release APK, searches the bundled catalog, logs a portion, restarts the process and checks that the entry survived. Device checks also exercise Progress and Future plans and attach screenshots to the run. The APKs use the generated runner's development signing configuration for evaluation.

## Package scanning

Use **Scan** to read a barcode with the camera or **Type barcode** to enter it manually. The app asks you to confirm the number before contacting Open Food Facts. Camera images are processed on-device. On Android, Google Play Services downloads the scanning model on first use to keep the APK smaller.

## Review and data integrity

The first independent mobile engineering review scored version 1 **6/10**. It identified stale barcode values, uncertain mass/volume units, and editable portion rounding. Schema version 2 snapshots the accepted food label on every diary entry. Existing entries are migrated in the database-open transaction, and meal copies retain the original nutrient values. Barcode lookup requires corroborating mass units. Editing a portion preserves its stored decimal precision.

Deleting the last log of an unfavorited food removes its cached personal record. Diary settings can clear all personal records after confirmation. Progress queries load on demand. Search errors are announced to accessibility services and favorite actions identify the food.

The storage regression suite uses disposable SQLite databases to exercise schema migration, label revisions, fractional portions, copied meals, missing days and deletion. The iOS simulator also exercises the offline search-to-diary workflow. Run desktop Flutter tests with SQLite available on the host; the phone app uses its platform database.

The desktop storage tests constrain sqlite3 to the adapter's compatible 2.x API. Phone builds use platform SQLite.

The **Mobile verification** commit status links each tested revision to its Android APKs, emulator screenshots, and iOS results.
