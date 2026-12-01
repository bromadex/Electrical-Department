# Bravura Electrical - API.md

App <-> Supabase contract · v0.1 foundation

The contract between the Flutter app (Android + web) and Supabase. **Every**
table, view, function, bucket and realtime channel the app uses is listed here.
Change it in the same pull request as the migration or screen that needs it.
Version: v0.1 (foundation, week 1).

## 1. Conventions

| Topic | Rule |
| --- | --- |
| Time zone | All "today" logic uses `Africa/Harare`. Timestamps stored as `timestamptz` (UTC). |
| IDs | `uuid` primary keys (`gen_random_uuid()`). |
| Record codes | Human codes per site, never reused: `J-0001` job, `T-` tool, `S-` SOP/document, `M-` meeting, `R-` daily report, `MR-` material request, `I-` store item, `PO-` purchase, `P-` project. Made by `next_code(site, prefix)` inside the insert function, never by the app. |
| Links | Text form `<kind>:<uuid>`, e.g. `job:7f3c…`. Used in notifications, chat cards, activity. App route: `/jobs/<code>` on web. |
| Archive, never delete | Every table has `is_archived boolean default false`. No DELETE policies. "Delete" in the app = archive. |
| Audit | `activity` rows are written by database triggers only. |
| Permissions | Checked by code with `_can(code, site)` in RLS and functions; the app hides UI with `can('code')`. Never check role names. |
| Writes | Simple edits may go straight to tables (RLS-checked). Anything with rules (codes, status changes, stock, approvals) goes through a function `fn_<verb>(...)`. |
| Offline retries | Every create function takes `p_client_ref uuid`; a repeat call with the same ref returns the first result (no duplicates). |
| Errors | Functions raise `'CODE: human message'`, e.g. `'NOT_ALLOWED: You cannot assign jobs'`. App shows the message, switches on CODE. |
| Files | Private buckets, signed URLs (60 min). Path = `<site_id>/<kind>/<record_id>/<file>`. |
| Migrations | `/supabase/migrations/NNNN_name.sql`, never edited after applied, each ends with `INSERT INTO schema_migrations (filename) VALUES ('NNNN_name.sql') ON CONFLICT DO NOTHING;` |
| Tests | Each migration has `/supabase/tests/NNNN_name_test.sql`, run by CI against a throwaway database. |
| Secrets | App gets only `SUPABASE_URL` + `SUPABASE_ANON_KEY` via `--dart-define`. Service role key only in edge functions. Nothing secret is committed. |

Email links (invitations, password resets) land on Supabase → Authentication → URL
Configuration → **Site URL**, which must be `https://electrical-department-lake.vercel.app`
(with that address under Redirect URLs), never localhost. The web app sees `type=invite` or
`type=recovery` in the address and asks for a password first (`cameByEmailLink`).

## 2. Foundation tables (migration 0001)

### sites

| column | type | notes |
| --- | --- | --- |
| id | uuid | pk |
| code | text | unique: `KAM`, `SEL`, `MAN`, `HRE` |
| name | text | Kamativi, Selous, Manhizi, Harare |
| is_archived | bool | |

Read: any active signed-in user. Write: `admin.sites` (insert needs it at all sites).

### areas

| column | type | notes |
| --- | --- | --- |
| id | uuid | pk |
| site_id | uuid | fk sites |
| name | text | e.g. "Plant – MCC room", "Camp – Block C"; unique per site |
| is_archived | bool | |

Read: any active signed-in user. Write: `admin.sites` at that site.

### profiles

| column | type | notes |
| --- | --- | --- |
| id | uuid | = auth.users.id (made by trigger on sign-up, `full_name`/`phone` from sign-up metadata) |
| full_name | text | |
| phone | text | |
| home_site_id | uuid | fk sites |
| avatar_url | text | storage path |
| active | bool | inactive users cannot sign in to data (RLS) |

Read: any active signed-in user. Write: self (name, phone, avatar, home site)
or `admin.users`. Only `admin.users` (all sites) may change `active` or
`is_archived`.

### roles, permissions, role_permissions, user_roles

- `roles(id, name)` — Technician, Storekeeper, Supervisor, Admin.
- `permissions(code pk, description)` — see list below.
- `role_permissions(role_id, permission_code)`.
- `user_roles(user_id, role_id, site_id null = all sites)`; revoking a role = archiving the row.

Read: self (own roles) and `admin.users`. Write: `admin.users` (all sites).

Permission codes (v0.1):
`jobs.view`, `jobs.create`, `jobs.assign`, `jobs.close`, `chat.use`,
`chat.manage`, `tools.view`, `tools.issue`, `docs.view`, `docs.manage`,
`checklists.manage`, `reports.approve`, `store.view`, `store.issue`,
`store.receive`, `store.adjust`, `mr.create`, `mr.approve`, `po.manage`,
`projects.manage`, `meetings.manage`, `stats.view`, `admin.users`, `admin.sites`.

Default role grants (seeded in 0001; change with a new migration):

| role | permissions |
| --- | --- |
| Technician | jobs.view, jobs.create, jobs.close, chat.use, tools.view, docs.view, store.view, mr.create |
| Storekeeper | jobs.view, chat.use, tools.view, tools.issue, docs.view, store.view, store.issue, store.receive, store.adjust, mr.create, po.manage |
| Supervisor | jobs.view, jobs.create, jobs.assign, jobs.close, chat.use, chat.manage, tools.view, tools.issue, docs.view, docs.manage, checklists.manage, reports.approve, store.view, mr.create, mr.approve, projects.manage, meetings.manage, stats.view |
| Admin | all |

### activity

`id, at, user_id, table_name, record_id, action (insert|update|archive|status), details jsonb`.
For updates, `details` holds `{column: {from, to}}` for changed columns.
Logged now for: sites, areas, profiles, roles, user_roles.

Read: `stats.view` at all sites, or the record's own readers (via function, added
per feature). Write: triggers only.

### notifications

| column | type | notes |
| --- | --- | --- |
| id | uuid | |
| user_id | uuid | recipient |
| site_id | uuid | |
| type | text | assigned, mentioned, overdue, reminder, approval, low_stock, meeting, general |
| title | text | |
| body | text | |
| link | text | `job:<uuid>` etc. |
| read_at | timestamptz | null = unread |
| created_at | timestamptz | |

Read/update (`read_at` only): own rows. Insert: functions and triggers only (`fn_notify`).
Realtime: INSERT on `notifications` filtered by `user_id = auth.uid()`.

### device_tokens

`id, user_id, token unique, platform (android|web), updated_at`. Read/write: own rows.
Push edge function `push-send` (week 2, Tafara) sends FCM for every new notification.

### code_counters

`site_id, prefix, last_no` — used only by `next_code`.

### schema_migrations

`filename, applied_at` — one row per applied migration. No app access.

## 2b. Every site visible to everyone (migration 0030)

- `permissions.every_site`: a permission marked so counts at every site for anyone who holds it at one site. Set for `jc.view, jobs.view, tools.view, docs.view, store.view, assets.view, reports.view, stats.view`. To wall a kind of record off again, set it back to false.
- `_can` follows it; `my_permissions()` returns those codes with `site_id` null, plus `site.member` rows for the sites the user has a role at (null = all).
- `_works_at(site)`: the user has a role at the site. Work stays there: job card writes (`_jc_for_write`, also open to the requester and the people on the job), old jobs (`_job_for_write`), daily report updates and SOP signatures raise `NOT_ALLOWED` at other sites. Every other write already needs a working permission at the site.
- Notifications, "who must sign" lists and `_user_can` still use roles at the site.
- Migration 0031 (`_roles_to_all_sites()`): the department is one team, so every existing site-only role became the same role at all sites (site-only rows archived; visible in the activity log). Since then everyone works at every site, gets every site's alerts and is in every site's group chat. New roles default to All sites in Admin → Users; picking one site still limits a role to it.
- App (24 November 2026): there is no site you are "in" and no site picker in the header. Lists show every site; `siteFilterProvider` (null = all sites) is the "All sites ▾" chip (`SiteFilterChip`) inside each page, and the choice carries between pages. `currentSiteProvider` is only the site new records start at (the filtered site, else the home site); forms that create something show `SiteField` to change it, and things made inside a document folder go to its site. One-site pages keep their own choice: the roster, the daily report (`reportSiteProvider`), stock and tool counts. Equipment and tools are synced to the device for every site. `SessionState.canAnywhere(code)` decides whether a page offers an action; `worksAt(site)` still hides work at a site where someone has a site-only role.

## 3. Foundation functions

| function | returns | who | what |
| --- | --- | --- | --- |
| `_active()` | boolean | internal (RLS) | signed-in user has an active, unarchived profile |
| `_can(p_code text, p_site uuid)` | boolean | internal (RLS) | user active and has a role granting the code at that site or all sites; `p_site` null = only all-site roles count |
| `_path_site(p_name text)` | uuid | internal (storage RLS) | site id from the first folder of an object path, or null |
| `my_permissions()` | table(code, site_id) | signed-in | the app loads this once after sign-in for `can()`; `site_id` null = all sites |
| `next_code(p_site uuid, p_prefix text)` | text | internal | `J-0001` style, per site, row-locked |
| `fn_notify(p_user, p_site, p_type, p_title, p_body, p_link)` | uuid | internal | inserts a notification |
| `fn_notify_permission(p_site, p_code, p_type, p_title, p_body, p_link)` | int | internal | notifies every active user holding a permission at a site |
| `fn_mark_read(p_ids uuid[])` | int | signed-in | marks own notifications read (null = all) |
| `fn_register_device(p_token text, p_platform text)` | void | signed-in | upsert device token |

Error codes so far: `NOT_ALLOWED`, `INVALID`.

## 4. Storage buckets

| bucket | used for | read | write |
| --- | --- | --- | --- |
| job-photos | before/after photos | `jobs.view` at the site | `jobs.create` / `jobs.close` |
| chat-files | photos, voice notes, files | conversation members | members |
| documents | SOPs, drawings, PDFs | `docs.view` | `docs.manage` |
| meeting-audio | meeting recordings (deleted after 30 days) | `meetings.manage` + attendees | attendees |

The site is the first folder of the path. `chat-files` and `meeting-audio`
policies (and the 30-day clean-up) are added with group chat (section 10) and
meetings (section 16); until then nobody can read or write them.

## 5. App side

- After sign-in: load `profiles` (self), `my_permissions()`, `sites`, `areas`; cache in drift
  (`app/lib/services/session_controller.dart`, Riverpod `sessionProvider`).
- `can(code, siteId)` on `sessionProvider` hides UI; the database still enforces with `_can`.
- Current site: the one picked in the site picker, else the home site, else the first site
  the user has a role at (`currentSiteProvider`).
