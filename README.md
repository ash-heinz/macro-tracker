# Macro Tracker

Macro Tracker is a local-first Flutter app for planning meals, logging what you ate and tracking calorie and macro targets on Android and iOS.

## Version 1.2

Manual target editing recalculates calories as you change protein, carbohydrate or fat. You can also enter calories directly. Diary shows the saved calorie target alongside intake and remaining calories.

In Diary or Planner, **Manage meals** changes the selected date’s meal count and names. Removing a meal moves its portions to the meal you choose. Copies include the source meal layout. Dates with a customized layout keep their meal order and gain any missing meals from the plan. Meal names match regardless of capitalization. The picker names the destination date when making a copy and says **Open a dated plan** when browsing in Planner. Smart add distributes the target across the current meals.

Build the dated plan in **Planner**, then tap **Use plan in diary**. Its portions appear in Diary under their meals. Check or uncheck what you ate and tap the swap button for a substitution. Tap a checked food to correct its grams or meal. The same portion contributes to intake once. On an unplanned day use **Choose saved plan** for a fresh checklist. Existing v1.1 checklists are selected automatically on upgrade.

**Water** is now available at the end of each day’s Diary. Tap **Add 250 mL** or **Edit water total** to enter an exact amount or clear it. Water tracking works offline and is included in **Clear all personal data**.

Diary reads plan links, logged portions and the active target together in a single SQLite transaction. Smart add counts diary entries and unchecked plan items once and offers portions within the remaining meal calorie budget. Editing a planned portion retains its food. Daily default and date-specific targets are labeled in Diary and Planner. The calculator opens with the date scope selected when that date already has an override.

Upgrade coverage includes existing v1.1 checklists with checked portions and nonstandard meal names. The shared mobile acceptance flow exercises manual calorie recalculation, adding and removing meals, copying a plan to another date, correcting a checked portion and saving water. The Android release smoke test force-stops the app and checks that water persists only on its selected date. Logged meal copies and plan copies share the same case-insensitive destination naming rule. CI also checks the backup setting in the packaged Android manifest.

## Version 1.1

