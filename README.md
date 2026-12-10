# fixed-asset-register

Keeps a bank's fixed asset register and runs the monthly depreciation.

## Status

The depreciation and reporting logic is finished: 11 unit tests cover it and
pass with the plain Dart SDK. The Flutter app on top of it is built and runs:
the three tabs below were built and opened in a browser from this source, and
the add asset dialog was used.

The register lives in memory, so assets entered in the app last until the app
closes.

## What works now

- Straight line and reducing balance depreciation, the two methods used for
  furniture, equipment and vehicles
- The first month is charged for the days the asset was held, so an asset
  bought on the 16th carries about half a month
- Depreciation stops at the salvage value. Straight line clears the last of
  the cost in the final month, so the net book value lands exactly on the
  salvage value
- Net book value of an asset at any date
- Register report: cost, depreciation to date and net book value per asset,
  with totals, as a fixed width text table
- Depreciation schedule per asset, and a CSV export of it for the finance team
- Gain or loss on disposal, measured against the book value on the sale date

## The app

Three tabs:

- **Assets** adds, edits and removes assets and shows the totals for cost,
  depreciation to date and net book value. Each row says how many of the
  asset's months have been charged by the date shown, or that the asset is
  fully depreciated. The dialog takes the code, the name,
  the cost, the salvage value, the useful life in months, the date the asset
  was bought and the method, with the yearly rate for reducing balance.
  Selling an asset from a row's menu asks for the proceeds and the sale date,
  takes the asset out of the register and lists it under "Sold from the
  register" with its book value on that date, the proceeds and the gain or
  loss.
- **Register** shows the register at any date you pick, with a total line, and
  the fixed width report text with a copy button.
- **Schedule** shows the month by month depreciation of one asset, its CSV with
  a copy button, and what selling it on a chosen date for the proceeds you type
  leaves against the book value.

A link ending in `#register` or `#schedule` opens the app on that tab.

## Run the app

The app code lives in `lib/`; the repository keeps no generated platform
folders. Create a runner for your platform once, then run:

```
flutter pub get
flutter create --platforms=web .
flutter run -d chrome
```

## Run the tests

```
dart pub get
dart test
```

The logic in `lib/src` has no Flutter dependency, so the tests run with the
plain Dart SDK. `example/main.dart` uses the same library from a plain Dart
program.

## Planned

- Posting the monthly depreciation to the general ledger
- Transfers of assets between branches
- Local storage for the register
