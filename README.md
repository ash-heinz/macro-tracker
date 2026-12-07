# Macro Tracker

A local-first nutrition diary built with Flutter and Dart for Android and iOS. Search **8,790 foods offline**, scan a packaged food, log a portion and see how the day adds up. The app follows the phone's light or dark appearance and uses system fonts and flat Material controls.

## Version 1

| Screen | Available features |
| --- | --- |
| Diary | Browse past and future dates. Log meals by grams or available household measures. Edit or delete entries, copy a meal to another date, and save a cooked meal as a recipe using the finished weight. |
| Food picker | Search the offline catalog, use favorites and recent foods, create a custom food, or look up a packaged food by camera or typed barcode. Preview energy, macros, fiber and sodium when available. |
| Daily targets | Set personal calorie, protein, carbohydrate and fat goals. See consumed amounts, remaining energy and macro progress. |
| Progress | Review seven calendar days of intake, averages across logged days, dated weigh-ins and a seven-day weight mean. Missing days are marked. |
| Future plans | View deferred features and their scope. These include adaptive coaching and expenditure, AI and voice logging, recipe import, wider regional coverage, micronutrients, measurements, widgets, health integrations and backup. |

## Run locally

Install Flutter 3.38.5, Python 3.9+ and the appropriate Android SDK or Xcode. Run these commands from the repository root.

```sh
python tool/bootstrap.py
flutter pub get --enforce-lockfile
flutter run
```

Bootstrap builds the SQLite catalog from the checked-in extract and generates the standard mobile runners. It preserves existing runner directories and signing configuration. The application identifier is `app.macrotracker.macro_tracker` on Android.

## Data and privacy