- Outbox: `outbox(client_ref, action, payload jsonb, tries, last_error, created_at)`; each action maps to one function in this file.
  Network errors retry (every 30 s and on app resume); `CODE:` errors from the server stop
  after one try and are shown to the user. Outbox actions so far: `fn_mark_read`, `fn_register_device`.
- Realtime channels: `notifications:<user_id>` (week 1). Features add theirs here.

## 7. Jobs board (migration 0002)

### Tables (read-only for the app; writes go through functions)

| table | key columns | read |
| --- | --- | --- |
| `jobs` | `id`, `site_id`, `area_id`, `code` (J-0001, unique per site), `title`, `description`, `priority` (low/normal/urgent), `status` (open/taken/in_progress/waiting/done/cancelled), `waiting_reason`, `due_at`, `lat`, `lng`, `created_by`, `assignee_id`, `taken_at`, `closed_at`, `closed_by`, `close_note`, `recurrence_id`, `overdue_notified_at` | `jobs.view` at the site |
| `job_photos` | `id`, `job_id`, `kind` (before/after), `path` | job readers |
| `job_comments` | `id`, `job_id`, `author_id`, `body` | job readers |
| `job_recurrences` | `id`, `site_id`, `area_id`, `title`, `priority`, `every` (daily/weekly/monthly; more in 10b), `next_run`, `due_days`, `assignee_id` | `jobs.view` at the site |

### Functions

| function | who | what |
| --- | --- | --- |
| `fn_create_job(p_client_ref, p_site, p_area, p_title, p_description, p_priority, p_due_at, p_lat, p_lng)` | `jobs.create` | job id = client ref; urgent → notify `jobs.assign` |
| `fn_edit_job(p_job, p_title, p_description, p_area, p_priority, p_due_at)` | poster or `jobs.assign` | open jobs only |
| `fn_take_job(p_job)` | `jobs.close` | open → taken; `CONFLICT` if someone else took it |
| `fn_assign_job(p_job, p_user)` | `jobs.assign` | null = back to open; notifies the assignee |
| `fn_set_job_status(p_job, p_status, p_reason)` | assignee or `jobs.assign` (cancel: poster or `jobs.assign`) | in_progress, waiting (reason required), open (hand back), cancelled |
| `fn_close_job(p_job, p_note)` | assignee with `jobs.close`, or `jobs.assign` | needs a note and ≥1 after photo; notifies the poster |
| `fn_add_job_photo(p_client_ref, p_job, p_kind, p_path)` | `jobs.create` or `jobs.close` | path `<site>/job/<job>/<file>` in `job-photos` |
| `fn_comment_job(p_client_ref, p_job, p_body)` | job readers | notifies poster and assignee |
| `fn_job_assignees(p_site)` | job readers | people with `jobs.close` at the site + open job count |
| `fn_job_history(p_job)` | job readers | activity timeline |
| `fn_save_recurrence(p_client_ref, p_site, …, p_archived)` | `jobs.assign` | create/update/stop a recurring job |
| `fn_run_recurrences()` | pg_cron 04:00 UTC (06:00 Harare) | posts due recurring jobs |
| `fn_notify_overdue()` | pg_cron hourly | notifies assignee (or supervisors) once per overdue job |

Errors: `NOT_ALLOWED`, `NOT_FOUND`, `INVALID`, `CONFLICT`.

### App side
- Outbox actions: every function above except the cron and read ones.
- Photos upload first (pending uploads table), then their `fn_add_job_photo`.
- Cache: jobs at the current site (open + closed in the last 30 days) and people's names in drift.
- Realtime: `jobs:<site_id>` (jobs), `job:<job_id>` (comments, photos).
- Routes: `/board`, `/jobs/<id>`, `/jobs/recurring`. Notification link `job:<uuid>` opens `/jobs/<uuid>`.

## 8. Push notifications (migration 0003)

Every row inserted into `notifications` is also sent to the person's phones and browsers.

- Table `push_config` (one row, no client access): `endpoint` of the push-send function and a random `secret`.
- Trigger `notifications_push`: after insert on `notifications`, posts `{notification_id}` to the endpoint through pg_net with header `x-push-secret`. Does nothing while `endpoint` is null (local and test databases). A push failure never blocks the notification.
- `fn_register_device(p_token, p_platform)` (0001) and `fn_unregister_device(p_token)`: the signed-in person's own devices only. The app unregisters before sign-out.
- Service role only: `fn_push_job(p_notification, p_secret)` → `{id, type, title, body, link, tokens[]}`; `fn_push_drop_tokens(p_secret, p_tokens)` archives tokens FCM rejects.
- `fn_set_push_endpoint(p_url)`: owner only, called by CI after deploying the function.
- Edge function `push-send` (no JWT, checks the secret): sends through FCM HTTP v1 with the `FIREBASE_SERVICE_ACCOUNT` secret. Urgent types (`critical`, `overdue`, `assigned`, `reassigned`) go high priority.
- Links: `job:<id>` → `/jobs/<id>`, `chat:<id>` → `/chat/<id>`. Browser notifications open `APP_URL/#/<path>`.
- App: push stays off until `FirebaseConfig` has the project id and the platform's API key. Users switch alerts on from the Today card or More → Alerts on this device.

## 8b. Personal reminders (migration 0028)

"Remind me at 14:00 about EL-JC-2026-0142." Each person's own reminders.

- Table `reminders`: `user_id, site_id, remind_at, note (1–300), link (a record link such as jobcard:<id>, tool:<id>, doc:<id>), notified_at, is_archived`. Read your own only.
- `fn_create_reminder(p_client_ref, p_remind_at, p_note, p_link, p_site)`: any active user, for themselves; within a year; a time already passed (queued offline) goes off at the next minute. Repeats with the same `p_client_ref` return the reminder.
- `fn_cancel_reminder(p_reminder)`: your own, before it goes off.
- pg_cron `personal-reminders` every minute: `fn_send_due_reminders()` turns due reminders into a `reminder` notification (title "Reminder", body the note, link the record), so they reach the phone as a push.
- App: Menu → Reminders (`/reminders`: coming up, with ×, and what went off), ➕ New → Reminder, and "Remind me" (alarm icon) on a job card and on a tool. Quick times: in 1 or 3 hours, today 14:00, tomorrow 08:00, Monday 08:00, or any date and time. Setting and cancelling go through the outbox.

## 9. Users (migration 0004)

For system administrators only: `admin.users` at all sites (site-only admins are refused).

