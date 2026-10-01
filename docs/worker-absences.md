# Worker absences and own schedule export

Migration 024 expands the cycle stop reasons with `sick_leave` and adds one
administrator-owned no-show marker per employee/date. Existing cycles, assigned
shifts, extra shifts, overtime and work logs are preserved. Removing the marker
restores the original schedule and calculation. A no-show suppresses work and pay
for that shift-start date, including extra shifts/overtime; it does not change
housing or advance deductions. The application does not calculate statutory sick
pay: sick leave is a schedule interruption, like vacation.

Readers: personal/admin schedule, payroll JSON/PDF/Excel, team/transport shift
membership, and the Czech monthly schedule PDF. Writers: administrator absence
API and existing cycle interruption/edit/cancel endpoints. Employees can export
only their own schedule; admin exports remain available.

Deployment: apply and verify 024 before replacing the single local API instance;
release the updated clients afterwards. Old clients can display the remaining
shifts returned by the new API, but cannot edit the new absence reasons. Do not
overlap old and new API instances after recording absences. The rollback script
is disable-only and retains all data and constraints. An API rollback to a
version that ignores absence markers is unsafe for payroll; roll forward or
keep the compatible absence-aware API. No destructive contraction is included.

Migration 025 adds employee sick-leave requests. `POST /api/sick-leave-requests`
accepts from/through, optional requestNote and optional photoBase64 (JPEG/PNG/WebP,
5 MiB maximum). Dates may be historical or future, up to a year per request.
The API decodes and re-encodes images without cropping or metadata; full images
are stored in a private bytea column and never in public media URLs, list payloads
or notification contents. GET `/:id/photo` is authenticated and owner/admin-only,
uses no-store, and returns 404 for other users. Account deletion cascades to the
request and its document. Use restricted encrypted backups in production.

Admin PATCH `/:id` accepts approved/rejected and an optional reviewNote. Approval
and the sick-leave cycle interruption commit in one transaction. Repeated or
concurrent reviews return 409. Overlapping active requests are rejected under a
user lock. Approval refuses to erase later cycles/jobs; administrators must
reconcile those dates first. Existing vacation/dismissal/leave history is retained.
Once approved, leave dates can be edited/cancelled in cycle history (the request
retains the originally submitted dates/decision). No statutory sick-pay calculation
is implied. Apply/verify 024 and 025 before deploying the API and new clients.
Rollback 025 is disable-only: retains records and requires the absence-aware API.
