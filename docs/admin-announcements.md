# Administrator announcements

## Entry and audience

On the administrator home screen, open the megaphone next to the notification bell (mobile and web). Write a plain-text message (up to 2000 characters), select recipients, preview the recipient list, and send. All users, a group, and individual users are explicit, always-visible choices. Sent history shows the last 50 announcements, their dates and recipient counts. Messages remain in recipients' normal notification inboxes and open in a full, scrollable view.

- All: every active, nondeleted account, including administrators and drivers.
- Group: workplace, shift type on a selected calendar date, or both. Combining filters is an **intersection**. A workplace without a date uses the current account assignment; shift/date selection uses the workplace in the corresponding historical rotation.
- Individuals: search by name/login/workplace and select one or more active accounts.
- Shift selection includes the current rotation stage **and its days off**, through the day before the next stage starts. For example, a Sunday–Thursday night stage retains Friday–Sunday rest days until the Monday day stage. An individually assigned day off also retains stage membership. Per-day replacement shifts and approved extra shifts still match their own types. Interruptions (vacation, dismissal, sick leave) and no-shows remain excluded; choosing a type somewhere else in the rotation is not enough. This only changes recipients: rest days never become scheduled or paid work.

Preview is mandatory. Changed recipient membership requires another preview. No matching recipients is an error, never a fallback to sending to everyone. Each send has an administrator-scoped idempotency key: an uncertain network retry cannot duplicate notifications, even if recipients already read or cleared the first message.

## Delivery and privacy

All announcement endpoints require an active authenticated administrator. Regular users get message content only through their own recipient-scoped notification feed. No public message-detail endpoint exists. Notification records and the message are inserted atomically. Clearing one user's inbox does not erase other users' copies or administrator history.

The existing live-update/polling mechanism refreshes connected applications. OS alerts use `flutter_local_notifications` on supported devices after permission is granted. This is **not background push delivery to a terminated/disconnected application**. The persistent inbox is available after reconnect; initial login avoids a burst of historical OS alerts.

## Contract

- `POST /api/announcements/preview`: `{audience}` → `{items, recipientRevision}`.
- `POST /api/announcements`: `{audience, message, requestId, recipientRevision}` → `{id, recipientCount}` (201, including a valid retry).
- `GET /api/announcements`: `{items}` (latest 50, administrators only).
- Audience: `{mode: 'all' | 'group' | 'users', workplaceId?, shiftTypeId?, date?, userIds?}`. Shift type requires an ISO date. Individual IDs cannot be combined with group filters.
- `admin_announcement` notifications add nullable `message` and sender `subject`; existing notification kinds retain their contracts.

## Compatible rollout / rollback

1. Apply `028_admin_announcements.sql`, then its `_verify.sql`, before replacing the API. The new notification query needs the table even if no announcements have been sent.
2. Deploy the API, then Flutter/web. Existing clients ignore the additive message field and show a generic notification. The ordinary read/clear routes are unchanged.
3. No existing account, schedule, salary or notification data is rewritten. The migration can safely run again.
4. Rollback: disable the new composer/redeploy the previous application/API, retaining the table and notification records. `_rollback.sql` is intentionally preservation-only; it does not erase sent messages. No destructive schema contraction is part of this change.

## Verification

`server/test/announcements.test.ts` covers strict audience validation and canonical request hashes. `node scripts/smoke_rotation_lifecycle.mjs` creates/removes an isolated test database and verifies real recipient resolution, authorization, notification content privacy, duplicate retries, stale selections, read/clear behavior and migration preservation. No test messages are sent to working accounts.

`test/announcements_test.dart` covers demo delivery, employee overtime search, a 320px composer in RU/EN/CS/UK, recipient preview/send/history, and long-message reading. The notification bell's existing unread badge applies to announcements as well.

Web regression: `Random.nextInt(1 << 32)` previously threw because Dart-to-JavaScript shifts are 32-bit and the bound became zero. IDs now use 16 random bytes with a safe bound of 256. Run `dart tool/verify_announcement_request_id.dart` and `dart compile js tool/verify_announcement_request_id.dart -o build/verify_announcement_request_id.js`, then `node -e "globalThis.self=globalThis;require('./build/verify_announcement_request_id.js')"`. Both runtimes must pass. Sending stays disabled without a successfully prepared ID; a preparation error is visible rather than leaving a silently inactive button.