- `fn_admin_users()` → `id, email, full_name, phone, home_site_id, active, last_sign_in_at, created_at, roles` where `roles` is `[{role, site_id}]` (`site_id` null = all sites).
- `fn_set_user_profile(p_user, p_full_name, p_phone, p_home_site, p_active)`: name needed; you cannot switch yourself off.
- `fn_set_user_roles(p_user, p_roles jsonb)`: replaces all of a person's roles with `[{"role": "Technician", "site_id": uuid|null}]`. You cannot remove your own admin rights.
- Edge function `admin-users` (POST, caller's token): `{action: "create", email, password, full_name}` → `{id}`; `{action: "reset_password", user_id, password}` → `{ok: true}`. Errors are `{error: "CODE: message"}`. The sign-up trigger creates the profile; roles are then set with `fn_set_user_roles`. Both actions set `user_metadata.must_change_password = true`: the password is temporary, and the app sends that person to `/first-password` (no way past but choosing their own password or signing out); `auth.updateUser` with the new password and `data: {must_change_password: false}` clears it (Settings → Change password clears it too).
- App: More → Admin → People (`/admin/users`). Online only.

**Settings (migration 0021).** `fn_update_my_profile(p_full_name, p_phone, p_home_site)`: your
own name, phone and home site. `fn_save_site(p_id, p_code, p_name, p_archived)` and
`fn_save_area(p_id, p_site, p_name, p_archived)` (`admin.sites`; `p_id` null adds): site codes
are 2–5 letters and unique, area names unique within a site; a new site gets its default chat.
App: Menu → Settings (`/settings`: you, this device, admin, about) and Settings → Sites and
areas (`/admin/sites`). Passwords change with Supabase Auth `updateUser`.

## 10. Assets and planned maintenance (migration 0005)

A light asset register; jobs can point at an asset, so each asset has a job history.

- Table `assets`: `site_id, area_id, tag` (upper case, unique among live assets at a site), `name, kind, make_model, serial_no, notes`, `is_archived`. Readable with `jobs.view` at the site.
- `fn_save_asset(p_client_ref, p_site, p_area, p_tag, p_name, p_kind, p_make_model, p_serial_no, p_notes, p_archived)`: supervisors (`jobs.assign`); insert or edit by id; archive to remove.
- `jobs` gains `asset_id`, `maintenance_type` (`corrective` | `preventive`, default corrective) and `isolation_required` (default false).
- `fn_create_job(..., p_asset, p_maintenance_type, p_isolation_required)` and `fn_edit_job(..., p_asset, p_maintenance_type, p_isolation_required)`: new trailing parameters with defaults, so calls from older apps still work. In `fn_edit_job` a null `p_maintenance_type` leaves the asset, type and isolation unchanged.
- `job_recurrences` gains `asset_id` and `isolation_required`; `fn_save_recurrence(..., p_asset, p_isolation_required)`. Planned maintenance = a recurring job on an asset: `fn_run_recurrences` marks those jobs `preventive`.
- App: Board → Assets (`/assets`), asset page (`/assets/<id>`) with open/done counts, planned maintenance and job history, "Job on this asset". The job form has Asset, "Isolation (lock-out) required" and "Planned maintenance"; jobs needing isolation show a lock and a LOTO warning. Assets are cached on the device with the jobs (drift schema v3).

## 10b. Everyday plans, taking turns and shutdowns (migration 0058)

- `job_recurrences.every`: `daily`, `weekdays` (Monday to Friday), `weekly`, `monthly`, `quarterly`, `yearly`. `_recurrence_after(every, day)` gives the next run.
- `job_recurrences.rotation uuid[]` (people taking turns, in order) and `rotation_next` (whose turn). `fn_save_recurrence(..., p_rotation uuid[] default null)` keeps each person once, needs `jc.execute` at the site for each, and clears `assignee_id` when people take turns; a changed list starts again at its first person.
- `fn_run_recurrences`: the job goes to the next person in turn who is not `off` or `leave` in that day's roster, else the plan's one person. The plan stands for the assessment, so the job card goes from registered to awaiting assignment and `fn_assign_job_card` assigns it as the planner (the person gets the usual "assigned" alert). If that cannot be done the job waits for assignment and the person is told it is due. Nobody available: it waits for assignment.
- `work_closures` (`site_id` null = every site, `starts_on`, `ends_on` inclusive, `reason`): everyone reads; `fn_save_closure(p_id, p_site, p_starts, p_ends, p_reason, p_archived)` needs `jobs.assign` at the site (at every site for a null site). `_closed_on(site, day)` and `_next_open_day` are for the scheduler only. On a closed day (or a weekend, for `weekdays`) nothing is raised: `daily`/`weekdays` plans skip to the next open run, the others move to the day work reopens. The cron jobs `checklists-reminder`, `checklists-missed` and `daily-reports` do nothing while every site is closed.
- Seeded: the Christmas shutdown, 19 December 2026 to 3 January 2027 (every site; the last working day is 18 December, work starts again on 4 January).
- App: Planned maintenance (`/jobs/recurring`) has the frequencies as chips and "Who does it": by hand, one person, or take turns (tap people in order); the moon button opens Shutdowns and holidays (`/closures`, `lib/maintenance/closures.dart`). Home and Planned maintenance show a closure on now or starting within a month; the calendar names closed days.

## 10c. Public holidays, holiday messages and daily duties (migration 0059)

- `work_closures.kind` (`shutdown` | `holiday`) and `message` (≤ 400 characters, a greeting for the team). `fn_save_closure(..., p_kind default null, p_message default null)`: a null kind or message keeps the one saved. Zimbabwe's 2027 public holidays are seeded for every site with messages; the app's "Add public holidays for a year" (`lib/maintenance/zim_holidays.dart`: Easter by the Gregorian algorithm, Heroes' Day the second Monday of August and Defence Forces Day after it, a Sunday holiday moved to Monday) adds another year's, skipping days already covered. Home shows a holiday from a week before (a shutdown from a month before) and its message on the day and the three days before.
- Daily duties: `duty_rotas` (`site_id`, `name`, `every` daily | weekdays, `people uuid[]` the team in order, `starts_on`), `duty_tasks` (`rota_id`, `title`, `position`, `person_id` fixed person or null), `duty_done` (`task_id`, `day`, `done_by`, `note`; one per task and day). Read with `jobs.view` at the site; written only through the functions.
- `fn_save_duty_rota(p_id, p_site, p_name, p_every, p_people, p_tasks text[], p_people_for uuid[], p_archived)` (`jobs.assign` at the site): tasks keep their id (and ticks) while the title stays; dropped ones are archived.
- `fn_duties(p_site, p_day)` (site null = every site): each task with `person_id`. The team members not `off`/`leave` in the roster that day take the turning tasks in order, moved one step for each duty day since `starts_on`; a fixed task goes to its person unless they are away (then the team in turn). Nothing on closed days, or at weekends for weekdays rotas.
- `fn_mark_duty(p_task, p_day, p_done, p_note)` (anyone who works at the site; the day itself or up to 7 days after). Queued offline (outbox allow-list).
- No notifications: the app shows "Your duty today" in Home's Needs you. Page: `/duties` (`lib/duties/duties.dart`), in the Menu and the side bar.

## 10d. Faults and planned work (migration 0060)

- Not every job is a fault. The register form starts with "Kind of job" (`JobOrigin` in `register_screen.dart`, `/jobs/new?kind=fault|response|works|maintenance`; no kind = choose): Fault → `reactive`, Response / call-out → `emergency`, Electrical works → `installation` or `improvement`, Maintenance → `preventive` or `inspection`. Works and maintenance start at No impact and P4 and say "Requested by". The ➕ sheet has Report a fault and New job (choose).
- After `fn_register_job_card` the app calls `fn_set_job_kind(p_job, p_type)` (the registrar, or `jc.assess` at the site; ignored once assessed), which fills `job_cards.maintenance_type` (`reactive` for a fault). The assessment prefills from it and can change it; the job card shows the kind of planned work as a tag.

## 10e. Editing a job card (migration 0061)

- `fn_edit_job_card(p_job, p_area, p_location, p_reporter_name, p_department, p_asset, p_equipment_name, p_equipment_asset_no, p_equipment_location, p_category, p_title, p_description, p_impact, p_priority, p_requested_completion_at)`: engineers (`jc.assess` at the site) while it is open, or whoever registered it until someone is assigned. Site and number stay. A new priority resets the response and completion targets from `received_at`; raising it to P1 makes it critical and alerts. Changes land in `activity` (trigger).
- App: **Edit details** on the job card opens the register form prefilled (`/jobs/<number>/edit`); **Edit assignment** (was Reassign) opens the assignment as it stands.

## 11. Tools register (migration 0006)

Who holds which tool, when it is due back, and when calibration is due.

- Table `tools`: `site_id, code (T-0001), name, kind, serial_no, condition (good | needs_repair | damaged | lost), calibration_due, notes, photo_path, holder_id, issued_at, due_back, last_counted_at`. Read with `tools.view`.
- Table `tool_issues`: one row per time a tool goes out: `issued_to, issued_by, issued_at, due_back, signature_path, returned_at, returned_by, return_condition, return_note`.
- `fn_save_tool(p_client_ref, p_site, p_name, p_kind, p_serial_no, p_calibration_due, p_notes, p_condition, p_archived, p_photo_path)`: `tools.issue`; new tools get the next T- code. A tool that is out cannot be removed.
- `fn_issue_tool(p_client_ref, p_tool, p_to, p_due_back, p_signature_path)`: `tools.issue`; the person must hold `tools.view` at the site; damaged or lost tools cannot go out. Notifies the person (`tool:<id>`).
- `fn_return_tool(p_tool, p_condition, p_note)`: `tools.issue`; a note is needed unless the tool is good; supervisors hear about damaged returns.
- `fn_count_tools(p_site, p_tools uuid[])`: monthly count; sets `last_counted_at` on the tools seen.
- `fn_site_people(p_site, p_code)` → `id, full_name` of active people holding a permission at a site (pickers).
- pg_cron `tools-reminders` daily 07:15 Harare: overdue returns (holder and store, once) and calibration due within 7 days (store, once per due date).
- Storage bucket `tool-files`: `<site_id>/tool/<tool_id>/signature-<id>.png` and photos; read `tools.view`, upload `tools.issue`.
- App: Menu → Equipment & tools (`/equipment?side=tools`; `/tools` redirects there): search, In store · Out · Overdue back · Calibration due tiles and filters; `/tools/<id>` (lend with on-screen signature, take back with condition; tabs Who had it · Jobs · Details), `/tools/count`. Cached offline (drift schema v7); all writes go through the outbox.
- Since 0026 a tool is out while it has an open `tool_issues` row; `holder_id` is the app user holding it (null for someone outside the app) and `holder_name` always says who. Tools whose calibration has expired cannot be lent or issued.

## 11b. Tool issue forms and tools on job cards (migration 0026)

The paper tool issue form in the app: several tools to one person, who may work for another company and not use the app, with the project team lead, place, expected return date, each tool's condition out and back, and three signatures each way.

- Table `tool_issue_forms`: `site_id, code (TI-0001), issued_by, issued_at, recipient_id (app user or null), recipient_name, recipient_role, company, team_lead, location, job_card_id, due_back, remarks, issuer_signature, recipient_signature, lead_signature, status (out | part_returned | returned), returned_at, received_back_by, return_issuer_signature, return_recipient_signature, return_lead_signature, return_remarks`. Read with `tools.view`.
- `tool_issues` gains `form_id, qty, issue_condition`; `issued_to` is null for someone outside the app. `tools` gains `holder_name, issue_form_id`.
- `fn_issue_tools(p_client_ref, p_site, p_items, p_to, p_name, p_role, p_company, p_team_lead, p_location, p_due_back, p_remarks, p_signatures, p_job_card default null)`: `tools.issue`. `p_items` is `[{tool_id, qty, condition}]` (1–100 tools, condition good or needs_repair); `p_to` an app user with `tools.view` at the site, or null with `p_name`; `p_signatures` `{issuer, recipient, lead}` storage paths. Every tool must be in the site's register, in store, not damaged or lost, and in calibration. Gives the next TI- code; repeats with the same `p_client_ref` return the form. Notifies an app-user recipient (`toolform:<id>`). With `p_job_card`, the tools are also linked to that job card.
- `fn_return_tools(p_form, p_items, p_signatures, p_remarks)`: `tools.issue`. `p_items` is `[{tool_id, condition, note}]`; a note is needed unless good; tools already back are skipped. Part returns are allowed; the form becomes `returned` when the last tool is back. Supervisors hear about damaged or lost tools. `fn_return_tool` on one tool also updates its form.
- Overdue reminders for someone outside the app go to the store only, with the holder's name.
- **Repair job cards:** a tool taken back `damaged` or `needs_repair` (on a form or with `fn_return_tool`) gets a job card "Repair T-… name" (source `direct`, P3, minor impact, location "Tool store", reporter the store person), registered by the system on the store's behalf since storekeepers lack `jc.register`. The tool is linked to it (`job_card_tools`) and `tools.repair_job_card_id` points at it; `jc.assess` holders are notified. While that job card is open, another damaged return does not open a second one.
- **Repaired:** closing a tool's repair job card (status `closed`) sets the tool back to `good` and clears `repair_job_card_id` (trigger `job_cards_tool_repaired`, migration 0028); the store (`tools.issue`) is told "T-… is repaired and back in service". A cancelled repair job card leaves the tool as it is.
- **Calibration certificates:** table `tool_certificates (tool_id, path, file_name, issued_on, valid_until, uploaded_by, uploaded_at)`, read with `tools.view`. `fn_add_tool_certificate(p_client_ref, p_tool, p_path, p_file_name, p_issued_on, p_valid_until)`: `tools.issue`; the file is uploaded first to `tool-files` under `<site_id>/tool/<tool_id>/`; the newest valid-until becomes the tool's `calibration_due` (an older certificate never shortens it) and calibration reminders start again.
- Table `job_card_tools (job_card_id, tool_id, linked_by, linked_at)`: the tools a job needs or used. `fn_link_job_card_tool(p_job_card, p_tool, p_linked)`: the job card's team, its registrar, `jc.assign`, `jc.assess` or `tools.issue`, until the job card is closed or cancelled; the tool must be in the job card site's register. Read with `jc.view`.
- Signatures in `tool-files`: `<site_id>/form/<form_id>/<issue|return-…>-<issuer|recipient|lead>-<id>.png`.
- App: Equipment & tools → **Forms** (`/tools/forms`: Out · Returned · All, search), **New form** (`/tools/forms/new?tools=<ids>&job=<job card id>`: someone else or an app user, team lead, place, return date, tools from the register or added on the spot, quantity and condition each, remarks, three signatures), the form page `/tools/forms/<id>` (tools with condition out and back, signatures, **Take back** part or all with condition per tool and the return signatures, **PDF** laid out like the company's paper form). A job card's Assignment tab has **Tools** (add or remove, who has each, "Issue … in store on a form"); a tool's page has a **Jobs** tab (including its repair job cards) and, on Details, **Calibration certificates** (upload a PDF or photo with its dates; tap to open). **Who has what** (`/tools/holders`, the people icon on the tools side) lists everyone holding tools now, app users and people on forms with their company, overdue first. Forms are online to view; issuing and taking back work offline through the outbox.

## 11c. Tool statistics (migration 0036, issue #27)

- `fn_tool_stats(p_site, p_from, p_to)` → jsonb, read only: `tools.view` at the site, or with `p_site` null every site the caller can see (All my sites). `INVALID` when `p_from` is after `p_to`.
  - `totals`: returned, lost, damaged and late in the range; overdue now; calibration expired and due within 30 days.
  - `losses`: tools that came back `lost` in the range, with who had them (app user or the form's recipient) and their company.
  - `late`: returns in the range after their `due_back`, with `days_late`, plus tools still out past their due date (`still_out`), worst first.
  - `damage`: returns `damaged` or `needs_repair` in the range, with the repair job card opened for it (number and status).
  - `calibration`: tools whose calibration expired or is due within 30 days (`expired`).
  - `people`: per person and company, how many returned, lost, damaged and late, the worst first.
- Not built: purchase or repair costs, utilisation.
- App: **Tool stats** (`/tools/stats`; the chart icon on Equipment & tools, or Menu): 7 days · 30 days · 90 days · Year, All my sites, the totals as tiles, then Losses, Late returns, Damage (tap the repair job card), Calibration and By person.

## 12. SOPs and documents (migration 0007)

Per-site documents with versions, read-and-sign acknowledgement, and links to jobs.

- Table `documents`: `site_id, code (S-0001), title, category (sop | drawing | manual | form | other), needs_ack, current_version`. Read with `docs.view`.
- Table `document_versions`: `document_id, version, path, file_name, mime_type, size_bytes, note`. Files live in the `documents` bucket at `<site_id>/doc/<document_id>/<file>` (upload needs `docs.manage`).
- Table `document_acks`: `document_id, version, user_id, acked_at`. You read your own; supervisors read all.
- Table `job_documents`: `job_id, document_id`.
- `fn_save_document(p_client_ref, p_site, p_title, p_category, p_needs_ack, p_archived)`: `docs.manage`; new documents get the next S- code.
- `fn_add_document_version(p_client_ref, p_document, p_path, p_file_name, p_mime_type, p_size_bytes, p_note)`: `docs.manage`; the path must be in the site's folder; becomes the current version. If the document needs acknowledgement, everyone with `docs.view` is notified (`doc:<id>`).
- `fn_acknowledge_document(p_document, p_version)`: the current version only (`CONFLICT` if a newer one exists).
- `fn_document_acks(p_document)` → `user_id, full_name, acked_at` for the current version (supervisors).
- `fn_link_document(p_job, p_document, p_linked)`: the job's poster, assignee or a supervisor; same site only.
- App: More → Library → Documents & SOPs (`/documents`, filters All / To sign / categories), `/documents/<id>` (open, sign, who has signed, versions, edit or new version). Images open in the app; PDFs and drawings open in the phone's or browser's viewer through a one-hour signed link. Jobs show a Documents panel to attach SOPs. Online only for now (no offline file copies yet).

## 12b. Document folders and the library screen (migration 0029)

- Table `document_folders`: `site_id, name (2–60), created_by, is_archived`. Names are unique per site among folders that are not archived. Read with `docs.view`.
- `documents.folder_id`: the folder a document is in, or null.
- `fn_save_folder(p_client_ref, p_site, p_name, p_archived)` → the folder: `docs.manage`; creates, renames or archives. `CONFLICT` when the name is taken, `INVALID` for a name under 2 or over 60 characters. Archiving moves the folder's documents out (to no folder); nothing is deleted.
- `fn_move_documents(p_documents uuid[], p_folder)` → how many moved: `docs.manage`; all documents at one site, and the folder at that site (`INVALID` otherwise); `p_folder` null moves them out of folders.
- Both are on the outbox allow-list.
- App (`/documents`): folders with file count, size and how many to sign; a grid or list view remembered on the device (list has Updated, Added by, Size and Signed columns on wide screens); filters All / To sign / Recent (30 days) / Added by me plus the type; coloured file-type badges (PDF, DOC, XLS, PPT, DWG, IMG). Upload takes several files at once, each its own document titled from its file name, with the folder, type and signing chosen once and progress per file. Each document's ⋮ menu: open, download, share in a chat (`doc:<id>`), copy a 7-day signed link for someone without the app (supervisors), move to folder, edit or new version, archive. Supervisors see how many people signed the current version.

## 12c. Documents as a file manager (migration 0054)

- `document_folders.parent_id`: folders inside folders (null = the top of the site's
  library), up to 8 levels. Names are unique among a folder's live children.
- `fn_save_folder(p_client_ref, p_site, p_name, p_archived, p_parent default null)`:
  `p_parent` places a new folder; renaming keeps a folder where it is. Archiving a
  folder archives its subfolders too and moves their documents up to its parent
  (nothing is deleted).
- `fn_move_folder(p_folder, p_parent)` → the folder: `docs.manage`; same site; never
  into itself or its own subfolders (`INVALID`); `CONFLICT` for a name already there.
- `document_stars (user_id, document_id)`: each person's starred documents (read your
  own). `fn_star_document(p_document, p_starred)` → the new state; needs `docs.view`.
- `fn_move_folder` and `fn_star_document` are on the outbox allow-list.
- App (`/documents`): a path bar (Documents › Drawings › MCC-3; Back goes up a
  level), each level's folders and files (folders show how many folders and files
  are inside at any depth), sort by name, last updated, size or type (remembered),
  Starred and Recent filters, search by name, code or file name across the current
  folder and every folder under it (each hit shows where it is). Select files (✓ in
  the top bar, or a long press on a phone) to share them in a chat (one message
  tagging each, migration 0053), star, move or archive them together. A file's ⋮
  adds Star, Rename and Properties (type, size, version, folder, who added it,
  signatures, and the chats it is tagged in via `fn_document_mentions`). Folders
  have Rename, Move and Archive. With a mouse, drag files onto a folder.

## 12d. File viewer and files kept on the phone (app only)

- Opening a document shows it inside the app (`lib/documents/viewer/file_viewer.dart`):
  PDFs page by page (drawn by Android, or by PDF.js in browsers, through the
  `printing` package; tap a page to zoom), images with pinch zoom, and text files
  (txt, log, md, json, xml). Each kind is one `FileViewer` in `fileViewers`:
  - **Excel** (.xlsx/.xlsm, `table_view.dart`): every sheet as a tab, column letters and
    row numbers, first 5,000 rows; **CSV/TSV** as one table (quoted fields kept).
  - **Word** (.docx, `docx.dart` + `word_view.dart`): headings, bold/italic/underline,
    bullet and numbered items, alignment, tables and pictures on a white page (no page
    layout, headers or footers).
  - **Web pages** (.html, `html_view.dart`): browsers use a sandboxed iframe (no scripts,
    forms or access to the app); Android a web view with JavaScript off
    (`webview_flutter`). Links open in the browser.
  - **DXF drawings** (`dxf.dart` + `dxf_view.dart`): lines, polylines, circles, arcs,
    ellipses, text and blocks (INSERT, moved, scaled and rotated, 4 levels) in AutoCAD
    colours on a dark sheet; pinch or scroll to zoom, double-tap to fit. Hatches and
    binary DXF are not drawn.
  - **Not shown in the app** (`plannedViewers`): DWG (AutoCAD's closed format: export a
    PDF or DXF), .doc and .xls (save as .docx/.xlsx), PowerPoint (save as PDF). They
    offer **Open with another app** (phones) or **Download** (browsers) and are not
    downloaded until asked.
- **Keep on this phone** (Android; ⋮ menu, or ⬇ in the viewer) saves the current
  version in the app's own storage (`offline/offline_docs.dart`; index in shared
  preferences `offline_documents`). Kept files open without signal, show a green ⬇ on
  their tile and an **On this phone** filter, and are downloaded again when a newer
  version appears (each time the list loads online). Without signal an older kept
  version still opens.
- The document list and folders are saved on the device each time they load
  (`documents:<user>:<site>`, `document_folders:<site>`), so the library can be
  browsed without signal.

## 13. Checklists and daily report (migration 0008)

- `checklist_templates` (`site_id, area_id, name, description, frequency daily|weekly|monthly, assignee_id`) and `checklist_items` (`position, label, kind check|number|text, unit, min_value, max_value, photo_required`).
- `checklist_runs` (`template_id, site_id, run_date, done_by, done_at, notes, failed_count`) and `checklist_answers` (`ok, value, text_value, photo_path, comment, failed, job_id`).
- `fn_save_checklist_template(p_client_ref, p_site, p_area, p_name, p_description, p_frequency, p_assignee, p_items jsonb, p_archived)`: `checklists.manage`; items `[{id, label, kind, unit, min, max, photo_required}]` in order; items left out are archived.
- `fn_submit_checklist(p_client_ref, p_template, p_answers jsonb, p_notes)`: `jobs.close`; every item answered, photos where required; a not-OK tick or a reading outside its limits is failed and raises a job.
- `fn_site_checklists(p_site)` → each template's `due_by` (end of its period), and this period's `done_at, done_by, failed_count`.
- pg_cron 15:00 Harare: rounds whose period ends today and are not done remind the assignee (or everyone on site); 19:00: supervisors hear they were missed (`checklist:<id>`). Once per period each.
- Daily report: `daily_reports` (`site_id, report_date, code R-, summary jsonb, status open|approved, supervisor_comment`) and `report_updates` (`body, photo_paths`). `fn_build_daily_report(p_site, p_date)` (also nightly 19:10 for every site) sums up jobs opened/closed, checklists done/missed and tools; `fn_add_report_update(p_client_ref, p_site, p_date, p_body, p_photo_paths)`; `fn_approve_report(p_report, p_comment)` (`reports.approve`). Photos go to `job-photos` under `<site_id>/checklist/...` and `<site_id>/report/...`.
- App: More → Library → Checklists (`/checklists`): status per round (done, failed, due today), supervisors build templates; `/checklists/<id>` runs a round offline (templates cached on the device). The daily report screen and PDF export are next.

## 13b. Electrical store (migrations 0032 and 0033, issue #12)

- Table `store_items`: `site_id, code (I-0001), name, unit, category (cable | breakers | lugs | glands | lamps | fittings | consumables | other), bin, min_level, on_hand`. One live item per site, name and unit. `on_hand` never goes below 0 and changes only through the functions below. Read with `store.view`.
- Table `stock_moves`: `id (the client ref), item_id, site_id, kind (receive | issue | return | adjust | count), qty (signed: + in, - out), balance_after, job_card_id, to_user, to_name (for a return: who brought it back), note (for an adjustment: the reason), count_id, created_by, created_at`. `on_hand` always equals the sum of an item's moves. Read with `store.view`.
- `fn_save_item(p_client_ref, p_site, p_name, p_unit, p_category, p_bin, p_min_level, p_archived)`: `store.adjust`; new items get the next I- code; `CONFLICT` for the same name and unit.
- `fn_receive_stock(p_client_ref, p_item, p_qty, p_note)`: `store.receive`; qty above 0.
- `fn_issue_stock(p_client_ref, p_item, p_qty, p_job_card, p_to, p_to_name, p_note)`: `store.issue`; to a job card at the item's site, an app user or a named person; `INVALID: Only N unit of … in stock` rather than going negative.
- `fn_return_stock(p_client_ref, p_item, p_qty, p_job_card, p_from, p_from_name, p_note)`: `store.receive`; unused stock coming back from a job card at the item's site, an app user or a named person.
- `fn_adjust_stock(p_client_ref, p_item, p_delta, p_reason)`: `store.adjust`; a signed correction with a reason of 3 to 300 characters; never below 0.
- `fn_submit_count(p_client_ref, p_site, p_lines, p_note)` → the count: `store.adjust`; `p_lines` is `[{item_id, counted, counted_at?}]` for items at the site. Tables `stock_counts (id, site_id, note, items, differences, created_by, created_at)` and `stock_count_lines (count_id, item_id, expected, counted, counted_at)` keep every count. Since 0039, `counted_at` (when the line was typed on the phone; kept within the last 14 days and never after now; default now) sets `expected` to stock on hand at that time (on hand now less the moves since), and an item that differs gets a `count` move of `counted − expected`, so moves made after the count stay; stock never goes below 0 (the move's note says so). Linked by `count_id`. Read with `store.view`; the app lists them at `/inventory/counts`.
- Repeats with the same `p_client_ref` return the first move or count. The item row is locked for each move.
- Low stock: when any move (an issue, an adjustment or a count) takes an item from at or above its `min_level` to below it, `store.issue` and `mr.approve` holders get a `low_stock` notification (`item:<id>`).
- All six are on the outbox allow-list.
- App: Menu → **Inventory** (`/inventory`, renamed from Store; old `/store` links redirect: search by name, I- code or bin; All · Low stock · categories; stock in red when empty, amber when low), `/inventory/<id>` (stock on hand, **Issue** to a job card or a person, **Receive**, **Take back**, **Adjust** with a reason, every movement with who and when; edit or archive the item), **Count stock** (`/inventory/count`, the # icon: items sorted by bin, type what is on the shelf, differences shown as you go; only the items counted are sent). The stock list is saved on the device each time it loads; without signal (or after 8 s of weak signal) the saved copy shows with when it was saved. Moves, counts and item edits queue offline.
- Issuing to projects waits for projects (issue #14).

## 14. Safety check, escalation, audit log (migration 0009)

Adopted in a light form from Tafara's CMMS phase 2.

- `job_safety_checks` (`job_id, user_id, items, reference, checked_at`). `fn_record_safety_check(p_client_ref, p_job, p_items, p_reference)`: the assignee or a supervisor; every item in `_safety_items()` and a lock or permit number. A job with `isolation_required` cannot move to `in_progress` without a check recorded since it was taken (trigger `jobs_safety_guard`).
- `fn_escalate_jobs()` every 10 minutes: urgent jobs still open 30 minutes after posting → `jobs.assign` (once, `urgent_escalated_at`); jobs more than a day past due → `checklists.manage` (once, `overdue_escalated_at`).
- `activity` is readable by `admin.users` (all sites) as well as `stats.view`: More → Admin → Audit log (`/admin/activity`).
- Profiles without a name are named from their email (`_name_from_email`), on sign-up and once for existing accounts.
- App: Start on an isolation job opens the safety check sheet; theme toggle in the top bar, light by default.

## 15. Requests and priority targets (migration 0010)

Adopted in a light form from Tafara's PR #19, on top of the jobs board.

- Permission `req.create` (new role **Requester**, and every existing role). Record code `RQ-`.
- Table `job_requests`: `site_id, area_id, code, title, description, department, priority, status (new | accepted | declined), requested_by, decided_by, decided_at, decline_reason, job_id`. Requesters read their own; `jobs.assign` reads the site's.
- `fn_create_request(p_client_ref, p_site, p_area, p_title, p_description, p_department, p_priority)`: notifies `jobs.assign` (`request:<id>`).
- `fn_accept_request(p_request, p_priority, p_assignee)`: posts the request as a job (description names the requester and RQ- code), optionally assigns it, tells the requester. `fn_decline_request(p_request, p_reason)`: reason required, tells the requester. When the job is done the requester is told (trigger `jobs_tell_requester`).
- Table `priority_targets` (`priority, respond_minutes, close_hours`; defaults urgent 30 min / 24 h, normal 4 h / 72 h, low 24 h / 7 days). A job inserted without `due_at` gets `created_at + close_hours` (trigger `jobs_default_due`). The urgent escalation uses the urgent response time. `fn_set_priority_target(p_priority, p_respond_minutes, p_close_hours)`: `admin.users` at all sites.
- App: More → Library → Requests (`/requests`: incoming for supervisors, mine for everyone; new request form; accept as a job with priority and assignee, or decline with a reason); More → Admin → Priority targets (`/admin/targets`). "Requests to decide" appears under Needs attention.

## 16. Chat (migration 0011; pins 0018)

Groups and direct chats for people with `chat.use`. Every site has a default group and
the department has one; members are kept in sync with roles (`fn_sync_default_chats`, and
triggers on `user_roles` and new sites).

- Tables (members read, nobody writes directly): `conversations` (`kind` group | direct,
  `title`, `site_id`, `is_default`, `last_message_at`, `last_message_preview`),
  `conversation_members` (`role`, `last_read_at`, `pinned`), `messages` (`kind` text |
  photo | voice | file | record | system, `body`, `attachment_path/name/size`,
  `duration_ms`, `reply_to`, `record_link`, `mentions`), `message_reactions`.
- `fn_send_message(p_client_ref, p_conversation, p_kind, p_body, p_attachment_path,
  p_attachment_name, p_attachment_size, p_duration_ms, p_reply_to, p_record_link,
  p_mentions)`: queued offline (idempotent on `p_client_ref`). Attachments live in the
  `chat-files` bucket at `<conversation id>/<message id>/<file>` (members only). Record
  links are `jobcard:`, `asset:`, `tool:` or `doc:` + uuid. Mentioned members get a
  `mentioned` notification. Since 0055 everyone else not muted gets a `chat`
  notification for every message: their unread one for that chat is replaced (so it
  pushes again, newest text, one line per chat); muted members get none. push-send
  sends `chat` and `mentioned` at high priority.
- **Tags (migration 0053):** `messages.links` is a list of up to 10 `{label, link}`;
  `label` is the highlighted text in `body` (e.g. `#LOTO procedure`), `link` is
  `doc:`, `jobcard:`, `asset:`, `tool:`, `item:`, `project:`, `mr:` or `po:` + uuid.
  `fn_send_message` takes them as an optional last argument `p_links` (older apps send
  none); repeats are dropped, bad ones are `INVALID`. Nothing is copied: a tagged
  document opens at its newest version. Forwarding keeps the tags.
  `fn_document_mentions(p_document)` → `message_id, conversation_id,
  conversation_title, author_name, created_at`: where a document is tagged, in chats
  the caller is in (newest 50). App: typing `#` in the message box suggests files
  first, then job cards and other records (`fn_search_records`); tags show in blue and
  open their record; tagged files also show a card (type, code, version, size).
- `fn_unsend_message(p_message)`, `fn_react(p_message, p_emoji)` (again removes it),
  `fn_mark_conversation_read(p_conversation)`, `fn_open_direct(p_client_ref, p_user)`,
  `fn_create_group` / `fn_update_group` (`chat.manage`), `fn_leave_conversation`,
  `fn_pin_conversation(p_conversation, p_pinned)`.
- Reads: `fn_my_conversations()` (unread counts, `pinned`, `last_read_at`, `call_live`;
  pinned first), `fn_search_records(p_query)` for the # picker, `fn_chat_people()`.
- Realtime: `messages`, `message_reactions`, `conversation_members`, `conversations`. A
  presence channel `online` (key = user id) shows who has the app open; broadcast
  `typing` `{c, u}` shows who is typing. Neither is stored.
- App: `/chat` (two panes from 1000 px), `/chat/<id>`. Voice notes are AAC (phones) or
  Opus/WebM (browsers). The chat list and the latest 50 messages of each opened chat are
  kept on the device (`CachedJson`) for reading without signal.
- **Ticks, delete for me, forward (migration 0044):** `message_receipts` (`message_id`,
  `conversation_id`, `user_id`, `delivered_at`, `read_at`; members read, nobody writes
  directly; in realtime). `fn_mark_delivered(p_conversation default null)` marks others'
  messages (last 30 days) as on this phone: one chat, or all of the caller's chats. The
  app calls it at start and when a message arrives while it runs. Opening a chat
  (`fn_mark_conversation_read`) also marks its messages read. A chat or mention push that
  reaches an Android phone in the background is reported to the `push-received` edge
  function (`{notification_id}`, `verify_jwt = false`; the id is the proof) which runs
  `fn_push_received` (service role only: chat alerts → delivered, call alerts →
  `fn_call_rang`). `fn_message_ticks(p_conversation)` returns `message_id, recipients,
  delivered, read` for the caller's own latest 200 messages (recipients = members who
  had joined when it was sent, apart from the sender): one tick sent, two grey ticks on
  every phone, two blue ticks read by all. `fn_message_info(p_message)` lists each
  recipient with `delivered_at` and `read_at`. `message_hidden` +
  `fn_hide_messages(p_messages uuid[])` (queued offline) hide messages for the caller
  only. `fn_forward_message(p_client_ref, p_message, p_conversation, p_attachment_path)`
  re-sends a message the caller can see into another chat with `messages.forwarded =
  true`; for photos, voice notes and files the app first copies the file to
  `<target chat>/<new message id>/<file>` (online only). The server sends one `chat`
  push per chat until it is opened, so later messages get two ticks when the app opens
  or receives them live.

- **Chat extras (migration 0046):** messages `kind` may be `video` (chat-files, up to 2
  minutes, 720p on phones); `messages.edited_at` and `fn_edit_message(p_message, p_body)`
  (own text, 15 minutes); `message_stars` + `fn_star_message(p_message, p_on)`;
  `conversation_members.muted_until` (`fn_mute_conversation(p_conversation, p_until)`,
  `'infinity'` for always; the push trigger skips `chat` alerts for muted chats, mentions
  still push) and `archived_at` (`fn_archive_conversation(p_conversation, p_on)`;
  `fn_my_conversations.archived` until a newer message); `profiles.last_seen_at`
  (`fn_seen()`, when the app goes to the background); `conversations.description` and
  `photo_path` (`<chat>/group/…` in chat-files; `fn_update_group_info`). App: group info
  at `/chat/<id>/info`, starred at `/chat/<id>/starred` and `/starred`, search in a chat,
  in-app camera, downloads kept on the phone. These calls are online only (not queued).

- **Chat list (migration 0049):** `conversation_members.favourite` and
  `fn_favourite_conversation(p_conversation, p_on)`; `fn_my_conversations` also returns
  `favourite`, `mentions` (your unread @mentions there), `last_author_id`, `last_kind` and,
  when the last message is yours, `last_tick` (`sent` | `delivered` | `read`, everyone).

- **Profile photos (migration 0050):** private `avatars` bucket at `<user id>/<file>`;
  active users read, each person adds only in their own folder (no update/delete).
  `fn_set_my_avatar(p_path)` saves it in `profiles.avatar_url` (null removes). The app signs
  links for everyone's photo (`avatarUrlsProvider`, refreshed every 50 minutes) and
  `AppAvatar(userId: …)` shows them. Settings → your details → Change photo.

- **Polls (migration 0052):** `polls` (question, `options text[]` 2–12, `multiple`) and
  `poll_votes` (members read; realtime). `fn_create_poll(p_client_ref, p_conversation,
  p_question, p_options, p_multiple)` posts the question as a text message (`📊 …`,
  `record_link poll:<id>`); `fn_vote_poll(p_poll, p_options int[])` replaces your vote (empty
  takes it back). Online only.
- **Location:** a text message `📍 Location` + a Google Maps link (queued offline like any
  text); the app shows it as a map card (one OpenStreetMap tile, attributed).

## 16b. Calls (migration 0017)

Voice and video calls in any chat, on LiveKit Cloud. A chat's call is the room
`chat-<conversation id>`. `fn_start_call(p_conversation)` checks the caller is a member with
`chat.use`, records `conversation_calls` and, when no one joined in the last 30 minutes,
tells the other members ("<name> started a call", type `meeting`, link `call:<id>` →
`/chat/<id>/call`). The `livekit-token` edge function calls it with the user's sign-in and
signs a two-hour LiveKit token (HS256) with `LIVEKIT_API_SECRET`; it returns `{ url, token,
room, title }`, or 503 `UNAVAILABLE` until `LIVEKIT_URL`, `LIVEKIT_API_KEY` and
`LIVEKIT_API_SECRET` are set as Supabase secrets. Calls start with sound only; cameras are
optional.

**Pins and call history (migrations 0018–0020).** `fn_pin_conversation(p_conversation,
p_pinned)` pins a chat for the caller; `fn_my_conversations` also returns `pinned`,
`last_read_at` (for the "New messages" line) and `call_live`, pinned chats first. Each call
is a row in `calls` (`video`, `message_id`, `started_at`, `answered_at`, `ended_at`) with
`call_participants` (`joined_at`, `last_seen_at`, `left_at`); members can read both.
`fn_start_call(p_conversation, p_video default false)` joins the chat's live call or starts
one: a system message ("<name> started a call", `record_link call:<chat>`), the chat
preview, and a `meeting` notification; it returns `call_id` too, which `livekit-token`
passes on (the app sends `{ conversation_id, video }`). While in a call the app sends
`fn_call_heartbeat(p_call)` every 30 seconds and `fn_leave_call(p_call)` when it leaves. A
call is live while someone in it was seen in the last 90 seconds; the last one out ends it.
In a direct chat, `fn_leave_call` also hangs up the one person left (0057), so the call ends
for both; a heartbeat never rejoins someone who left (the app retries `fn_leave_call` on a weak line).
A call nobody else answered is missed and the others get "Missed call from <name>" (link
`chat:<id>`). `fn_conversation_calls(p_conversation)` lists a chat's calls with `status`
(live | missed | ended) and `in_call`. A direct call that rings 45 seconds with no answer
hangs up in the app. `conversation_calls` (0017) is no longer written.

- **Calling, ringing, timer (migration 0043):** `calls.rang_at` is set when the callee's Android phone shows the incoming call: the app posts `{notification_id}` (the call alert's id, which only that phone received) to the `call-ringing` edge function (renamed `push-received` in 0044; `verify_jwt = false`, works from the background without a sign-in), which runs `fn_call_rang` (service role only). The caller's screen shows "Calling…" until then, "Ringing…" after, and starts the call timer only when someone joins. Browsers don't ring, so a call to someone on the web shows "Calling…" until they join.

- **Calls list, minimised calls, screen sharing, raise hand (migration 0045):**
  `fn_my_calls(p_limit default 100)` lists calls in the caller's chats (since they joined
  each chat), newest first: `call_id, conversation_id, title, is_direct, other_user_id,
  video, direction` (outgoing = you started it, incoming = you joined, missed),
  `started_by, started_at, answered_at, ended_at, seconds` (from answer to end) and `live`.
  `fn_missed_call_count()` counts missed calls since `fn_calls_seen()` (opening the calls
  list; stored in `call_log_seen`, read-only to the app). App: `/calls`, from the phone
  button in Chat, with a missed-call badge. The call itself lives in an app-wide
  `CallController`, so back or ⌄ minimises it with a green "Tap to return to call" bar
  on every screen; only the red button, the notification's Hang up or no answer end it.
  Android phones can share their screen (screen-capture permission, then a
  `mediaProjection` foreground service from `flutter_background` while sharing); viewers
  can pinch-zoom a shared screen. Raise hand is the LiveKit participant attribute `hand`
  (milliseconds when raised, `0` when lowered; `livekit-token` grants
  `canUpdateOwnMetadata`), shown on tiles and in order of raising.

- **Chair controls (edge function `call-admin`):** `{conversation_id, action, identity?}` with
  the user's sign-in; actions `mute`, `mute_all`, `lower` (one hand, or all without
  identity), `remove`, `end`, `check` (`{chair}`). The chair is the meeting's chair or
  `meetings.manage` while a meeting is on (15 minutes before to an hour after), else whoever
  started the live group call or a chat owner; direct calls have none. It calls LiveKit's
  RoomService (MutePublishedTrack, UpdateParticipant, RemoveParticipant, DeleteRoom) and
  sends the person a reliable data message on topic `chair` (`{a: muted|removed|ended}`).
  Video quality (Auto, Low 360p, Audio only) is kept on the device
  (`call_video_quality`); Android shows picture-in-picture when leaving the app in a call.
