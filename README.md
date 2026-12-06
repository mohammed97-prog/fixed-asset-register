# fixed-asset-register

Keeps a bank's fixed asset register and runs the monthly depreciation.

## Status

The depreciation and reporting logic is finished: 11 unit tests cover it and
pass with the plain Dart SDK. The Flutter screens are not built yet, so there
is no app to open today; the library is used from Dart, as in
`example/main.dart`.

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

## Run it

```
dart run example/main.dart
```

## Run the tests

```
dart pub get
dart test
```

The logic in `lib/src` has no Flutter dependency, so the tests run with the
plain Dart SDK.

## Planned

- Flutter UI to add assets and show the register
- Posting the monthly depreciation to the general ledger
- Transfers of assets between branches
