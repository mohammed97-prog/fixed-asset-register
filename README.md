# fixed-asset-register

Keeps a bank's fixed asset register and runs the monthly depreciation.

## Status

The depreciation and reporting logic is finished: 103 tests cover it and pass
with `flutter test`. The Flutter app on top of it is built and runs:
the three tabs below were built and opened in a browser from this source, and
the add asset dialog was used.

The register lives in memory, so assets entered in the app last until the app
closes.

## What works now

- Straight line and reducing balance depreciation, the two methods used for
  furniture, equipment and vehicles
- The first month is charged for the days the asset was held, so an asset
  bought on the 16th carries about half a month
- The useful life is a cap. Whichever method is used, the last month of the
  life absorbs whatever is still above the salvage value, so the schedule ends
  exactly on the salvage value and no cost is left on the books. Reducing
  balance follows its rate for the months before that, which is why its final
  charge can be larger than the one before it
- Net book value of an asset on any date, with the month of the date charged
  for the days held, so the figure for the 2nd of a month is two days into
  that month's depreciation
- Register report: cost, depreciation to date and net book value per asset,
  with totals, as a fixed width text table
- Depreciation schedule per asset, and a CSV export of it for the finance team
- The depreciation journal for a month: what each asset carries that month and
  the total to post, as a CSV, for the entry to the expense account
- Gain or loss on disposal, measured against the book value on the sale date:
  the month of the sale carries only the days the asset was held
- Branch on every asset, and a transfer that moves one to another branch with
  the day it moved recorded. The cost, the life and the depreciation carry on
  unchanged, because nothing was bought or sold
- The asset code is unique: adding a second asset with a code already in the
  register is refused, and an edit cannot take another asset's code, because
  the code is what the register, the reports and the journal identify it by
- A search on the Assets tab that narrows the list by code or name and says
  how many of the register's assets match, without changing what the register
  holds or totals
- The disposals as CSV, one line per asset sold with the book value on the
  sale date, the proceeds and the gain or loss, then a total line
- A branch filter on the Register tab: pick a branch and the register, its
  totals, its branch card, its CSV and the monthly journal narrow to that
  branch, with the same figures the full register shows for it
- The whole year's depreciation as CSV, one line per asset per month it
  carries a charge and a total line for each month, so the year can be read or
  imported in one file
- The register as CSV with the branch column, cost, depreciation to date and
  net book value per asset, then a total line, with a copy button
- What finishes its life in the next twelve months: the assets whose last
  month falls in the window, soonest first, each with that month and the
  depreciation still to write off before it, and the total. It is the figure a
  finance team sets the year's charge from, and the one the register cannot
  give, because a book value says what is left rather than how much of it is
  still to come
- What is still on the register with nothing left to depreciate: the assets
  whose last charge fell before the report month, with their cost and what they
  are worth now, soonest finished first, narrowed by the branch filter like the
  rest of the register. They carry nothing in the journal, so the only thing
  keeping them in the register is a disposal decision nobody has taken
- The assets carrying no charge as CSV, one line per asset with the branch,
  the last month it carried a charge, the cost and what it is worth now, then a
  total line, with a copy button on the card: the list a disposal decision is
  taken from, in the form it is signed off in
- The register text report carries the salvage values as their own line above
  the total, the floor the book value stops at
- The printed table ends by saying how many assets have nothing left to
  charge, so a finished asset is not read as a missing one
- The still-to-charge figures as CSV, one line per asset with its branch and
  the amount, then the total, for the budget file
- A printed "Depreciation still to charge" table, one line per asset with its
  branch and what it still has to charge, then the total, for the budget file
- The branch CSV carries a still_to_charge column for each branch and in its
total line, so the remaining depreciation can be read per branch
- The register CSV carries a still_to_charge column for each asset and in its
total line, so the export answers the same question the screen does
- A "Still to charge" figure at the top of the Assets tab: the remaining
  depreciation of every asset added up, which is the charge the register
  commits the branch to over the rest of each asset's life
- On the schedule tab, how many months of charge the asset still carries and
  what that charge comes to, or that it is fully depreciated: the book value
  says what is left on the books, this says what the remaining months still
  take
- The branch transfers as CSV, one line per move with the asset, the two
  branches and the day, with a copy button on the transfers card: the trail an
  audit asks for when the question is which branch held an asset and when it
  left
- The book value by branch as CSV, one line per branch with the count, the
  cost and the net book value, then a total line that agrees with the register,
  with a copy button beside the branch card
- Book value by branch: how many assets each branch holds, what they cost and
  what they are worth at the report date, with a total row that agrees with the
  register. A transfer moves an asset from one branch line to another and
  leaves the total where it was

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
  loss. The row's menu also moves an asset to another branch, which records the
  move under "Moved between branches" and leaves every figure alone.
- **Register** shows the register at any date you pick, with a total line, the
  fixed width report text with a copy button, and the depreciation journal for
  that month with its total and a copy button.
- **Schedule** shows what the register finishes depreciating over the next
  twelve months, the month by month depreciation of one asset, its CSV with a
  copy button, and what selling it on a chosen date for the proceeds you type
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
flutter pub get
flutter test
```

`test/depreciation_test.dart` and `test/report_test.dart` only use the logic in
`lib/src`, so they also run with `dart test`. `test/disposal_test.dart` loads
the app state, which imports Flutter, so it needs `flutter test`.

## Planned

- Posting the monthly depreciation to the general ledger
- Local storage for the register
