# Administrator access

`super_admin` inherits the administrator workspace. Ordinary `admin` accounts
cannot create/promote/edit/delete administrator accounts (including themselves
through administrator CRUD). Their own settings and photo remain available.
Other administrator accounts are hidden from account/directory lists, exports,
reports, request records, photos and direct account references.

Only a chief administrator can manage administrator accounts manually. Excel
cannot create or promote administrators, regardless of who imports the file.
A chief may update an existing administrator by its login through Excel. A whole
import is rejected before writes if any row violates these rules.
The final active chief cannot be deleted, deactivated or demoted, including by import.

## Rollout and recovery

1. Apply `030_chief_administrator.sql` (additive, retry-safe). No accounts change.
2. Deploy the API and Flutter client with `super_admin` support.
3. Run `database/operations/promote_admin_to_chief.sql` explicitly once to promote
   the existing, active `admin` login. It refuses a non-administrator target.
   Re-running is idempotent; do not put this operator action in startup scripts.
4. Reload/sign in to refresh the client's role. Existing credentials remain valid.

Check the target's role, account/credential fingerprints and other assignments
before and after promotion. For rollback, in a maintenance window restore the
target's recorded previous role assignment before restoring an old API/client
(old clients do not understand `super_admin`). Keep the additive role definition.
If other chiefs were created afterwards, do not blindly demote them: inventory
and deliberately map those assignments first.

## Logins and Excel formulas

Logins are trimmed and lowercased. PostgreSQL's `users_login_key` UNIQUE
constraint and normalization CHECK enforce uniqueness, including concurrent
requests. Excel rejects repeated normalized logins within a file; existing
logins update the same account rather than create a duplicate.

Formula cells import their cached calculated result, subject to the same field,
login and role validation as literal cells. Formulas are never executed by the
API. Missing cached results and Excel errors reject the import with the cell
address. Recalculate and save the workbook in Excel before importing.