- **Add people (migration 0047):** `fn_call_ring(p_conversation, p_users uuid[])` rings
  chat members not in the call (type `call`, link `call:<chat>`); only someone in the live
  call can. The screen before joining offers microphone, camera (with preview) and
  speaker or earpiece.

- **Guests by link (migration 0048, edge function `guest-join`):** `fn_create_guest_link(
  p_conversation, p_hours 1–72)` (group chats; owner, `chat.manage`/`meetings.manage`, the
  live call's starter or the meeting's chair — `_can_admit`) returns `{token, expires_at}`;
  the link is `<web>/guest/<token>`. `fn_revoke_guest_link(p_link)`. An outsider opens it in
  a browser (no account): `guest-join` (`verify_jwt = false`) `{token, name}` records them in
  `call_guests` as waiting (secret kept as SHA-256) and tells the link's maker;
  `{guest_id, secret}` returns `waiting | denied | ended`, or once admitted a LiveKit pass
  (identity `guest-<id>`, name `<name> (guest)`, that call only, until the link ends, two
  hours at most). People who can admit see waiting guests in the call (realtime) and call
  `fn_decide_guest(p_guest, p_admit)`. `call-admin` accepts guest identities.
- **Recording is back** (`meeting-record`, LiveKit Egress to the private `meeting-audio`
  bucket through Supabase Storage's S3 endpoint): the chair taps Record / Stop recording on
  the meeting page while it is on; Listen plays it. Needs the secrets
  `MEETING_S3_ENDPOINT`, `MEETING_S3_REGION`, `MEETING_S3_ACCESS_KEY`,
  `MEETING_S3_SECRET_KEY` (Supabase → Storage → S3 connection); until then it answers
  "Recording is not set up yet". Background blur is not available: LiveKit's Flutter SDK
  has no background-segmentation processor for Android.

## 16b+. Adding people to a call (migration 0056)

- `fn_call_invite(p_conversation, p_users uuid[])` → how many were rung: the caller must
  be in the chat's live call. Members are rung as before; anyone else the caller may
  chat with (`_user_can_chat` at the chat's site) gets a `call_invites` row for that
  call and a `call` notification. Up to 20 at a time.
- `call_invites (call_id, user_id, invited_by)`: read by the invitee and the chat's
  members. Invitees can read that call and its participants (`_invited_to_call`), not
  the chat's messages. `fn_start_call` lets an invitee join the live call only (never
  start one); its title is "Call with <caller>". Invites end with the call.

## 16c. Meetings (migration 0022)

All meetings across chats: `/meetings` (Menu → Meetings). Talking time per person is
estimated from live captions (about 2.5 words a second) and shown under Present and in
the minutes PDF.

Meetings live inside group chats. Someone with `meetings.manage` schedules one from a chat
(⋮ → Schedule a meeting); everyone in the chat is invited and joins with the chat's call.

- Table `meetings` (members of the chat read it): `code` (M-), `title`, `agenda`,
  `starts_at`, `duration_min`, `chair_id`, `status` (scheduled | cancelled),
  `recording_status` (none | recording | processing | ready | failed), `egress_id`,
  `audio_path`, `transcript`, `minutes` (`{summary, decisions[], actions[{text, owner_id,
  owner_name, due}]}`), `minutes_status` (none | draft | approved).
- `fn_create_meeting(p_client_ref, p_conversation, p_site, p_title, p_agenda, p_starts_at,
  p_duration_min)`: group chats only; posts the meeting card (system message,
  `record_link meeting:<id>`) and tells the chat. `fn_update_meeting(p_meeting, p_title,
  p_agenda, p_starts_at, p_duration_min, p_cancel)`: chair or `meetings.manage`.
- `fn_meeting_reminders()`: pg_cron every 5 minutes; one "Starting soon" notification 15
  minutes before. `fn_meeting_attendance(p_meeting)`: who joined the chat's call from 30
  minutes before until 90 minutes after the planned end.
- Chair only: `fn_save_minutes(p_meeting, p_transcript, p_minutes)` (a draft; approved minutes
  are final), `fn_approve_minutes(p_meeting)` (posts "Minutes: …" to the chat and tells each
  action owner). Links `meeting:<id>` open `/meetings/<id>`.
- **Live captions (migration 0023, instead of recordings).** While a meeting is on (15 minutes
  before until 2 hours after the planned end), each person in the chat's call sends their own
  voice in 15-second pieces to the edge function `meeting-caption` `{meeting_id, spoken_at,
  mime, audio (base64)}`. It is transcribed with Groq Whisper (free plan;
  `whisper-large-v3-turbo`, else `whisper-large-v3`) and saved with `fn_add_caption(p_meeting,
  p_spoken_at, p_body)` into `meeting_captions` (members read; realtime). No audio is kept.
  The browser listens to the microphone itself; the Android app takes the call's own
  microphone sound (flutter_webrtc audio input channel). Muted pieces are dropped; pieces
  wait and retry on poor signal; the screen stays awake during the call.
  `fn_meeting_transcript(p_meeting)` gives the whole text with times and names.
- Edge function `meeting-minutes` `{meeting_id, notes?}` drafts the minutes from the typed
  notes, else the transcript, as JSON; owners are matched to the chat's members by name.
  It uses Groq's free chat models (picks `openai/gpt-oss-120b`, else
  `llama-3.3-70b-versatile`, …; `MINUTES_MODEL` overrides), or Claude `claude-opus-5-5` when
  `ANTHROPIC_API_KEY` is set.
