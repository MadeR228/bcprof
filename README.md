# BC

A cross-platform BC system for employees, drivers and administrators in Czechia.

## Stack

- Flutter/Dart — a single client for Web, Android and iOS.
- Node.js + TypeScript — a single HTTP API.
- PostgreSQL 16 — accounts, roles, rates, shifts, employee shuttle, routes, earnings and
  geolocations.
- Docker Compose — local database, migrations and API.

## Running locally

### Announcements and the next salary payment

- Administrator: the megaphone icon on the home screen, next to the bell. You can write to all active
  accounts, pick individual people, or pick a group by workplace and/or shift type on a date.
  Days off within the selected cycle stage do not exclude a person from the group.
  "All users" is a separate, visible selection option. The list of recipients is shown before sending; retrying after a connection drop does not
  duplicate the message. The sending history is on the same screen.
- Worker: an announcement arrives in notifications; tap it to read the full text.
  System alerts require permission and a working app connection;
  push delivery to a fully closed app is not implemented here.
- "Shifts → Overtime" has a search by employee (name, login, workplace, phone).
- The home screen shows one upcoming payment. For example, the September salary dated
  October 17 stays there through October 17 inclusive, after which the next
  scheduled payment is shown. This is the planned date, not a confirmation of a bank transfer.

### Sick leave and no-shows

- Worker: "My requests" → "New request" → "Sick leave". You can specify dates and a
  comment, and attach a JPEG/PNG/WebP photo of up to 5 MB. The photo is available only to the request's
  owner and to administrators; it is not published in "Team".
- Administrator: "Requests" → sick leave group → approve/reject with a comment.
  On approval, the schedule is changed in the same transaction. Manual assignment, editing
  and cancellation of sick leave are available in "Shifts" → "Absence / termination" and in the cycle history.
- In the schedule preview, an administrator can mark/unmark a no-show for a past
  date or today. Work and overtime for that date are excluded from pay;
  the original assignments are kept so that a mistaken mark can be undone.
- A worker can download their own schedule for a selected month with the PDF button on the home screen.
  Export is not available for other people's accounts. Sick leave does not imply that sickness benefits are calculated.

If a new client version is opened against an old API, the missing sick leave route
does not block login or session restore. Submitting the requests themselves requires the updated
API with migrations 024–025 (see `docs/worker-absences.md`).

## Employee mobile screens

On the worker's home screen, the **My shifts** button opens the schedule for the current and past
months, starting from the first job. The history includes previous workplaces,
shift times, lunch breaks, separate overtime hours, approved extra
shifts and absence marks. There is a "Shifts only" filter and PDF export of the selected
month. Viewing the history does not change the schedule or the accruals on the home screen.

In the mobile admin panel, the bottom menu is: home, employees, shifts, **More**.
Transport, trips and settings open from **More**; web navigation is unchanged.
For all roles, mobile navigation is a shared floating bar: a rounded
translucent surface, a purple active section and margins from the screen edges.
Content scrolls behind the bar; the bottom list items and the new request button
account for its height and the system gesture area. The bar is hidden when the keyboard is
open. Spacing and navigation regressions: `test/floating_mobile_navigation_test.dart`.
The top bar of the web version contains only notifications and the account menu,
without repeating the section title. Notifications can be cleared
with a confirmation: only the current account's history is deleted, including all pages;
new events received after the confirmation was opened are kept.
On the "Employees" and "Team" pages, filters are opened with an icon button to the right
of the search field. In the shared modal window, options are shown as a vertical list
with the selected row marked. The selection is applied with the "Apply" button;
closing discards an unsaved selection, and "Reset" clears the filters, not the search.
In the contact profile, the name and role are to the right of a smaller avatar.

On the Web, the left panel collapses with a button at the bottom of the menu, leaving icons with
tooltips. The selected page is preserved. Summary cards and team cards
in the same grid have equal width and height; the height is recalculated
from the content. Expandable stop lists keep an adaptive height.
System roles in "Team" are translated into RU/CS/UK/EN and shown under the name;
names of custom roles are kept exactly as the administrator entered them.

