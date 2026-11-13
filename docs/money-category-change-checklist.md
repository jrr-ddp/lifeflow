# Checklist: changing anything about Transaction / category behavior

Read this before changing anything about how a `Transaction` stores or
uses categories (adding a field, changing how a category is assigned,
touching `categorySplits`, etc.). It exists because a single such change
touches ~10 places, and it's easy to update the obvious ones (the model,
the form) while missing the rest silently. Go down the list in order and
check off each row; don't skip a row just because "it probably doesn't
apply" — confirm it, then move on.

## 1. Data model
- [ ] `lib/data/models/transaction.dart` — the field/class itself.
- [ ] Regenerate Isar code: `dart run build_runner build --delete-conflicting-outputs`.
- [ ] New fields are **nullable** (or have a default) so existing on-disk
      records still deserialize — this project has no Isar schema-version
      migration system, see `accountId` on `Transaction`/`Bill`/
      `RecurringTransaction` for the precedent.

## 2. Core pure logic (add here first, not inline in a screen/service)
- [ ] `lib/core/utils/category_allocations.dart` — per-category amount
      breakdown (`categoryAllocationsFor`) and category-reference /
      reassignment logic (`transactionReferencesCategory`,
      `reassignCategoryReferences`). Anything that needs to know "which
      categories does this transaction touch, and for how much" goes
      through here — don't reimplement it inline in Reports, search, or
      category deletion.
- [ ] `lib/core/utils/category_splits_csv.dart` — CSV `CategorySplits`
      column encode/decode (`encodeCategorySplitsCsv` /
      `decodeCategorySplitsCsv`).
- [ ] `lib/core/utils/category_splits_json.dart` — backup JSON
      `categorySplits` encode/decode (`encodeCategorySplitsJson` /
      `decodeCategorySplitsJson`). CSV and JSON backup are **two
      separate serialization formats with their own encode/decode
      functions** — a change to one is not automatically reflected in
      the other. Update and test both.
- [ ] `lib/core/utils/validators.dart` — any new validation rule
      (`Validators.categorySplitTotal` is the existing example);
      reuse it from the UI rather than duplicating the check inline.

## 3. UI — entry points that create/edit a Transaction
- [ ] `lib/features/money/add_transaction_screen.dart` — the full
      Add/Edit form. This is the only place split-category editing lives
      by design (see `docs/` decision below) — Bills, Recurring
      Transactions, and the dedicated Quick Add screen stay
      single-category as templates/shortcuts.
- [ ] `lib/features/money/money_screen.dart`:
  - `_copyTransaction` (Copy button) — must forward every field that
    should survive a duplicate, including `categorySplits` and `date`.
  - `_quickAddTransaction` (the "Tap + to repeat" chips) — same
    prefilled-data path as Copy; keep both in sync.
  - `_buildTransactionTile` / `_showTransactionDetails` — list/detail
    display of whatever the new thing is (e.g. the "+N" split badge and
    per-split breakdown).
  - The search/filter predicate inside `_buildTransactionsList` — uses
    `categoryAllocationsFor`; extend that shared helper rather than the
    filter itself if the matching logic needs to change.
- [ ] `lib/features/money/quick_add_screen.dart` and
      `lib/features/recurring/add_recurring_screen.dart` and
      `lib/features/bills/add_edit_bill_screen.dart` — confirm whether
      the change should reach these too, or stays out of scope (current
      decision: single-category only, deliberately, to limit blast
      radius — revisit this decision explicitly if a change makes it
      feel wrong, don't just silently leave them behind).

## 4. Reports / aggregation
- [ ] `lib/features/money/month_report.dart` — `MonthReport.compute`
      (the Reports tab's totals, category breakdown and month-over-month
      comparison), and anywhere else that sums
      `transaction.amount` by category — must use
      `categoryAllocationsFor`, not `transaction.categoryId`/
      `transaction.amount` directly, or split amounts get
      double-counted or dropped.
- [ ] `lib/features/accounts/account_month_summary.dart` —
      `AccountMonthSummary.compute` (per-account "Where it went" on the
      Accounts page). Also routes through `categoryAllocationsFor`.
- [ ] `lib/features/dashboard/dashboard_breakdown.dart` —
      `buildCategoryBreakdown` powers the Income/Expense summary-card
      breakdown sheet. It already routes through `categoryAllocationsFor`;
      keep it that way. Note it deliberately does **not** filter pending
      (to reconcile with the dashboard card totals, which also don't).
- [ ] Check `lib/features/dashboard/dashboard_screen.dart` for any other
      category-based aggregation (the breakdown sheet aside, none as of
      this writing — re-check, dashboards tend to grow new widgets).

## 5. Data portability — CSV
- [ ] `lib/services/csv_export_service.dart` — `_exportTransactions`
      (column header + row values).
- [ ] `lib/services/csv_import_service.dart` — `_importTransactions`
      (column lookup + row → `Transaction` construction).
- [ ] Both use `lib/core/utils/category_splits_csv.dart` — don't
      re-inline the encode/decode logic.

## 6. Data portability — JSON backup (separate from CSV — do not assume one covers the other)
- [ ] `lib/services/backup_service.dart` — `_transactionToJson` (export)
      and `_jsonToTransaction` (restore).
- [ ] Both use `lib/core/utils/category_splits_json.dart`.
- [ ] Categories are stored **by name** in backup JSON (not by id), so a
      restore on a device with different category ids still resolves —
      preserve that convention for any new category-related field.

## 7. Category deletion / data integrity
- [ ] `lib/data/repositories/category_repository.dart`:
  - `deleteCategory` — must reassign every reference to the deleted
    category, including inside `categorySplits`, not just the primary
    `categoryId`. Uses `reassignCategoryReferences`.
  - `getCategoryUsage` — must count split-only references too, or the
    "this category is used by N transactions" figure undercounts. Uses
    `transactionReferencesCategory`.
  - `fixOrphanedCategories` — the general repair migration; same
    "primary + splits" scope.

## 8. Tests
- [ ] Any new pure function in `lib/core/utils/` gets a unit test in
      `test/unit/` (see `category_allocations_test.dart`,
      `category_splits_csv_test.dart`, `category_splits_json_test.dart`,
      and the `Validators.categorySplitTotal` cases in
      `validators_test.dart` as the pattern to follow).
- [ ] **Known infrastructure gap**: `TransactionRepository`,
      `CategoryRepository`, and the CSV/backup services are
      instantiated directly against real Isar with no dependency
      injection, and this project has no in-memory-Isar test harness.
      That means logic that lives *inside* those classes (as opposed to
      extracted into `lib/core/utils/`) cannot be unit-tested today —
      e.g. there's no automated test that actually deletes a category
      via `CategoryRepository` and reads the DB back. Prefer extracting
      new logic into a pure function (per section 2) specifically so it
      *can* be tested; if that's not possible, call this gap out
      explicitly rather than silently shipping it untested.

## 9. User-facing docs
- [ ] `lib/features/settings/help_screen.dart` — add/update the FAQ
      entry under "Money Management" (see the split-transaction entries
      added for this feature as the template: what it does, how to use
      it, and — if relevant — that it round-trips through Reports/CSV/
      backup).
- [ ] `lib/features/settings/data_management_help_screen.dart` — only
      touch this if the change affects the *general* CSV-vs-Backup
      guidance (e.g. something CSV genuinely can't represent that
      Backup can, or vice versa); it's deliberately high-level and
      doesn't enumerate individual columns/fields.

## 10. This checklist
- [ ] If the change reveals a new place that needed updating and isn't
      listed above, add a row for it here — this list is only useful if
      it stays current.