- Secrets: `TRANSCRIBE_API_KEY` (a Groq key; `GROQ_API_KEY` also works) for both. Optional:
  `TRANSCRIBE_URL`, `TRANSCRIBE_MODEL`, `GROQ_BASE_URL`. Without a key both answer 503
  `UNAVAILABLE` and minutes can still be written by hand. Both accept `{check: true}` to report
  whether the key works (no secret shown).
- The recording columns of 0022 (`recording_status`, `egress_id`, `audio_path`) are used
  again by `meeting-record` (see 16b). Not yet: attendees from outside the chat.

- **Minutes format (15 November 2026):** `meetings.minutes` follows the department's paper minutes. Keys: `summary` (executive summary), `decisions`, `actions` `[{text, owner_id, owner_name, due, status}]` (`owner_name` may name several people, "A / B", or a team; `status` like "Ongoing"), `meeting_type`, `venue`, `minutes_by`, `attendance` `[{name, position, organisation}]`, `updates` (site updates paragraph), `status_summary` `[{area, status}]`, `next_agenda`, `reviewed_by`, `approved_by`. Older minutes without the new keys still load. The `meeting-minutes` function drafts updates, summary, decisions, actions with status, status summary and next agenda, and keeps the details, attendance and sign-off the chair already entered. The app fills attendance from who joined the call (positions as in the chat's last minutes) and prints the PDF in the department layout (logo, attendance table, lettered sections, numbered action table with initials, sign-off).

