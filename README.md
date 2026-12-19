# Macro Tracker

Macro Tracker is a local-first Flutter app for planning meals, logging what you ate and tracking calorie and macro targets on Android and iOS.

## Version 1.4

[Download Android beta APKs](https://github.com/ash-heinz/macro-tracker/actions/runs/50550102567/artifacts/17334424780) · [Mobile verification](https://github.com/ash-heinz/macro-tracker/actions/runs/50550102567) · [Tested source](https://github.com/ash-heinz/macro-tracker/commit/19cebf247b22d8d99b9b77e5b522334acf4a11ae)

Flutter analysis, 28 regression tests, Android emulator checks and the iOS simulator flow passed. The first iOS run reported an active accessibility handle at teardown. A fresh simulator run passed on the same commit. Physical-device accessibility testing remains open. The ARM64 evaluation APK is 19.2 MB. This update adds no runtime dependencies.

The new Figma layout brings the daily total, target ring and meal shortcuts together. Planner uses the same macro bars and shows a subtotal for each meal. The design uses system fonts and Flutter controls with light and dark palettes.

- **Diary → Quick add** records the totals for one portion. Choose a meal and optional name. Enter macros to calculate energy or type calories last to override. Blank macros count as zero. Tap an entry to edit it. Quick entries stay out of the searchable catalog.
- **Diary → Add several** queues portions across meals for the selected day. Check **Review**, then **Log selected** to save them together. The plan checklist stays separate. Dietary filters still apply to Planner suggestions and searches.
- **Progress → Calorie history** compares 7, 30 or 90 days ending on the selected date. Tap a bar, drag across the chart or use the arrows to inspect calories and macros. Averages count logged days only.
- **Food streak** counts consecutive days with diary entries ending on the selected date, including quick entries. Water, weigh-ins and unchecked plan items do not count. The streak can extend beyond the chart.

## Version 1.3

[Download Android beta APKs](https://github.com/ash-heinz/macro-tracker/actions/runs/47788549922/artifacts/16046211512) · [Android and iOS verification](https://github.com/ash-heinz/macro-tracker/actions/runs/47788549922)

| Feature | How to use it |
| --- | --- |
| Save a personal food | In **Planner → Add to my foods**, enter a name and nutrition per 100 g. From a meal’s **Add food** screen, the same button lets you choose a portion immediately after saving. The food remains available in both Diary and Planner if you cancel the portion or remove the plan. |
| Use saved foods with filters | Under **Dietary compatibility**, select the restrictions you have checked against the label. Filtered plan searches include a personal food only when you have confirmed every active restriction. |
| Link a barcode | Enter the package number when creating the food or use **Edit linked barcode** on its portion screen. Diary resolves linked numbers locally when scanned or typed. Planner also accepts the number in food search. Clear the linked number to remove the association. |
| Add several foods to a plan | Choose **Add several foods** under a meal. Set the grams and tap **Queue portion** for each food. **Review** lets you remove portions before **Add selected to plan** saves them together. |

Flutter analysis and all 24 regression tests passed. Android and iOS exercised creating a personal food, retrieving it by barcode with a vegan filter, queuing it alongside a USDA food and looking it up again from Diary. The ARM64 beta APK is 19.2 MB. This release adds no runtime dependencies.

## Version 1.2

[Download Android beta APKs](https://github.com/ash-heinz/macro-tracker/actions/runs/47776985121/artifacts/16041142665) · [Verified mobile build](https://github.com/ash-heinz/macro-tracker/actions/runs/47776985121)

| Task | Where to find it |
| --- | --- |
| Calculate targets | In **Diary → Calorie calculator**, enter body details, activity and a goal. Review the estimate, then apply it as the daily default or for the selected date. |
| Edit targets manually | Tap the target control in Diary. Changing protein, carbohydrate or fat recalculates the calorie field. You can enter a calorie value directly. Diary shows intake, the active target and calories remaining. The default and date override are labeled separately. |
| Make a plan | In **Planner**, create a dated plan, apply dietary filters and use **Add food** or **Smart add** under a meal. Edit portions before logging them. |
| Follow a plan | Tap **Use plan in diary**. In Diary, check a portion when you eat it, tap the checked food to correct its weight or meal, or use its swap button for a substitution. Unchecking removes its linked entry. Each portion counts toward intake once. |
| Reuse a plan | On an unplanned Diary date, **Choose saved plan** creates an unchecked copy. The picker names the destination date. Browsing saved plans from Planner opens the original date for editing. Existing v1.1 checklists appear in Diary after upgrade. |
| Change the meal count | **Manage meals** in Diary or Planner adds or removes named meals for the selected date. When removing a meal, choose where to move its foods. A plan copy preserves the destination’s configured meal order and spelling, then adds missing source meals. |
| Track water | At the end of Diary, add 250 mL or enter the exact daily total. Enter zero to clear the day. Water tracking works offline and is included in **Clear all personal data**. |
| Track progress | **Progress** shows 7, 30 or 90 days of intake, averages on logged days, dated weights and a seven-day weight mean. **Future plans** lists the remaining roadmap. |

### How estimates and Smart add work

The calculator uses Mifflin–St Jeor resting energy multiplied by the selected activity factor. The app uses a 10% adjustment for loss or gain and a starting energy split of 20% protein, 50% carbohydrate and 30% fat. Macro grams are rounded individually. The calculator is designed for adults and excludes pregnancy, breastfeeding and clinical nutrition planning from its intended use. Body measurements entered here last only for the current calculator session. [Resting energy equation](https://pubmed.ncbi.nlm.nih.gov/2305711/) · [Adult macro ranges](https://www.nationalacademies.org/read/10925/chapter/25) · [Adult planning scope](https://www.niddk.nih.gov/health-information/weight-management/body-weight-planner)

Smart add runs on-device. It ranks starter portions of 41 meal staples by the remaining calorie, protein, carbohydrate and fat budget for a meal. Starting shares are 25% for breakfast, 30% each for lunch and dinner, and 15% for snacks. Custom layouts normalize those shares across the meals present. Logged and planned portions count once. Suggested portions fit the remaining meal calorie budget. Without daily targets it offers typical portions. Suggestions exclude duplicate foods in a meal. Users choose the suggestion and can edit its portion before adding it.

Unrestricted manual search uses all 8,790 offline USDA records and saved foods. With restrictions active, search includes 248 reviewed USDA preparations and personal foods explicitly confirmed for every selected restriction. Unclassified products and recipes are hidden. Supported filters include vegetarian, vegan, milk, eggs, gluten, soy, peanuts, tree nuts, fish, shellfish and sesame. Ingredient classification cannot establish cross-contact or individual product safety. Check actual packaging when allergies matter.

### Diary and privacy

The diary supports gram portions, USDA household measures, favorites, recent foods, custom foods, barcode lookups, meal copies and reusable recipes based on cooked yield. Each logged portion retains its accepted nutrition values when a packaged food label changes. The app stores plans, targets, dietary filters, weigh-ins and entries in a local database. Operating-system backups may include this database on iOS. **Clear all personal data** includes the planner.

## Data and privacy

Each USDA record describes 100 g of edible portion. Raw and cooked forms have separate records. Blank optional nutrients mean unreported. Available household measures include gram weights. The catalog contains 8,790 distinct records and its SQLite asset is approximately 1.5 MB. [USDA SR28 documentation](https://www.ars.usda.gov/ARSUserFiles/80400525/Data/SR/SR28/sr28_doc.pdf) · [Source CSV blob](https://api.github.com/repos/wcedmisten/foodFinder/git/blobs/d101f43e92d68f3539607c0a41863d9c1e80af83)

When a user confirms a lookup and no personal food matches the barcode, the app sends it to Open Food Facts over HTTPS. Contributor-maintained label data is available under the Open Database License. The parser checks mass units before offering a gram portion. The camera processes images on the device. On Android, Google Play Services downloads the scanner model on first use and ML Kit can send operational metrics. Manual barcode entry remains available. [Open Food Facts](https://world.openfoodfacts.org/) · [ODbL](https://opendatacommons.org/licenses/odbl/1-0/) · [ML Kit data disclosure](https://developers.google.com/ml-kit/android-data-disclosure)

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

Three review-and-fix rounds for **v1.2** scored 7/10 on the starting version, then 8/10 and 8.25/10. The final independent code review scored **8.6/10**. The fixes addressed target scope, checked portions, cross-date copies, meal-name collisions, accessibility labels and Android backup configuration. [Reviewed source](https://github.com/ash-heinz/macro-tracker/commit/8920fed25f1390bc99b35bf178d0366d99857074)

The verified build passed Flutter analysis and 21 regression tests. Android and iOS exercised plan creation, cross-date selection, check-off, replacement, editing grams, changing meal count and water persistence. The Android release smoke test also checked a real process restart, and CI inspected the packaged backup setting. The ARM64 evaluation APK is 19.1 MB. Physical-phone VoiceOver, TalkBack and camera checks remain open. [Build and device results](https://github.com/ash-heinz/macro-tracker/actions/runs/47776985121)

The independent **v1.0** beta reviews scored 6/10, 8/10 and 9/10 across the initial release and two reworks. They covered the diary, security, accessibility, duplication and storage integrity. Physical camera behavior, large-text screen-reader use and store signing remain hands-on release checks. [Reviewed v1.0 source](https://github.com/ash-heinz/macro-tracker/commit/8a8be4b5432af008c0c9ff439f32c055cfd26641) · [v1.0 mobile acceptance](https://github.com/ash-heinz/macro-tracker/actions/runs/46458107822)

Version 1.1 passed Flutter analysis, all 14 Flutter tests, Android release-emulator logging and restart checks, and the iOS simulator integration flow. The iOS check created a vegan diet plan, logged a suggested portion, replaced it and verified the new food in the diary. The ARM64 evaluation APK is 19.0 MB. Physical-device testing and signed store distribution remain outstanding.