The worker's **Requests** button is on the home screen, while the bottom navigation keeps
only the icons of the main sections. On the requests screen, the **New request** button is pinned
at the bottom right above the navigation and moves up above send status messages.
On the Web, "Requests" is also available as a separate item in the side panel.
The request type and status are selected in a modal window with lists; the button is
to the right of the search field. An administrator can change the decision/comment or return
a request to review without deleting it, with the related amounts recalculated.
Tests for these scenarios: `test/web_layout_test.dart`,
`test/request_reviews_test.dart`, `test/employee_mobile_test.dart`.

### Changing vacation and termination dates

In "Shifts → employee cycle → History of cycles and workplaces", a vacation or
termination entry has a pencil on the right. You can change the first non-working day
and, for a vacation, also the last day inclusive. The calendar and salary calculation
are updated after saving. Subsequent independent cycles and workplaces are not
deleted: overlaps with them are rejected with an explanation.

API: `PATCH /api/users/:userId/shift-interruption/:planId`, administrators only.
Body: `from`, `through` (vacation only), `expectedFrom`, `expectedResumeOn`.
The last two fields are the previously read `effectiveUntil` and `resumeOn`; they
protect against dates being overwritten by a stale window. The vacation continuation is moved
together with the return date, keeping snapshots of old shifts and rates. Changing the vacation
start recalculates the next phase of the cycle; subsequent assignments are kept.
In the same window you can cancel a vacation/termination with a confirmation, provided that no other
job or new employment period has been assigned yet. API:
`DELETE /api/users/:userId/shift-interruption/:planId`, body: `expectedFrom`,
`expectedResumeOn`. The check for a new workplace is performed on the server, even
if a new cycle has not been created yet. Cancellation restores the cycle without this interruption;
only the automatic continuation of the cancelled vacation is deleted, not other
history versions.
No new database migration is required. Tests: `test/rotation_lifecycle_test.dart`,
`test/request_profile_regression_test.dart` and
`cd server; node scripts/smoke_rotation_lifecycle.mjs` (separate test database).

On screens narrower than 720 px, a worker first sees their shift and their stop, then
earnings with the housing deduction shown separately. Accrual details expand
on tap. The stop card opens the shuttle, and the team button opens contacts.
For a driver, the start of the day and GPS controls are above the trips; trip dates
can be paged through. The full list of stops is collapsed. Admin navigation
and the desktop layout are preserved.

`test/employee_mobile_test.dart` checks both themes, RU/EN, widths of 320–390 px,
text scaling up to 150%, expanding details and the main actions. For a
PNG preview with test accounts, set `FLUTTER_ROOT` to the SDK
directory and run `flutter test test/employee_mobile_test.dart
--dart-define=CAPTURE_MOBILE_UI=true`. Results are in `build/mobile-preview/`.

## Administrator mobile panel

On screens narrower than 720 px, the overview shows active accounts, compact quick
actions and a link to requests with their count. Requests are moved to a separate
screen: extra shifts and salary advances expand independently, and by default
both lists are collapsed. The screen is also available through "More" and the desktop menu.
Routes expand on tap. The bottom
navigation has no labels and there is no top header; the other sections are available
through "More". Light and dark themes use a separate mobile layout;
the desktop panel and employee screens keep their own settings.

Employees can be searched (including by phone and city) and filtered by role and
inactive accounts. Tapping a card opens the editor; save and
cancel are pinned below the scrollable form. Import and export are in the
files menu next to account creation. Requests have labelled approve
and reject buttons that rearrange when the font is enlarged.

`test/admin_mobile_test.dart` checks navigation, search, filters, opening
the editor and the files menu at widths of 320–390 px, in both themes, RU/EN and with text
up to 150%. For a PNG preview, use the same
`--dart-define=CAPTURE_MOBILE_UI=true` parameter as for the employee screens.

The other sections use the same cards, fields, statuses and dialogs.
On a phone, "Shifts" is split into types, schedule, overtime and reports; monthly
totals in reports are collapsed, and employee search is available right away. Transport
is split into trips and buses, and the reference lists into roles and workplaces. Search has been added
for shift types, routes (including stops), reference lists and transport.
Route stops expand separately from the card, and the edit button
is always visible. Settings present the profile and theme selection compactly.
Tapping the language row opens a modal window with RU, CS, UK and EN;
the choice is saved in the account settings. The main actions on a phone
are placed next to the headings, and form buttons evenly fill the bottom row.