## 17. Job Cards Version 2 (migrations 0012–0014)

The job card & maintenance management system from Tafara's PR #19 and its phase 2.
**Job cards are the app's job system.** The Jobs tab is the job cards list (`/jobs`); a
job card opens at `/jobs/<number or id>`, My jobs at `/jobs/mine`, a new job card at
`/jobs/new`; requests at `/requests` (incoming) and `/my-requests` (mine, new at
`/my-requests/new`); statistics at `/job-stats`; settings at `/admin/job-settings`; the
activity log at `/admin/audit`. Old `/v2/...` addresses redirect. Home's "Needs you" and
the four numbers come from `fn_dashboard`; the ➕ New sheet raises a job card (or a
request for people without `jc.register`). The retired jobs board's pages stay at
`/old-jobs/<id>` for old links. (Section 16 is left for chat, migration 0011.)

**0015 (job cards everywhere).** A failed checklist item raises a job card
(`checklist_answers.job_card_id`); planned maintenance (`job_recurrences`) raises preventive
job cards, registered as the person who set the plan up (if they no longer can, the site's
`jc.register` holders are told); the daily report counts job cards; chat `#` tags find job
cards (`jobcard:<id>`). The jobs board's tables keep their data; nothing new is written there.

**0016 (documents on job cards).** `job_card_documents` links SOPs and drawings to job
cards; `fn_link_job_card_document(p_job_card, p_document, p_linked)` (registrar, the team,
or `jc.assign`/`jc.assess` holders; not on closed or cancelled job cards; same site). The
job card's Files tab lists them with Attach and Detach (queued offline).