[Download Android beta APKs](https://github.com/ash-heinz/macro-tracker/actions/runs/47769845608/artifacts/16038420319) · [Passing Android and iOS checks](https://github.com/ash-heinz/macro-tracker/actions/runs/47769845608)

| Task | Where to find it |
| --- | --- |
| Estimate daily intake | In **Diary → Calorie calculator**, enter age, height, weight, the sex used by the equation, activity level and a loss, maintenance or gain goal. Review the energy and macro estimates before tapping **Use as targets**. |
| Set targets | Apply the calculation as the daily default or for the selected date. Manual target editing supports both scopes. Select **Use daily default for this date** to remove an override. |
| Create a diet plan | In **Planner**, choose a date, name the plan and build breakfast, lunch, dinner and snacks. **Add food** searches the local catalog. **Smart add** suggests foods and portions for the selected meal. |
| Follow a plan | Check a portion when eaten. It creates one diary entry. Unchecking removes that entry. **Replace food** updates the linked diary entry if the item was already checked. |
| Reuse a plan | Use the folder button to browse saved plans. Rename or delete a plan in its menu. **Copy plan to date** creates an unchecked copy and protects existing plans on the destination date. |
| Apply dietary restrictions | Open **Dietary filters** in Planner. Preferences apply to manual search, Smart add and substitutions. Existing incompatible items are flagged before logging. |
| Track progress | Diary shows calorie and macro progress. Progress shows seven days of intake, averages on logged days, dated weights and a seven-day weight mean. |
| Explore future features | The **Future plans** tab lists adaptive coaching, AI logging, expanded nutrients, recipe import, integrations, backup and other deferred work. |

### How estimates and Smart add work

The calculator uses Mifflin–St Jeor resting energy multiplied by the selected activity factor. The app uses a 10% adjustment for loss or gain and a starting energy split of 20% protein, 50% carbohydrate and 30% fat. Macro grams are rounded individually. The calculator is designed for adults and excludes pregnancy, breastfeeding and clinical nutrition planning from its intended use. Body measurements entered here last only for the current calculator session. [Resting energy equation](https://pubmed.ncbi.nlm.nih.gov/2305711/) · [Adult macro ranges](https://www.nationalacademies.org/read/10925/chapter/25) · [Adult planning scope](https://www.niddk.nih.gov/health-information/weight-management/body-weight-planner)

Smart add runs on-device. It ranks starter portions of 41 meal staples by the remaining calorie, protein, carbohydrate and fat budget for a meal. Starting shares are 25% for breakfast, 30% each for lunch and dinner, and 15% for snacks. Without daily targets it offers typical portions. Suggestions exclude duplicate foods in a meal. Users choose the suggestion and can edit its portion before adding it.

Unrestricted manual search uses all 8,790 offline USDA records and saved foods. With one or more restrictions active, search draws from 248 reviewed USDA preparations and excludes unclassified products and recipes. Supported filters include vegetarian, vegan, milk, eggs, gluten, soy, peanuts, tree nuts, fish, shellfish and sesame. Ingredient classification cannot establish cross-contact or individual product safety. Check actual packaging when allergies matter.

### Diary and privacy

The diary supports gram portions, USDA household measures, favorites, recent foods, custom foods, barcode lookups, meal copies and reusable recipes based on cooked yield. Each logged portion retains its accepted nutrition values when a packaged food label changes. The app stores plans, targets, dietary filters, weigh-ins and entries in a local database. Operating-system backups may include this database on iOS. **Clear all personal data** includes the planner.

## Data and privacy

Each USDA record describes 100 g of edible portion. Raw and cooked forms have separate records. Blank optional nutrients mean unreported. Available household measures include gram weights. The catalog contains 8,790 distinct records and its SQLite asset is approximately 1.5 MB. [USDA SR28 documentation](https://www.ars.usda.gov/ARSUserFiles/80400525/Data/SR/SR28/sr28_doc.pdf) · [Source CSV blob](https://api.github.com/repos/wcedmisten/foodFinder/git/blobs/d101f43e92d68f3539607c0a41863d9c1e80af83)

A user-confirmed barcode is sent to Open Food Facts over HTTPS. Contributor-maintained label data is available under the Open Database License. The parser checks mass units before offering a gram portion. The camera processes images on the device. On Android, Google Play Services downloads the scanner model on first use and ML Kit can send operational metrics. Manual barcode entry remains available. [Open Food Facts](https://world.openfoodfacts.org/) · [ODbL](https://opendatacommons.org/licenses/odbl/1-0/) · [ML Kit data disclosure](https://developers.google.com/ml-kit/android-data-disclosure)

Meals, goals, favorites and weights live in the app's sandboxed SQLite database. Each entry keeps a snapshot of its accepted label. Copied meals retain those values when a packaged food changes. Deleting the last entry for an unfavorited food removes its cached record. Upgrades clean older orphan records. Diary settings can clear all personal records after confirmation. Bootstrap sets Android app backup to disabled for both new and existing generated runners. The app has no account or app-level database encryption. Uninstalling can remove diary history.

## Run and test

Install Flutter 3.38.5, Python 3.9+ and the Android SDK or Xcode. From the repository root:

```sh
python tool/bootstrap.py
flutter pub get --enforce-lockfile
flutter run
```

Bootstrap builds the offline SQLite catalog and materializes the platform runners. The Android application ID is `app.macrotracker.macro_tracker`. The app uses development signing for evaluation APKs. Store releases require separate signing credentials.

```sh
flutter analyze
flutter test
flutter build apk --release --split-per-abi
```

Regression coverage includes calculator inputs and explicit target application, date overrides, all 11 filters, exact USDA IDs, concurrent check-offs, replacement, deletion, upgrades, plan copies and persistence across restarts. The Android emulator exercises food logging and relaunch. Native XCTest runs the iOS Flutter integration flow.

## Review history

The independent **v1.0** beta reviews scored 6/10, 8/10 and 9/10 across the initial release and two reworks. They covered the diary, security, accessibility, duplication and storage integrity. Physical camera behavior, large-text screen-reader use and store signing remain hands-on release checks. [Reviewed v1.0 source](https://github.com/ash-heinz/macro-tracker/commit/8a8be4b5432af008c0c9ff439f32c055cfd26641) · [v1.0 mobile acceptance](https://github.com/ash-heinz/macro-tracker/actions/runs/46458107822)

Version 1.1 passed Flutter analysis, all 14 Flutter tests, Android release-emulator logging and restart checks, and the iOS simulator integration flow. The iOS check created a vegan diet plan, logged a suggested portion, replaced it and verified the new food in the diary. The ARM64 evaluation APK is 19.0 MB. Physical-device testing and signed store distribution remain outstanding.