Settings use the same layout and styling for administrators, drivers
and workers. The login screen opens the same `LanguagePickerDialog` as
settings do. The shared map also does not change its styling by role; data access
is still determined by account permissions. `test/shared_settings_test.dart`
compares images of the shared screens across roles, and checks that language and
theme are saved and that the modal window is identical before and after login.

Route and stop forms on a phone show fields in a single column.
Dialogs scroll above the pinned actions, including when the
keyboard is open. The notification about a past action closes when the section changes.
`test/admin_sections_test.dart` checks all sections and main forms at
320–390 px and 1280 px, search, tabs, saved settings, nested
stops and the accessibility of actions above the keyboard. Data and API rules did not change.

## Current vertical slice

Already in place: real login with username and password, persisted opaque server-side
sessions, role-based access control, admin CRUD for accounts, dynamic roles and
workplaces, XLSX import/export, and avatar changes with normalization to WebP.
The administrator sets two hourly rates for a worker, the first working date,
housing, overtime and a weekly rotation. Shift types have their own weekdays,
time and unpaid break. Besides the cycle, the administrator can replace the
shift and its start/end for a single employee on a specific past or
future date. The change is delivered to the affected account immediately.

A worker's salary automatically includes only planned and extra
shifts that have already ended according to Prague time; the unpaid break is
subtracted, and the monthly housing cost and approved salary advances are deducted
from the result. Planned,
accrued and actual calculations are available to the administrator in JSON, XLSX and PDF.
A worker sees only their own worker amount in the app, without XLSX and without
agency data. Drivers are not shown hours or hourly pay: the
administrator assigns them a separate fixed monthly salary.

The driver's start and end day buttons serve only the geolocation publishing
session; they do not accrue money and do not change a trip. Transmission runs in
foreground mode while the app is open, and is switched off when the day ends.
The administrator manages routes, departure times and stops with estimated
arrival times; for a driver, the workplace is derived from the selected route.
In the worker's "Shuttle" tab, an interactive map refreshes every 10 seconds:
you can show all active drivers or focus on one. Markers
older than five minutes, disabled drivers and closed working days are not shown.
Android and iOS permissions for foreground geolocation have already been added.

For the local MVP, the map uses standard OpenStreetMap tiles with the
mandatory attribution. Before production load, a
dedicated tile provider should be connected according to its pricing and usage policy.


## Shift rates, shuttle assignments and languages

- "Shifts → Edit shift type → Day priorities": enable the mode and assign
  numbers 1…N to the selected days. Reordering renumbers the other days
  without creating duplicate priorities. The order is saved without sorting from Monday.
  Each following day means the nearest such date after the previous one;
  for example, Sun → Fri → Tue spans ten calendar days. After the last
  day, the next shift type in the cycle begins. The days of a type with priorities replace
  the rotation's general day mask, while one-off days off and replacements still take precedence.
  Example: morning Mon–Fri → night Sun–Thu → days off Fri–Sun → day Mon–Fri;
  the next morning shift starts on Monday, and the cycle repeats every 21 days.
  The first stage starts on the nearest priority-1 day no earlier than the cycle start date.
  For old types the mode is off by default: migration 020 does not shift
  existing schedules. It is repeatable; rollback is protected against losing active settings.
  Update order: migration 020 first, then the API, then the Flutter client.
  To roll back, first disable priorities explicitly and stop the API; only then
  apply `020_shift_weekday_priority_rollback.sql` and the previous API version.
- A shift type can set an agency rate that replaces the account's rate and/or
  a supplement for each paid hour. An empty rate is inherited from the account;
  zero is an explicit zero rate. The break is not paid. The worker rate does not change.
- "Transport → Assign trip": select the route, driver, bus, shift,
  shift start date and direction (drop off / pick up). For a night shift,
  the departure after it ends may fall on the next day.
  Several trips per day are allowed; simultaneous assignments are forbidden.
  A new route can be created right in the trip form; after saving it is
  selected automatically. The driver must be assigned to this route
  in their account. Buses are created with a name and capacity, without a licence plate.
- "Employees → ⋮ → Shuttle stop": the administrator assigns a worker
  a stop on a suitable route starting today, or removes the assignment.
  The worker sees the pick-up point, address and planned arrival in their app.