**Shared with Version 1.** Profiles, sites, areas and roles (no renames); notifications
and push (`notifications_push` sends v2 notifications too); the `activity` log (every v2
table is audited); the asset register: `assets` gains optional columns (category,
location, manufacturer, model, ratings, operational_status, criticality, department,
warranty) and `asset_no`, generated as `upper(tag)`. Assets are still added in Version 1's
register. `profiles.department_id` is new.

**Permissions** (new codes): `jc.view`, `jc.register`, `jc.assess`, `jc.assign`,
`jc.execute`, `jc.review`, `jc.cancel`, `jc.reopen`, `jc.escalate`, `jc.self_approve` (no
one by default), `req.submit`, `req.triage`, `assets.view`, `assets.manage`,
`settings.manage`, `audit.view`, `reports.view`.

| role | v2 codes |
| --- | --- |
| Technician | jc.view, jc.register, jc.execute, req.submit, req.triage, assets.view |
| Supervisor | all jc.* except self_approve, req.submit, req.triage, assets.*, reports.view |
| Admin | every code except jc.self_approve |
| Department Manager (new) | jc.view, jc.reopen, jc.escalate, req.submit, assets.view, reports.view, stats.view, audit.view |
| Requester | req.submit (beside Version 1's req.create) |
| Storekeeper | jc.view, req.submit, assets.view |

**Tables** (read-only for the app; every write goes through a function):

| area | tables |
| --- | --- |
| settings | `system_settings` (numbering `EL-JC`/`EL-SR`, time zone, response end point, at-risk %, hold alert hours, handover note rule, `safety_before_start` off | when_required | always), `priority_levels` (P1–P4 targets), `departments`, `job_categories`, `asset_categories`, `escalation_contacts`, `escalation_rules`, `safety_checklist_items`, `doc_sequences`, `job_status_transitions` |
| requests | `service_requests` (`EL-SR-YYYY-NNNN`), `request_attachments` |
| job cards | `job_cards` (`EL-JC-YYYY-NNNN`, every stage), `job_assignments`, `job_status_history`, `job_card_comments`, `job_attachments`, `job_closures` (with frozen metrics) |
| work | `job_work_sessions`, `job_waits`, `job_time_corrections`, `job_work_records`, `job_safety_records`, `job_submissions`, `job_reviews`, `job_escalations` |

`v_job_cards` (security_invoker) adds names, SLA state, effective deadline (waits excluded
from the SLA move it), elapsed/remaining/overdue minutes and who is working now.

**Functions** (parameters in the migrations; errors are `CODE: message`):
- Requests: `fn_submit_request`, `fn_triage_request`, `fn_resubmit_request`,
  `fn_withdraw_request`, `fn_add_request_attachment`, `fn_request_tracking`.
- Job cards: `fn_register_job_card`, `fn_assess_job_card`, `fn_return_for_clarification`,
  `fn_provide_clarification`, `fn_assign_job_card`, `fn_unassign_job_card`,
  `fn_accept_job_card`, `fn_start_work`, `fn_pause_work`, `fn_set_job_card_status`,
  `fn_escalate_job_card`, `fn_add_work_record`, `fn_record_safety`, `fn_submit_for_review`
  (`fn_submit_job_card`), `fn_verify_job_card` (approve, approve with a follow-up job card,
  return, ask a question; `fn_review_job_card`), `fn_answer_review`,
  `fn_correct_work_session`, `fn_add_work_session`, `fn_set_wait_sla`, `fn_cancel_job_card`,
  `fn_reopen_job_card`, `fn_comment_job_card`, `fn_add_job_attachment`.
- Reads: `fn_job_card_timeline`, `fn_job_work`, `fn_workload`, `fn_jc_site_people`,
  `fn_dashboard`, `fn_search`, `fn_audit_log`.
- Settings (`settings.manage`): `fn_save_settings`, `fn_save_priority`, `fn_save_department`,
  `fn_save_job_category`, `fn_save_asset_category`, `fn_save_escalation_contact`,
  `fn_save_escalation_rule`, `fn_save_safety_item`, `fn_save_safety_policy`.

**Other.** pg_cron `jobcards-escalations` runs `fn_run_escalations()` every 10 minutes (nine
seeded rules, each notice once per job, rule and deadline). Bucket `job-files`
(`<site_id>/jobcard/<job_id>/<file>`, `<site_id>/request/<request_id>/<file>`). Links
`jobcard:<id>` → `/v2/job-cards/<id>` and `servicerequest:<id>` → `/v2/requests/<id>`
(Version 1 keeps `request:`). Realtime on `job_cards`, `job_assignments`, `job_card_comments`,
`job_attachments`, `service_requests` and the work tables.

## 18. Projects, roster and calendar (migration 0034, issue #14)

- Table `projects`: `site_id, code (P-0001), name, description, target_date, owner_id, status (active | on_hold | done | cancelled)`; `project_members (project_id, user_id)`; `job_cards.project_id`. Read with `jc.view`.
- View `project_overview`: each project with `jobs_total` (job cards not cancelled), `jobs_done` (closed) and `member_ids`.
- `fn_save_project(p_client_ref, p_site, p_name, p_description, p_target_date, p_owner, p_status, p_members)` → project: `projects.manage`; new projects get the next P- code; `p_members` (when given) replaces the team, and new members are told (`project:<id>`).
- `fn_set_job_project(p_job_card, p_project)`: `projects.manage` or `jc.assign`; same site; null takes it off.
- Store: `stock_moves.project_id`; `fn_issue_stock` takes `p_project` (default null) to issue to a project at the item's site.
- Roster: table `roster_entries (site_id, user_id, day, shift (day | night | off | leave), standby, note)`, one per person per day; `roster_weeks (site_id, week_start (a Monday), published_at)`. Read: your own entries, or all with `jc.view`.
- `fn_set_roster(p_site, p_week_start, p_entries, p_publish)` → entries saved: `projects.manage`; `p_entries` `[{user_id, day, shift, standby, note}]`, shift null clears the day, no standby on days off or leave. `p_publish` tells everyone on that week's roster (`roster:<week start>`).
- pg_cron `standby-reminders` daily 16:00 Harare: people on standby tomorrow in a published week are reminded once.
- `fn_calendar(p_site, p_from, p_to)` → `(kind, ref_id, title, day, at, link)`, through the caller's own access (security invoker): `job` (open job cards by target completion), `meeting`, `tool_return`, `calibration`, `planned` (planned maintenance), `project` (target dates), the caller's own `shift` and `standby`, and the caller's `reminder`s.
- App: **Projects** (`/projects`: progress ring, job cards done, due date; `/projects/<id>`: team, job cards (add or take off), materials issued and its requests, the BOQ), **Calendar** (`/calendar`: month grid with a dot per kind, the chosen day's list; tap opens the record), **Roster** (`/roster?day=<date>`: my shifts on top; supervisors tap a cell to cycle day, night, off and leave, press and hold for standby, then Save or Publish). Saving projects and rosters queues offline; viewing needs a connection.

## 19. Material requests, purchases and BOQ (migration 0035, issue #13)

- Lines (on requests, purchases and BOQs) are a store item at the site (`item_id`; the unit comes from the item) or something not stocked (`description` and `unit`).
- `material_requests (site_id, code MR-, job_card_id, project_id, requested_by, needed_by, note, status pending | approved | rejected | part_issued | issued | cancelled, decided_by, decided_at, decision_note)` and `mr_lines (item_id, description, unit, qty, issued_qty)`. Read with `store.view`.
- `fn_create_mr(p_client_ref, p_site, p_job_card, p_project, p_needed_by, p_note, p_lines)`: `mr.create`; supervisors (`mr.approve`) are asked to approve (`mr:<id>`).
- `fn_decide_mr(p_mr, p_approve, p_note)`: `mr.approve`, pending only; a rejection needs a reason; the requester is told, and on approval the store (`store.issue`).
- `fn_issue_mr(p_client_ref, p_mr, p_lines [{line_id, qty}])`: `store.issue`; store items only, never more than asked for; stock goes to the request's job card and project; the request becomes `part_issued` or `issued`; the requester is told to collect it.
- `fn_cancel_mr(p_mr)`: the requester or `mr.approve`, while pending or approved.
- `suppliers (name, contact, phone, email)`, shared by all sites; `fn_save_supplier(p_client_ref, p_site, p_name, p_contact, p_phone, p_email, p_archived)`: `po.manage` at p_site; `CONFLICT` for a name already used.
- `purchase_orders (site_id, code PO-, supplier_id, po_number, status requested | ordered | delivered | cancelled, expected_date, note, ordered_at, delivered_at)`, `po_lines (item_id, description, unit, qty, unit_price, received_qty, mr_line_id)`, `po_deliveries`. Read with `po.manage`, `mr.approve` or `store.receive` (prices are not shown to technicians).
- `fn_create_po(p_client_ref, p_site, p_supplier, p_po_number, p_expected, p_note, p_lines)`: `po.manage`; a line may carry `unit_price` and `mr_line_id` (a line of an approved request at the site).
- `fn_set_po_status(p_po, p_status (ordered | cancelled), p_po_number, p_expected)`: `po.manage`.
- `fn_receive_po(p_client_ref, p_po, p_lines [{line_id, qty}], p_note)`: `store.receive`; store items go into stock (`stock_moves.po_id`); something not stocked bought for a request counts as handed over on that request; delivered when everything has come; whoever asked for the materials is told (`po:<id>`).
- `boq_lines (project_id, item_id, description, unit, qty)`. Read with `jc.view`. `fn_import_boq(p_project, p_lines, p_replace)` → lines loaded: `projects.manage`; the app reads the spreadsheet and sends the lines; a description that matches a store item at the site (name and unit) is linked to it.
- View `boq_status`: per BOQ line `issued` (to the project), `requested` (in open requests), `on_order` (purchases for the project's requests), `in_stock`, `still_needed` and `to_request` (what nobody has asked for yet).
- `fn_boq_shortfall_to_mr(p_client_ref, p_project, p_needed_by)`: everything `to_request` as one material request (`mr.create`); null when nothing is short.
- Retries with the same `p_client_ref` change nothing.
- App: **Materials** (`/materials`: Requests and, for the store and supervisors, Purchases; Open · All). `/materials/new?job=&project=` (lines from inventory or typed; ➕ New → Request materials), `/materials/<id>` (Approve or Reject with a reason, Issue from inventory, Order, Cancel), `/purchases/new?mr=<id>` (supplier, with New supplier; PO number; expected date; lines with unit prices; from a request its lines still to supply are filled in), `/purchases/<id>` (Mark ordered with the PO number, Receive delivery, Cancel). On a project, **Bill of quantities**: Import (paste three columns from Excel, description, unit and quantity, or pick a CSV file), each line's progress, and Request the shortfall. Requests queue offline; approving, issuing, ordering and receiving are online so refusals show.

## 20. Statistics, imports, backups and admin (migration 0037, issue #16)

- `fn_stock_stats(p_site, p_from, p_to)` → jsonb, read only: `store.view` at the site, or every site the caller can see with `p_site` null. `totals` (items, low, empty, receipts, issues, returns, corrections, open requests and purchases, open and overdue projects), `top_items` (what went out most), `projects` (stock issued per project, item by item, with job cards done), `jobs` (job cards with the most issues), `corrections` (adjustments and count differences with their reasons), `low`.
- `fn_import_items(p_site, p_rows)` → `{created, updated}`: `store.adjust`; rows `{name, unit, category, bin, min_level, on_hand}`, at most 2000. An item already there (name and unit) is updated, never its stock; a new one is created with an I- code and its `on_hand` received as "Opening stock". Unknown categories become `other`.
- `fn_import_tools(p_site, p_rows)` → `{created, skipped}`: `tools.issue`; rows `{name, kind, serial_no, calibration_due}` become tools with T- codes; a serial number already in the site's register is skipped.
- App: **Inventory stats** (`/inventory/stats`, the chart icon on Inventory); **Import from Excel** on Inventory and on Equipment & tools (an .xlsx or CSV file whose first row names the columns; headers are matched loosely, e.g. "Qty on hand" or "UoM"; Excel date numbers and day-first dates are read). **Roles and permissions** (`/admin/permissions`, Settings → Admin; switches write `role_permissions`, which only `admin.users` may change; the Admin role cannot lose `admin.users`). **Reports archive** (`/reports/archive`, from the daily report: every daily report, search through what people wrote, All my sites); `/reports?date=<yyyy-mm-dd>` opens a day.
- Backups: `.github/workflows/backup.yml` runs nightly at 00:20 Harare (and by hand). It dumps roles, schema, the app's data (`public`) and the auth and storage records with the Supabase CLI, restores the app's data into a throwaway database (`scripts/backup_truncate.sql`, `scripts/backup_row_counts.sql`) and fails unless every table's row count matches the live one, then encrypts the dump with gpg (AES-256, secret `BACKUP_PASSPHRASE`) and keeps it 90 days as a workflow artifact. Never stored unencrypted. Files in Supabase Storage are not included.

## 21. Offline and performance hardening, error reports (migration 0038, issue #17)

- **Indexes:** every foreign key in `public` has an index (140 added); test 0038 fails if a new foreign key comes without one.
- **Error reports:** `client_errors (user_id, fingerprint, message, stack, route, platform, app_version, count, first_seen, last_seen, is_archived)`. `fn_report_error(p_fingerprint, p_message, p_stack, p_route, p_platform, p_app_version)`: any active user; the same fingerprint from the same person adds to `count`. Read and archive ("Mark fixed") with `admin.users`. The app reports Flutter and platform errors (`ErrorReporter`: at most 20 a session, each once, with the page it was on and the build's `APP_VERSION`); Settings → Admin → **App errors** (`/admin/errors`) groups them by fingerprint.
- **Outbox rules** (`OutboxService`): no signal never uses up a try. After a failure for lack of signal, sending waits 30 s, doubling to 10 min, unless someone taps *Send now* or the app comes back to the foreground. Only a refusal from the server marks a change failed (after 5 server errors, or at once for a refusal). Changes an older version gave up for lack of signal come back on start (`reviveOfflineFailures`). Files waiting may take 300 MB. Cached lists not refreshed for 60 days are dropped at start.
- **App:** Settings → *Waiting to send* and the sync banner's *Review* open `/outbox`: files and changes waiting, with Try again and Discard for failed ones.
- **Releases** build a signed `.aab` for the Play Store next to the APK. The privacy policy is `app/web/privacy.html` (published at `/privacy.html`). Play listing and data-safety answers: `docs/play-store.md`. Offline test plan: `docs/offline-test-plan.md`.

## 22. Permission hardening (migration 0040, issue #35)

- Signed-out users (`anon`) hold no rights on any public table; signed-in users hold insert, update or delete only where a row-level policy allows that command (`areas`, `client_errors`, `device_tokens`, `notifications`, `profiles`, `role_permissions`, `roles`, `sites`, `user_roles`). **A migration that adds a table or view revokes the rest** (`revoke insert, update, delete … from authenticated; revoke all … from anon`); test 0040 fails otherwise.
- Functions the scheduler runs are not callable from the app (`fn_send_standby_reminders` was).
- The last active admin cannot lose the Admin role or be deactivated, and the Admin role keeps `admin.users` (`INVALID:` errors).

## 23. Equipment history, reserved stock, search (migrations 0041 and 0042, issues #33, #34, #36)

- `fn_equipment_history(p_site, p_days default 90)` → rows `(asset_id, site_id, tag, name, faults, faults_30, last_fault_at, down_hours, down_now)` for equipment with job cards, `assets.view`; faults are corrective, emergency and reactive job cards; `down_hours` is the time job cards with `equipment_state = 'out_of_service'` were open in the period, overlaps once. Repeat faults: 3 or more in 30 days (app constant). Shown on the asset page and in Job statistics.
- View `store_item_availability (item_id, site_id, on_hand, reserved, available)`: reserved is what approved and part-issued material requests still have to get. `boq_status.in_stock` now counts only stock not reserved for another project's or job's request.
- `fn_search_records(p_query)` also returns `doc:`, `item:`, `project:`, `mr:` and `po:` links (each by its view permission), exact code first, up to 30. The app's `/search` screen (search button on every tab) and # in chat use it.
- The outbox keeps when something last reached the server (`outbox_last_sent` in the local JSON cache); Settings → Waiting to send shows it with the age of the oldest unsent change.

## 6. Feature sections (filled in as features are built)

- 7. Jobs board — Clement, phase 1 (done, see above)
- 8. Push notifications — phase 1 (done, see above)
- 9. Daily checklists + daily report — Clement, phase 2
- 10. Group chat — Tafara, phase 2
- 11. Tools — phase 3 (done, see above)
- 12. SOPs & documents — phase 3 (done, see above)
- 13. Electrical store — Clement, phase 4
- 14. Material requests, purchases, BOQ — Tafara, phase 4
- 15. Projects, calendar, roster — Clement, phase 5
- 16. Meetings, transcription, minutes — Tafara, phase 5

## Changelog

- v0.12 — Job Cards Version 2 beside the jobs board (migrations 0012–0014).
- v0.10 — requests from other departments, priority targets.
- v0.9 — safety check before isolated work, escalation, audit log, names from email.
- v0.8 — checklists and daily report backend.
- v0.7 — SOPs and documents (documents, versions, acknowledgements, job links).
- v0.6 — tools register (tools, tool_issues, tool-files bucket, reminders).
- v0.5 — asset register, planned maintenance, isolation flag (assets, jobs.asset_id/maintenance_type/isolation_required).
- v0.4 — user management (fn_admin_users, fn_set_user_profile, fn_set_user_roles, admin-users function).
- v0.3 — push notifications (push_config, notifications_push trigger, push-send function).

- v0.2 — jobs board (jobs, photos, comments, recurrences, overdue alerts).

- v0.1 — foundation (sites, areas, profiles, roles/permissions, activity, notifications, device tokens, codes, buckets).
