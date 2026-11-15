# LifeFlow roadmap checklist

Started 13 Nov 2026. Tick items as they ship (`[x]`) and add the commit hash.
Order is the agreed working order; "Later" items need a discussion first.

Status key: `[ ]` not started · `[~]` in progress · `[x]` done · `[?]` needs discussion

---

## Done before this list

- [x] App lock (auto-lock, inactivity lock, Forgot PIN) — `a39ea4a`
- [x] Safe restore (Merge / Replace), Find duplicates, recurring guard — `a39ea4a`
- [x] Task "Catch up to today" with skipped range — `1a0457e`
- [x] Glass add buttons on all screens — `1a0457e`
- [x] Add/Edit Transaction, Bill, Task redesign — `1a0457e`
- [x] Add Recurring, Account, Transfer, Quick Add, list screens, Help redesign — `5220cc9`
- [x] Overflow fixes + overflow scan test — `0f48612`

---

## Phase 1 — Redesign (13 Nov 2026 list)

| # | Item | Status | Notes |
|---|------|--------|-------|
| 1 | Money tab lists — more room for the list | [x] | Month summary + Quick Add fixed at top; Quick Add compact chips, collapsible (remembered); search, filters, pending and list scroll. Checked on phone 13 Nov. |
| 2 | Show / hide each dashboard card from Settings | [x] | Settings → Appearance → Dashboard cards: switch per card + drag to reorder + Reset. Saved on the phone. Checked on phone 13 Nov. |
| 2b | Settings page: every section can be opened / closed (like Money Quick Add) | [x] | Tap a section header to open / close; closed by default, remembered per section; untitled data section named "Backup & Data". Checked on phone 13 Nov. |
| 3 | Dashboard cards / net worth card redesign + motion | [x] | Motion v2: slower; everything starts when scrolled into view; varied entrances (summary cards pop one by one, net worth flips up, comparison chart from left, trend from right, bill/task/service rows slide in); shared lib/core/widgets/motion.dart. Checked on phone 13 Nov. Net worth card *look* to be done with 4b (same card style). |
| 4 | Bottom nav bar redesign + brand colour | [x] | lib/core/widgets/floating_nav_bar.dart — floating bar matching the theme (white in light, dark in dark), selected tab = brand-gradient capsule with icon + name, slides with a bounce; content scrolls under it, add buttons and list ends lifted above it. Brand colour: Slate Blue (#334155 → #3B82F6) in light, Deep Ocean (#1E3A8A → #0EA5E9) in dark — LifeFlowPalette.brandGradientOf(context); used by add buttons, Quick Add, nav capsule, Help banner, home widget badge. Checked on phone 13 Nov. |
| 4b | Accounts page: swipeable account cards | [x] | Built: net worth card + swipeable bank-card style accounts (lib/features/accounts/widgets/account_card.dart), optional "Last 4 digits" (only 4 digits stored, in backup), details under the card animate on swipe (money out / in, credit used or spent-of-money-in bar, bills due, top 5 categories via categoryAllocationsFor), card preview in Add/Edit Account. Checked on phone 14 Nov. Dashboard net worth card now uses the same NetWorthCardFace (checked on phone 14 Nov). |
| 5 | Reports page redesign | [x] | Money → Reports: brand "Spent in <month>" hero card (income, saved/overspent, % saved, spent-of-income bar); insights row (vs last month %, per-day average, top category); "Where it went" donut with total in the centre, tap a slice or row to highlight; category rows with growing bars + %; filter as a chip; currency chips. Calculations in month_report.dart (pending entries now left out, matching the Money lists; splits via categoryAllocationsFor). Checked on phone 14 Nov. |
| 6 | Manage Categories redesign | [x] | Brand summary card (total, yours, starred), search, colourful grid in Starred / Your categories / Built-in; tap a category for a sheet: colour (Auto + 12 colours), star (now also for built-in), edit / delete for custom (delete shows how many entries move to "Other"). Add/Edit form: live preview, colour choice, FormSaveBar. Category colour now saved in backup; restore brings back colour + star on existing categories. Shared palette lib/core/utils/category_colors.dart (Reports uses it). Auto colours fixed per category (categoryColorFor) so Reports no longer changes colours month to month. Checked on phone 14 Nov. |
| 7 | Add Asset / Add Service redesign | [x] | Both on the shared form kit with FormSaveBar. Asset: live preview badge, type as 4 tiles with examples (colour per type, AssetGroupStyle). Service: preview, asset chips (+ "New asset" without leaving), suggestion chips per asset type, date picker tile, Repeats / One-time toggle, interval chips (keeps unusual imported intervals), next-due card with "in N days", cost + pay-from account, notes. No-assets state adds one and comes back. Services tab redesigned too (14 Nov): brand "Maintenance" overview card, "Needs attention" strip with Mark done, status chips (All / Overdue / Due soon / Up to date), asset cards with status pill + progress bar, new full-screen asset page (hero card, service tiles with progress ring + Mark done), service details sheet. service_status.dart + service_actions.dart shared. Checked on phone 14 Nov. |
| 8 | Export Data (CSV) redesign | [x] | Full screen instead of the old dialog: brand hero with live row count, 4 type tiles with counts, Select all/Clear, period chips (All time / month / year / Custom with From–To pickers), "What you get" notes, button says CSV vs ZIP. Fixed: single-type export could share the wrong file (e.g. accounts.csv); custom range dropped entries on the last day; closing the share sheet no longer shows an error; Settings never showed the result. Checked on phone 14 Nov. |
| 9 | Login / Get Started / Create login / Change PIN / Forgot PIN redesign | [x] | One look for the whole flow: full-screen brand gradient (auth_widgets.dart), PIN dots + banking-style keypad instead of text boxes. Get Started: logo, 3 feature cards, privacy line. Unlock: checks as soon as the PIN length is typed (wrong still counts toward the 5-try / 30 s cooldown), shake on wrong PIN, fingerprint key. PinSetupScreen modes create / reset / change with step dots; create ends with a "Unlock with fingerprint?" step. Fixed: Change PIN jumped to the Dashboard and turned fingerprint off; old PIN pop-up removed. Checked on phone 14 Nov. |
| 10 | About / Privacy Policy / Terms redesign | [x] | About: brand hero (logo, version pill — tap to copy), "What's inside" tiles, "Built for privacy", working Support rows (feedback / bug email, rate, share, website), Legal + open-source licences. Privacy and Terms share legal_document_screen.dart: hero with fixed "Updated" date and read time, "In short" summary, contents chips that jump to a section, numbered section cards, contact button. Text made accurate: names Firebase Crashlytics / Analytics, RevenueCat, Google Play; dropped the false "encrypted database" claim and future camera/storage permissions; Terms describe Premium (monthly / yearly / lifetime via Google Play). Fixed: date was always today; About contact rows did nothing; share message contained a stray "// iOS:" line. Checked on phone 14 Nov. |

## Phase 1b — Motion + dashboard cards (14 Nov 2026 list)

| # | Item | Status | Notes |
|---|------|--------|-------|
| 10a | Settings, Help & Support, Data Management help — motion only | [x] | Motion kit: `staggeredEntrances` (cards arrive one after another, spacers skipped), `EntranceStyle.soft`, `Pressable` (press-down shrink). Items revealed by scrolling now wait at most 2 stagger steps. Settings: cards stagger in (premium card flips), section icon lights up in the brand gradient when open, rows slide in one by one, tiles press down. Help: cards stagger in, FAQ answers fade up when opened. Data Management help: cards stagger in. Checked on phone 14 Nov. |
| 10b | Dashboard: Help & Support navigation card — redesign + motion | [x] | New `HelpTipCard` (dashboard/widgets/help_tip_card.dart): light brand-tinted card with corner glow, gradient sparkle icon, "Guides, tips & answers", Help pill. Tip strip cycles 6 real tips every 5 s (slides up, icon wiggles, progress dots), fixed 2-line height so the card never jumps. Pops in, presses down. Test checks no tip is cut off at 320 px @ 1.3 text (real font; font loader moved to test_helpers). Checked on phone 14 Nov. |
| 10c | Dashboard: Income / Expenses / Balance card — redesign | [x] | Three tiles replaced by one `CashFlowCard` (dashboard/widgets/cash_flow_card.dart): big balance (green / red, minus sign when negative, counts up), bar showing how much of income is spent (grows in), verdict line (`CashFlowStatus`: Saved N% of income / Spent all your income / Spent N% more than income / No income recorded yet / Nothing recorded yet), Income | Expense tiles below. Same taps: balance → Reports, Income / Expense → category breakdown sheet. Checked on phone 14 Nov. |
| 10d | Dashboard: Upcoming bills, Today's tasks, Service reminders cards — redesign | [x] | Bills / tasks / services each one `DashboardPanel` (gradient icon, count, See all → tab, rows split by lines, friendly empty line with Add). Bill rows: date tile, "Due in 3 days" / "Overdue by 2 days" (calendar days), amount. Service rows: asset badge, status pill, tap → service sheet. Task rows: round tick, urgent left bar. Fixed: overdue and due-today bills / services never showed (`dashboardBillsDue`, `dashboardServicesDue`). Checked on phone 14 Nov. |
| 10f | Dashboard: Monthly comparison + Financial trends chart cards — redesign | [x] | Shared `card_kit.dart` (card surface, header, segmented pills, choice pills, legend toggles, stat tiles). Both charts redesigned on it; legend taps show / hide a series. Fixed: "All currencies" added AED + USD together — charts now always show one currency (`MonthlyComparisonData.totals`), with Personal / Business per currency. Checked on phone 14 Nov. |
| 10g | Dashboard: month changer — redesign | [x] | `MonthSwitcher`: ‹ month ›, "This month / Last month / N months ago", month slides in from the side, Today button when elsewhere. New month picker sheet (year arrows, 4×3 grid, tap picks). Fixed: old picker selected month was white on pale (invisible). Checked on phone 14 Nov. |
| 10h | Dashboard: "+ more currencies" button and its pop-up — redesign | [x] | `MoreCurrenciesButton` (overlapping currency marks, "Also in USD, EUR", View) + "Money by currency" sheet: one card per currency with Income / Expense / Balance, spending-only note. Checked on phone 14 Nov. |
| 10i | Dashboard pop-ups: Income / Expense breakdown sheets, Quick Add (+) menu — redesign where they do not match | [x] | Income / Expense sheet: total counts up, stacked category colour bar, rows with % tile and growing bar in the category's own colour (matches Reports), View all button. Quick Add sheet: header tile, tiles pop in one by one and press down. Checked on phone 14 Nov. |
| 10k | Corrections: tip speed, long dashboard lists, module headers | [x] | Help tips change every 8 s (was 5). Panels show 3 rows + "Show N more" / "Show less" (count still shows all); bills / services order is upcoming first (soonest), then overdue. New `module_header.dart`: `ModuleTitle` (gradient module icon + name + subtitle, slides in) on Dashboard (greeting + date), Money, Bills, Tasks, Services; `HeaderAction` round-square buttons (press shrink, active tint, red dot); theme button spins sun / moon; settings gear turns; logout in red. Tasks: Search, Filter, Calendar + ⋮ menu (date filter, recurring). Checked on phone 14 Nov. |
| 10j | App-wide buttons — one designed button style for the whole app | [x] | New `LifeButton` (core/widgets/life_button.dart): brand gradient, white bold label, coloured shadow, press-down, spinner while saving, danger + tonal kinds. Used by `FormSaveBar`, so every add / edit form (income, expense, transfer, bill, task, recurring, asset, service, account, category, export) gets it. Theme: all other Filled / Elevated / Outlined / Text buttons (incl. pop-up dialogs) now one brand blue #2563EB (light text #7DD3FC on dark), bolder labels, outlined in brand tint. Checked on phone 14 Nov. |
| 10l | Detail pop-up buttons (all modules) | [x] | Shared `SheetActionBar` (core/widgets/sheet_actions.dart): secondary actions as equal icon-over-label tiles (Delete in red) that never squeeze or wrap, main action as full-width gradient `LifeButton`. Used in Money transaction, Bill, Recurring, Task and Service detail pop-ups. Fixed: "Del ete" / "Cop y" wrapping. Checked on phone 14 Nov. |
| 10m | Money module — complete redesign (income / expense lists, recurring list + creation) | [x] | Shared `ModuleTabBar` (sliding pill tabs with count bubbles, reusable for Bills / Tasks). Money: month bar = dashboard `MonthSwitcher`; search moved to header; Expenses / Income lists start with `MoneyListHero` (month total counting up, count + daily average, top-category colour bar), other-currency button + sheet, Quick Add, filters, `PendingMoneyCard`; transactions grouped by day in cards (Today / Yesterday / date + day total) with `TransactionRow` (category colour icon, +N split badge, note, account dot, signed amount); friendly empty state with Add. Detail pop-up: hero (icon, signed amount, full date), split breakdown card, info card, action bar. Recurring tab: "Every month" estimate (money in / out / net), cards soonest first with Due label + Record now. Manage page: new tabs (Active / Paused) and cards with pause switch. Add recurring: live preview card, frequency chips, title suggestion chips. Compact hero (no Reports link), detail buttons pinned so Edit is always visible, long-press a row = Edit. Checked on phone 14 Nov. |
| 10n | Bills module — complete redesign | [x] | New `bill_parts.dart`: `ModuleTabBar` (Upcoming amber / Overdue red counts, Paid green); each tab starts with compact `BillsHero` (To pay total + count + due this week + "Next:" line; Overdue total + oldest late; Paid in <month> incl. recurring payments); bills in date-section cards (Today / Tomorrow / This week / Later this month / months; Late this week / for longer; paid by month) with `BillRow` (category colour icon, repeat, account dot, amount, due pill, round ✓ Pay button); friendly empty states; date-filter sheet + banner restyled; detail pop-up with hero, info card (due, repeats, after that, pay from, last paid) and pinned buttons; long-press = Edit. Add / edit bill: live preview card, name chips, repeat chips. Checked on phone 14 Nov. |
| 10o | Tasks module — complete redesign | [x] | New `task_parts.dart`: `ModuleTabBar` (Today / Upcoming / Overdue red / No date counts, Done green); compact `TasksHero` per tab (Today progress ring + next timed task; Upcoming 7-day strip; Overdue oldest-late; No date; Done last 7 days + streak); tasks in section cards (Any time / Morning / Afternoon / Evening; Tomorrow / weekdays / Next week / months; Yesterday / Earlier this week / Older; done by day) with `TaskRow` (round animated tick in priority colour, bell for reminders, type colour icon, when label, repeat / alarm icons, sub-task bar, High/Urgent flag); filter, date, template, skip and edit-series pop-ups restyled with `SheetChoiceTile`; detail pop-up with hero, notes, live sub-task checklist, info card, pinned buttons; long-press = Edit. Add / edit task: live preview, quick-day chips, type-colour chips, repeat chips. Calendar: new header, brand selected day, type-colour dots, day list with the same rows + swipe delete. Calendar repeat-row crash fixed. Checked on phone 15 Nov. |
| 10e | Remaining redesign + motion pass (list to come) | [ ] | Before Phase 2 |

## Phase 2 — Features

| # | Item | Status | Notes |
|---|------|--------|-------|
| 11 | Cloud backup to Google Drive (v1) | [ ] | Backup + restore from Drive; on restore ask **Replace** old data or **Merge** (reuse existing restore logic). Not live multi-device sync. |
| 12 | Double Back Tap — review & improve | [ ] | Already built (`BackTapService.kt`, `BackTapDetector.kt`, Settings → Double Back Tap). Play policy removed `USE_FULL_SCREEN_INTENT`, so from the background it shows a tap-to-open notification; it opens instantly only when LifeFlow is in front. Quick Add already shows over the lock screen. Research: reliability, battery, OEM limits, any Play-safe way to open faster. |

## Phase 3 — Last (bigger work)

| # | Item | Status | Notes |
|---|------|--------|-------|
| 13 | Language support | [ ] | Several languages at first. Which ones? If Arabic → right-to-left layout too. Do after redesigns so text is translated once. |
| 14 | Advanced CSV import | [ ] | Column mapping, preview, duplicate skip. Overlaps with bank statement import. |
| 15 | Bank statement import (.xlsx / .csv) | [?] | Needs sample statements (ENBD, EIB), Premium or free? |

## Later — discuss first

| # | Item | Status | Notes |
|---|------|--------|-------|
| 16 | Auto entries from Google Pay / Samsung Pay / Apple Pay | [?] | Feasibility + Play policy check (notification access) |
| 17 | SMS parsing for bank transactions | [?] | Play restricts SMS permissions heavily — likely needs notification-listener or share-to-app approach instead |
| 18 | Shared household: one account, several users on several phones | [?] | e.g. husband + wife. Needs a server (real sync, accounts, conflict handling) — big change |
| 19 | Hide app content in Recent Apps / block screenshots (FLAG_SECURE) | [?] | Deferred by request |

---

## Open questions

- [ ] Which languages first?
- [ ] Google Drive backup: Premium or free?
- [ ] Bank statement samples (ENBD, EIB), private details removed