Each USDA record describes 100 g of edible portion. Raw and cooked forms have separate records. Blank optional nutrients mean unreported. Available household measures include gram weights. The catalog contains 8,790 distinct records and its SQLite asset is approximately 1.5 MB. [USDA SR28 documentation](https://www.ars.usda.gov/ARSUserFiles/80400525/Data/SR/SR28/sr28_doc.pdf) · [Source CSV blob](https://api.github.com/repos/wcedmisten/foodFinder/git/blobs/d101f43e92d68f3539607c0a41863d9c1e80af83)

A user-confirmed barcode is sent to Open Food Facts over HTTPS. Contributor-maintained label data is available under the Open Database License. The parser checks mass units before offering a gram portion. The camera processes images on the device. On Android, Google Play Services downloads the scanner model on first use and ML Kit can send operational metrics. Manual barcode entry remains available. [Open Food Facts](https://world.openfoodfacts.org/) · [ODbL](https://opendatacommons.org/licenses/odbl/1-0/) · [ML Kit data disclosure](https://developers.google.com/ml-kit/android-data-disclosure)

Meals, goals, favorites and weights live in the app's sandboxed SQLite database. Each entry keeps a snapshot of its accepted label. Copied meals retain those values when a packaged food changes. Deleting the last entry for an unfavorited food removes its cached record. Upgrades clean older orphan records. Diary settings can clear all personal records after confirmation. Android app backup is disabled. The app has no account or app-level database encryption. Uninstalling can remove diary history.

## Build and verification

```sh
flutter analyze
flutter test
flutter build apk --release --split-per-abi
```

GitHub Actions builds architecture-specific Android evaluation APKs and compiles the iOS simulator app. The Android release-emulator check logs a food, force-stops the app, verifies persistence on relaunch and captures the diary and navigation screens. The iOS integration check exercises offline logging on a simulator. Storage regression tests cover schema upgrades, revised nutrition labels, fractional portions, meal copies, missing days and deletion. Desktop tests use SQLite FFI. [Mobile verification runs and artifacts](https://github.com/ash-heinz/macro-tracker/actions/workflows/mobile.yml)

The Android APKs use development signing. Store distribution requires release credentials and a signed iOS device archive. Physical-camera permission and offline-first-use checks, TalkBack, VoiceOver, and profiling on a lower-end handset remain open.

## Independent mobile review

| Review | Score | Outcome |
| --- | --- | --- |
| Initial v1 | 6/10 | Identified stale barcode calories, ambiguous units, editable portion rounding and gaps in device verification. |
| First rework | 8/10 | Approved the offline diary for beta testing after migration and persistence fixes, accessibility improvements, on-demand progress queries and new regression checks. |
| Final rework | 9/10 | Verified separate serving-unit validation, migration cleanup, and locked Android and iOS dependency resolution. |

Follow-up hardening validates serving and package units separately, removes orphaned foods on upgrade and pins dependencies to the tested lockfile. [Initial review revision](https://github.com/ash-heinz/macro-tracker/commit/5cf36e2d75c445312834801ddba53b6ac400a74a) · [Re-reviewed revision](https://github.com/ash-heinz/macro-tracker/commit/13998f271aff41ca8668985b492b9ced6da41f13)

The reviewer scored the [final beta revision](https://github.com/ash-heinz/macro-tracker/commit/8a8be4b5432af008c0c9ff439f32c055cfd26641) **9/10**. The highest remaining gaps are physical-device scanner and accessibility checks, a dedicated direct v2-to-v3 upgrade fixture, and store signing. [Passing Android and iOS acceptance run for the reviewed app](https://github.com/ash-heinz/macro-tracker/actions/runs/46458107822)

Emulator acceptance waits for the device to finish booting and for Android to report activity startup. On Android failures, the job records the synthetic test screen, accessibility tree and app error logs.

The iOS acceptance job uses the native XCTest bridge from Flutter's integration_test package to run the diary flow on a simulator without attaching a Flutter debug session.

Final acceptance passed on Android and iOS: seven Flutter tests, Android APK builds, Android release-emulator logging and persistence after force-stop, and an iOS XCTest that searched, logged a portion and checked Progress. [Download evaluation APKs](https://github.com/ash-heinz/macro-tracker/actions/runs/46458107822/artifacts/15397139258) · [Android emulator screenshots](https://github.com/ash-heinz/macro-tracker/actions/runs/46458107822/artifacts/15398845021)

## Version 1.1 · targets and planning

The diary calculator estimates maintenance from age, height, weight, the selected sex-specific Mifflin–St Jeor equation and an activity multiplier. The app's starting convention is maintenance or a 10% change for loss or gain, with 20/50/30 percent of energy from protein/carbohydrate/fat. These are adjustable estimates. Body details stay in the calculator session. **Use as targets** explicitly saves the result as the daily default or an override for the selected date. Manual target editing supports both scopes.

[Resting energy equation](https://pubmed.ncbi.nlm.nih.gov/2305711/) · [Adult macro ranges](https://www.nationalacademies.org/read/10925/chapter/25) · [Adult planning scope](https://www.niddk.nih.gov/health-information/weight-management/body-weight-planner)

Planner storage keeps a named plan per calendar date, independent of the diary until a food is checked off. Check-off, undo and replacement update the linked diary entry atomically. Removing an already logged checklist row leaves the diary record intact. Copying a plan starts a fresh unchecked checklist. Dietary filters persist on-device. Restricted manual search draws from 248 classified USDA preparations. Smart add uses 41 meal staples with curated portions and meal assignments. Unclassified foods and custom recipes are excluded while filters are active. Classifications describe ingredients and cannot establish factory cross-contact.

**Planner** opens on the selected date. Create a named day, then use **Add food** to browse or **Smart add** for a ranked shortlist with editable portions. With daily targets, smart add ranks foods against the remaining meal calories, protein, carbohydrate and fat. Its starting meal shares are 25% breakfast, 30% lunch, 30% dinner and 15% snacks. Without targets it shows typical portions. Filter choices cover vegetarian, vegan, milk, eggs, gluten, soy, peanuts, tree nuts, fish, shellfish and sesame. The unrestricted picker searches the full offline catalog. Changing filters flags existing incompatible items and requires replacement before a new check-off.

Version 1.1 regression coverage exercises combined dietary filters, ingredient aliases, Smart add eligibility, stale picker results, duplicate check-offs, logged substitutions, diary edits, copied checklists and persistence across restart. The iOS acceptance flow also builds a vegan plan, logs a suggestion and replaces the logged food. Use **Edit daily targets → Use daily default for this date** to remove an override.

Browse saved plans from the folder button in Planner. Each plan can be renamed, copied to an empty date, or deleted without removing consumed foods from the diary.

The calculator UI test verifies that a preview leaves stored targets untouched until **Use as targets** is pressed. Each dietary filter has an exclusion test for a representative food and an unclassified recipe.

UI acceptance scrolls to the result controls before applying a date-specific target on compact screens.

Mobile acceptance selects enabled list rows after search and dismisses the keyboard before confirming portions. The Android harness handles the fresh emulator's Pixel Launcher dialog separately from app failures.

The planner acceptance test waits for named plans and changed checklist counts after SQLite writes before continuing to the next interaction.

The dietary-filter screen keeps **Save filters** in a fixed, safe-area footer while the restrictions list scrolls.

Search and planner refreshes start SQLite reads outside Flutter state-update callbacks. The iOS acceptance test covers typed replacement searches and the resulting diary entry.