- "Transport → Edit trip → Trip stop times": for the date and shift of
  this trip, set the arrival date/time at the required stop. Other trips
  do not change. The reset button restores the time from the route template. Time is
  calculated from the departure; `(+1)` means the next day. In the worker's shuttle view,
  you can select the trip, date and shift with its individual timetable.
- A driver sees assignments, shift time, passengers, home and work addresses, and
  WhatsApp contacts. Passengers are recalculated according to the current schedule, including
  one-off changes, days off and approved extra shifts.
- The minimum password length is 6 Unicode characters; the maximum is 72 UTF-8 bytes.
- Theme: light or dark. The top header has been removed on phones; the administrator's
  additional sections are in the "More" menu.
- The UI uses `S.of(context)`; translations are read from the intl files
  `lib/l10n/intl_{ru,cs,uk,en}.arb` (the primary language is Russian). The Flutter Intl plugin
  in the IDE rebuilds `lib/generated` when an ARB file is saved; without an IDE, run
  `dart run intl_utils:generate`. Names of people, companies,
  shifts and roles entered by the administrator are not translated automatically.
- Migration 016 keeps old accounts and assignments; verify and protected
  rollback scripts are provided alongside it. Old clients may omit the new fields.
- Integration check: from `server/`, run `npm run build`, then
  `node scripts/smoke_shift_plan.mjs`. It needs the local PostgreSQL from Compose;
  the check creates and deletes only its own isolated test database.

## Cycles, vacation and change of workplace

- In "Shifts → Schedule", select an employee. A cycle consists of a start date and
  a sequence of shift types; weekdays and their priorities are set only
  in the types themselves. New cycles follow those days, even when starting mid-week.
  The first working week may be partial; days before the start date are not created.
- Saving replaces the cycle **from the selected date**. Later old versions are
  replaced, earlier periods are kept. Saving the same
  date again updates a single version. When editing, today is selected by default,
  not the start of the old cycle; a past or future date can be selected manually.
- "Vacation / end of employment": the first date is already a non-working day. The end of
  a vacation is inclusive; after it, the next type is assigned relative to the
  last working stage before the vacation (night → the following day shift).
  The return to work happens on an allowed day of that shift type.
  During the absence period, regular shifts, extra shifts, one-off
  assignments and accruals for assigned overtime are excluded. Actual timesheets are not deleted.
- Ending employment stops the schedule indefinitely but does not disable the account.
  For a transfer, change the company and the start date in the employee card,
  then assign a new cycle. Previous versions keep the company,
  shift definitions and rates. The history expands below the current cycle.
  An old shift type can be changed/deleted without changing an archived cycle.
- Migration `022_rotation_lifecycle.sql` adds boundaries and historical snapshots;
  apply it and `database/verify/022_rotation_lifecycle.sql` before updating the API.
  Old versions keep the previous way of calculating days; new clients send
  `typeDaysOnly: true`. Old clients may still send `workingWeekdays`.
  Once vacations/transfers/the new calculation have been used, rolling back to the old API
  is blocked by a guard in `022_rotation_lifecycle_rollback.sql`: the old server
  would ignore the boundaries. Before the feature has been used, the rollback disables triggers
  without deleting data; reapplying the migration is safe.
  For employees transferred earlier, missing history cannot be restored
  automatically: the migration only knows the data that survived in the database.
- Tests: `flutter test test/rotation_lifecycle_test.dart`; from `server/`:
  `npm test` and `node scripts/smoke_rotation_lifecycle.mjs`. The latter creates
  a separate temporary database and checks history preservation, repeated requests,
  vacation, termination, transfer, salary and the protected rollback.

## Notifications

- A common bell for the administrator, driver and worker: a red dot
  only when there are unread events. Tapping it opens the history; selecting an event
  marks it as read and takes you to the relevant section. There are
  "Mark all as read", loading more history, retry and an empty state.
- The server saves events for salary advances and extra shifts (request, decision,
  cancellation), rotations, one-off shifts and overtime, trips/timetables/stops,
  transport, accounts, passwords, roles, workplaces and payment terms.
  The change and the notification are committed in one transaction. Re-saving
  unchanged data, language/theme settings, logins and GPS coordinates do not create spam.
- The history and read state are stored in PostgreSQL separately for each user;
  agency rates are available only to administrators. Amounts, addresses, phone numbers
  and passwords are not copied into system messages. When an account is deleted, its
  incoming notifications are cascade-deleted.
