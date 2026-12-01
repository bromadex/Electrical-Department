# What's new





## 1 December 2026

### Where a job comes from: fault, response, electrical works, maintenance
- The job card form starts with **Kind of job**: **Fault** (something
  broken), **Response / call-out** (called out to attend), **Electrical
  works** (installation, or change and upgrade) or **Maintenance**
  (servicing, or inspection and testing). Works and maintenance start at
  No impact and P4 and say "Requested by".
- **➕ New job** opens the form to choose; **Report a fault** goes straight
  to a fault. Registering a request asks too.
- The job card shows its kind as a coloured tag, e.g. "Electrical works ·
  Installation" or "Fault".

### A simpler job card that shows where the job is
- At the top of every job card, the steps with arrows: **Received →
  Assessed → Assigned → Accepted → Work → Review → Closed**. Done steps
  are green, the current one stands out (amber when paused), and one line
  says what happens next and who does it ("Next: Nyasha Ncube accepts the
  job.").
- The next step is a big button. Steps that move the work along (accept,
  start, pause, submit) stay as buttons; editing, escalating and
  cancelling are under **More**.
- Job card lists show a small stage bar beside the status.

### Edit job cards and assignments
- **Edit details** on a job card corrects the title, description, place,
  who asked, equipment, category, impact, priority and requested
  completion. Engineers can while it is open; whoever registered it can
  until it is assigned. A new priority moves the deadline; every change
  is kept in the Activity tab.
- **Edit assignment** (was Reassign) opens the assignment as it is: change
  who is responsible, who helps, the dates and the plan.

### Jobs and projects, both ways
- A job card's Overview shows its **project**; supervisors can **Add to
  a project**, change it or take it off.
- A project's Job cards panel has **New** (a planned job already linked
  to the project, at its site) and **Link existing**.
## 25 November 2026

### Not every job is a fault
- The **➕** sheet has **New job** beside **Report a fault**, for planned
  work: installations, changes and upgrades, inspections and testing,
  maintenance.
- The job card form asks **what kind of job** it is. Planned work asks the
  type of work, says "Requested by", and starts at No impact and P4 Low
  (change them if needed). The job card shows the type (e.g.
  Installation), and the engineer can still change it when assessing.
- Faults and planned work are told apart in the data, ready for the KPI
  report (issue #39).
## 24 November 2026

### Public holidays, holiday messages and daily duties
- **Zimbabwe's public holidays for 2027** are in (Youth Day, Easter,
  Independence, Workers' Day, Africa Day, Heroes' and Defence Forces Days,
  Unity Day, Christmas and Boxing Day; Sunday holidays on the Monday).
  **Add public holidays for a year** on Shutdowns and holidays adds any
  other year. Remove one a site works through.
- **Holiday messages**: each holiday and the Christmas shutdown has a
  greeting for the team, shown on Home on the day and the three days
  before. Supervisors can change it in the closed days form.
- **Daily duties** (Menu → Daily duties): everyday operations without job
  cards. A duty list has the team in order and the duties; each day the
  duties move one step round the team (Geri reads the meters today,
  Nyasha tomorrow), or a duty can always be one person's. Anyone off or on
  leave in the roster is left out. Tick duties done, even without signal.
  **No notifications**: your duties show on Home under Needs you.
- The KPI generator is planned for later (GitHub issue #39).

### Everyday jobs, taking turns and the Christmas shutdown
- **Planned maintenance** can now repeat **every day**, on **weekdays
  (Monday to Friday)**, weekly, monthly, every 3 months or yearly.
- **Who does it**: by hand (it waits on the board), **one person**, or
  **take turns**: tap the technicians in order and each new job goes to
  the next one. Anyone the roster has **off or on leave** that day is
  skipped.
- A planned job with a person is now **really assigned** to them (before,
  they were only told it was due).
- **Shutdowns and holidays** (the moon button on Planned maintenance):
  while work is closed no planned jobs are raised. Everyday ones are
  skipped; weekly and monthly ones wait for the day work starts again.
  Checklist alerts and the evening daily reports pause when every site is
  closed.
- The **Christmas shutdown is in: 19 December to 3 January** (last day of
  work Friday 18 December, back Monday 4 January). Home shows it from a
  month before, and the calendar marks the days.

### One team, every site
- The **site picker is gone** from the top of the app. Every list shows
  **all sites** by default: Home, job cards, equipment, tools, checklists,
  projects, calendar, inventory, materials, documents, reports and stats.
- Each page has an **"All sites ▾"** filter to show one site (Harare,
  Selous…). The choice carries to the other pages until you set it back to
  All sites.
- Home says "Job cards" for every site, not "Job cards at Harare".
- Forms that add something (equipment, a tool, a checklist, a project, a
  stock item, a planned job, a material request or purchase) have a
  **Site** field, starting at the filtered site or your home site.
- The roster and the daily report are one site's, so they keep a site
  switch of their own in the header.
- Equipment and tools for every site are kept on the phone for working
  without signal.

### Updates tell you they are out (Android)
- The app looks for a newer version when it opens, when you come back to
  it and every 6 hours. When there is one, **"Update available"** pops up
  with what's new; **Update** downloads it in the browser, then tap the
  file and Install (your sign-in and data stay). **Later** waits a day.
- **Settings → About → Check for updates** looks straight away and shows
  the version you have.
- Each release now lists what changed (the commit titles since the last
  release) and carries `latest.json`, which the app reads.
## 23 November 2026

### Invitation emails
- Someone who opens an **invitation or password-reset email** on the web
  app is asked to choose their password before going in (they used to be
  signed in with no password, so they could not sign in again later).
- The link in the email goes to the address in Supabase → Authentication →
  URL Configuration → Site URL; it must be the web app's address, not
  localhost (API.md, section 1).
- Invitation links now really sign the person in (the app ignored the
  sign-in the link carried and showed the sign-in page). A link that has
  expired or was already used says so on the sign-in page.
## 19 November 2026

### Hanging up works every time
- When either person hangs up a **one-to-one call**, the chat no longer
  shows "Call in progress · 1 in the call · Join" afterwards: the server
  now ends the call for both straight away (migration 0057), and a phone
  on a weak line keeps trying to say it hung up.
- In a **one-to-one call**, when the other person hangs up the call now
  ends on your side too (it used to stay open with only you in it).
- **Hanging up while it is still connecting** really hangs up (the
  connection used to finish and put you back in the call).
- Hanging up always closes the call, even if stopping screen sharing or a
  bad line gets in the way (after 5 seconds it gives up waiting).
- When the caller hangs up first, the other phone **stops ringing** as soon
  as its missed-call alert arrives; answering a call that already ended says
  so instead of ringing the caller back.
- A **group call or meeting** with nobody else in it (no one came, or
  everyone left) ends by itself after 5 minutes, and says why.

### Every chat message reaches your phone
- Until now a chat sent one alert and then nothing more until you opened
  it in the app, so swiping the alert away silenced that chat. Now **every
  message alerts**, replacing the chat's previous alert with the newest
  message (migration 0055).
- Chat alerts go out at **high priority**, so a sleeping phone shows them
  straight away instead of in Android's next battery window.
- **Muted chats** stay quiet (an @mention still comes through).

### Chat looks like WhatsApp for Android
- The message bar is one rounded field (😊, Message, 📎, 📷) beside a round
  green button: a microphone when empty, **send** once you type. The send
  button used to show no arrow at all.
- **@** and **#** buttons sit in the bar while you type: tap one to mention
  someone or tag a file or job card.
- **Pop-up banners**: chat messages, @mentions and urgent job cards pop up
  at the top of the screen, also while the app is open (not for the chat
  you are reading). New channels in Android settings: Messages, Urgent job
  cards, Other alerts. Meeting alerts and missed calls pop up too.
- The chat header has Android's ← arrow; a group shows its members' names
  under the title and one video icon with ▾ (voice or video); one-to-one
  chats show video and voice icons.
- **Phones register for alerts by themselves** at every start (and ask for
  notification permission once), so nobody has to find "Turn on alerts".

### Call screen like WhatsApp
- The chat wallpaper behind the call; minimise (↙↗) at the top left, the
  name with Calling…/Ringing…/the time in the middle, **add people** at
  the top right.
- A rounded panel at the bottom: **Audio** (loudspeaker), **Video**,
  **Mute**, **More**, **Share** and the red **End**. More holds chat and
  people, raise hand, reactions, captions, flip camera, grid view, video
  quality and the chair's controls.

### Add people to any call, also one-to-one
- **Add people** lists everyone you can chat with, not only the chat's
  members. Someone outside the chat is rung into **that call only**: they
  join the call but cannot read the chat (migration 0056).

## 17 November 2026 (v0.1.7)

### More files open inside the app
- **Excel** workbooks: every sheet as a tab, with column letters and row
  numbers. **CSV** files as a table.
- **Word** documents (.docx): headings, bold and italic, bullet lists,
  tables and pictures, on a white page.
- **Web pages** (.html): shown safely, with scripts and forms switched off;
  links open in the browser.
- **DXF drawings** (AutoCAD's exchange format): lines, circles, arcs, text
  and blocks in AutoCAD colours on a dark sheet; pinch to zoom.
- **DWG** stays outside the app: it is AutoCAD's closed format. Export a
  PDF or DXF from AutoCAD and upload that alongside; the DWG offers Open
  with another app (phone) or Download (computer). Old .doc/.xls files:
  save as .docx/.xlsx. PowerPoint: save as PDF.

## 17 November 2026 (also in v0.1.7)

### Tag files in chat with #
- Type **#** in a chat and the app suggests **files** from Documents
  (then job cards, equipment, tools, stock, projects and purchases). Pick
  one and it goes into your sentence as a blue tag: "Read **#LOTO
  procedure** before starting". Several per message.
- Tapping a tag opens it. A tagged file also shows a small card (PDF,
  code, version, size). Nothing is attached or copied: the tag points at
  the file in Documents, so it always opens the newest version.
- Forwarded messages keep their tags (migration 0053).

### Documents as a file manager
- **Folders inside folders**, with a path at the top (Documents ›
  Drawings › MCC-3); Back goes up a level. Folders show how many folders
  and files are inside.
- **Sort** by name, last updated, size or type; **Starred** and **Recent**
  filters. **Search** looks in the folder you are in and every folder
  under it (from the top, everywhere) by name, code or file name, and
  shows where each file is.
- **Select several** (✓ at the top, or a long press on a phone) to share
  them in a chat, star, move or archive them at once.
- Each file's ⋮ has **Star**, **Rename** and **Properties**: type, size,
  version, folder, who added it, signatures, and the chats it is tagged
  in. Folders can be renamed, **moved** and archived (their folders go
  with them; files move up a level, nothing is deleted). Migration 0054.

### Files open inside the app, and stay on the phone
- **PDFs open in the app**, page by page, with a page counter; tap a page
  to zoom (drawings too). Photos zoom; text and CSV files show as text.
- **Word, Excel, PowerPoint, DWG and web pages** are next: for now they
  say so and offer **Open with another app** (phone) or **Download**
  (computer), without downloading them first.
- **Keep on this phone** (Android): ⋮ → Keep on this phone, or ⬇ in the
  viewer. The file opens on site **without signal**, shows a green ⬇, is
  listed under **On this phone**, and updates itself when a new version
  is uploaded.
- The library itself is saved on the phone, so you can browse folders and
  find kept files with no signal.

## 17 November 2026 (v0.1.6)

### Chat fixes from phone testing
- The green chat button no longer floats over Chat itself (chats, calls,
  meetings, a conversation) or over a call; it only checked the page
  underneath.
- **Meetings** has its own **Schedule a meeting** button: pick the group,
  then the time.
- Missed calls read like WhatsApp: "Missed voice call · 02:30" (in a group,
  "Missed voice call from Nyasha Ncube"). Finished calls use a green icon.
- The Calls list no longer puts a stray letter before the date
  ("S Sun, Nov 15").
- The red counter on the green chat button now adds missed calls to the
  chats with unread messages.
- **Light is the default** for new users (and anyone who never picked one);
  dark stays one tap away on the sun button or in Settings → Appearance.
  Chat keeps following the phone's light or dark setting.
- **Last seen** works reliably: the app now records it when it opens,
  comes back and every two minutes while open, not only when it closes
  (phones often paused the app before that got through, so chats showed
  "Direct chat"). The header reads "Online" or "Last seen today 02:50";
  the words "Direct chat" are gone.
- On phones, leaving the app ends **Online** straight away (the
  connection used to linger a few minutes in the background).

## 16 November 2026 (v0.1.5)

### ➕ New: only things you start
- New in the sheet: **New project** (who manages projects), **New
  purchase** (who manages purchases), **Schedule a meeting** (pick the
  group, then the time) and **New chat or group**.
- Gone from the sheet, because they only opened a page that the side bar
  and Menu already have: Do a checklist, Requests and Send a message.
- The side bar now lights **Chat** (and any page opened on top) while
  you are on it.
- On a computer, ➕ New opens beside the side bar, level with the button,
  in three columns. Every card is in the brand colours (burgundy, rose,
  blue); Lend a tool is no longer amber.

### Side bar on every page
- On a computer or tablet (wider than 720 points) the side bar now shows on
  every page, including Chats, Checklists, Inventory and the other Menu
  pages, not only on Home, Jobs and Menu.
- **Collapse** at the bottom shrinks it to icons; **Expand** brings the
  names back. The app remembers your choice. On narrower screens it starts
  collapsed.
- The bar is the menu on wide screens: ➕ New, Home, Jobs and Chat (with
  unread count), then every page from the Menu tab in groups — **Work**,
  **Stores**, **Planning**, **Me** — and Settings at the bottom. There is
  no separate "Menu" entry, so nothing is listed twice. Notifications and
  Documents show their counts.
- It hides on sign-in, guest links and calls. Phones keep the bottom tab
  bar, where Menu still lists everything.

## 15 November 2026

### Location and polls; soft avatars everywhere
- **Location** in the ➕ grid shares where you are as a map card; tap it
  to open Maps.
- **Poll** in the ➕ grid: a question with 2–12 options, one or several
  answers; everyone in the chat votes and sees the counts and who voted,
  live (migration 0052).
- The soft avatar colours (pale circles with coloured initials) and the
  pale green group circles are now used everywhere in the app.
- Chat keeps following the phone's light or dark setting.

### Profile photos
- Everyone can set their own profile photo in Settings → your details →
  **Change photo** (or Remove). It shows in chats, group info, calls and
  Settings (migration 0050).
- In chat, people without a photo get WhatsApp's soft colours (a pale
  circle with coloured initials) instead of maroon, and groups a pale
  green circle.

### Last WhatsApp touches
- Files show as cards with **Open** and **Save as…** (phones offer the
  share sheet to keep the file anywhere).
- Bubbles have a tail only on the first message of a run.
- On computers a minimised call is a small window you can drag anywhere,
  with the video, mute, hang up and full screen.
- The system guide covers the chat button and the WhatsApp look.

### Inside chats, computers and calls like WhatsApp
- **Inside a chat:** the message bar has ➕ on the left, a rounded field
  with emoji, camera and microphone, and a green send button; ➕ opens
  WhatsApp's grid of round coloured icons. Date pills, notices as small
  cards, and one colour per person for names in groups.
- **Liquid glass:** frosted header and message bar over the wallpaper, and
  a floating frosted tab bar in chat.
- **Computers:** WhatsApp Desktop's layout: a thin icon rail on the left
  (Chats, Calls, Meetings, Starred, back to the app, Settings), the chat
  list and the open chat side by side.
- **Calls:** WhatsApp's dark call screen, green and red buttons; in a
  browser an incoming call shows as a card at the top right with Accept
  and decline.

### Chat list like WhatsApp on iPhone
- A large **Chats** title that shrinks as you scroll, with … (new chat,
  starred, archived, read all), the camera (take a photo or video, pick a
  chat, send) and a green ➕.
- Search, and filter chips: All, Unread, Favourites, Groups. Long-press a
  chat to add it to favourites (migration 0049).
- **Archived** row at the top with the count.
- Rows like WhatsApp: round photo, name, "You:" or the sender's name in
  groups, ticks on your last message, icons for photos, videos, voice
  notes and files, the time in green with a green count when unread, @ for
  mentions, pin and mute icons, "typing…" in green, thin dividers.
- Along the bottom of chat: Chats, Calls, Meetings and Starred.

### Chat colours and type like WhatsApp
- Chat follows the phone's light or dark setting, as WhatsApp does: white
  or true-black lists and bars, WhatsApp's greens for buttons, chips and
  badges, iOS blue links, grey secondary text, and WhatsApp's text sizes.
  Chats, calls, group info and starred messages use it; the rest of the
  app keeps its own setting and the burgundy glass.

### Chat behind a floating button
- Chat is no longer a tab. A green chat button sits bottom right on every
  screen, with a red badge counting chats with unread messages; tap it for
  your chats, and back returns to where you were. Long-press it (or hover
  with a mouse) for your last three chats.
- The bottom bar and side menu now hold Home, Jobs and Menu.

### Chat looks like WhatsApp on iPhone
- The Chat tab and chats are WhatsApp for iPhone green: flat bubbles (yours
  light green, or dark green in the dark theme; others white or dark grey)
  on the beige or night wallpaper with faint electrical doodles, green
  buttons and blue links. The rest of the app keeps the burgundy liquid
  glass.

### More for calls and chat
- **Guests by link:** whoever runs a group call can share a link (2 hours
  to 3 days) with contractors or clients. They join in a browser without
  an account, wait, and someone in the call lets them in or turns them
  away (migration 0048).
- **Recording is back:** the chair can record a meeting's sound and play it
  later (needs the storage keys set in Supabase).
- **Microphone level** shows before you join a call.
- **Recent photos** in a strip in the chat camera.
- **Search in a chat** now marks the words in the messages.

### Calls (Phase 2, second half)
- **Grid view** (everyone in tiles, swipe for more) and your own picture
  can be dragged to any corner. The **⋯** button in a call holds the view,
  video quality and the chair's controls.
- **Chair controls:** the meeting chair (or whoever started a group call)
  can mute one person or everyone, lower hands, remove someone, or end the
  call for everyone. Muted people are told and can unmute themselves.
- **Saving data:** video quality Auto, Low or Audio only; poor signal
  offers audio only; a signal icon shows on people with poor signal.
- **Picture-in-picture** on Android when you leave the app during a call.

### Chat extras (Phase 3)
- **Video messages** up to 2 minutes (made smaller on phones), with a
  full-screen player.
- **Our own camera:** tap for a photo, hold for a video, flash, flip,
  gallery.
- **Downloads:** files show a progress ring with cancel and open from the
  phone afterwards without downloading again.
- **Group info:** picture, name, description, members (add and remove),
  shared media, files and links, starred messages, mute, archive, leave.
- **Mute** a chat for 8 hours, a week or always; **archive** chats until a
  new message comes; **last seen** for people who are offline.
- **Search in a chat** with up and down, **star** messages (per chat and
  across chats), **edit** your messages for 15 minutes (shows "edited")
  (migration 0046).

### Meetings (Phase 4)
- **Before joining:** camera preview, join muted or with the camera off,
  loudspeaker or earpiece.
- **Add people** to a running call: rings others in the chat (migration
  0047).
- **Meetings list** (Menu → Meetings): upcoming and past meetings from all
  chats with chair and minutes status; open or join.
- **Talking time** per person, from live captions, under Present and in
  the minutes PDF.

### Calls (Phase 2, first half)
- **Back no longer hangs up.** Back or ⌄ minimises the call; a green
  **Tap to return to call** bar with the time, mute and hang up stays at the
  top of every screen. Only the red button ends the call.
- **Share your screen from an Android phone** in any call or meeting
  (Android asks for permission; a notification shows while sharing, with a
  "You are sharing your screen · Stop" bar). Viewers can pinch to zoom and
  drag around a shared screen.
- **Raise hand ✋** in calls and meetings; hands show on people's pictures
  and at the top in the order they went up.
- **Calls list:** the phone button in Chat lists incoming, outgoing and
  missed calls with time and length; tap to call back. A red badge counts
  missed calls (migration 0045).

### Chat works like WhatsApp (Phase 1)
- **Ticks** on your messages: a clock while waiting for signal, one tick
  sent, two grey ticks when it is on everyone's phone, two blue ticks when
  everyone has read it. **Info** (long press your message) shows who has it
  and who read it, with times (migration 0044).
- **Voice notes:** hold the mic to record, slide left to cancel, slide up to
  lock and record hands free with pause; a tap also records hands free.
  Playback at 1×, 1.5× or 2× and tap or drag the waveform to skip.
- **Photos:** pick several at once, add a caption to each, remove any before
  sending. Photos are made smaller to save data unless **HD** is on. Tap a
  photo to open it full screen: zoom, swipe through the chat's photos,
  share or save, forward, or go to the message.
- **Forward** messages to one or more chats (marked "Forwarded"), **delete
  for me** (others still see them), and **select** several messages to copy,
  forward or delete at once. "Unsend" is now "Delete for everyone".
- **Moving around:** a button to jump to the newest message with a count of
  new ones, the date shown while you scroll, tapping a reply jumps to the
  original, and a chat opens at the first unread message.
- A full emoji keyboard with search and recent emojis.

### Temporary passwords
- A password an admin sets (new account or reset) is temporary: at first
  sign-in the person must choose their own (8+ characters, letters and a
  number) before using the app.

### Calls show Calling, then Ringing (as on WhatsApp)
- A direct call shows **Calling…** until the other phone actually rings,
  then **Ringing…**; the timer starts only when they answer.
- The other phone reports that it is ringing as soon as the incoming call
  shows, even when the app is closed (migration 0043, now the `push-received` function).

### Minutes in the department's format
- Meeting minutes now follow the department's paper minutes: meeting type,
  venue, chairperson and minute-taker; an attendance table with positions;
  site updates; an executive summary; the numbered action table with who is
  responsible (as initials) and the due date or status; a project status
  table; the next meeting's proposed agenda; and prepared, reviewed and
  approved by.
- The AI draft fills the updates, actions with status, status table and next
  agenda; attendance comes from who joined the call, with positions kept
  from the chat's last minutes. **Preview PDF** shows the result before
  approving.
- Database backups now run nightly (passphrase set); captions and AI minutes
  are on with a free Groq key.

## 14 November 2026

### Safer permissions (issue #35)
- A permission audit found one hole: anyone signed in could trigger the
  standby reminders early. Closed. Nobody signed out can touch any table,
  and nothing can be written directly that should go through the app's
  checks; a test keeps it so.
- The last admin can no longer be removed or deactivated, and the Admin role
  always keeps user management, so nobody can lock the department out.

### Equipment history (issue #33)
- Each piece of equipment shows its faults in 30 and 90 days, how long it
  was out of service, and a **Repeat faults** sign at 3 or more in 30 days.
- Job statistics has a **Repeat faults and downtime** panel.

### Reserved stock (issue #34)
- Stock on approved material requests not yet issued counts as reserved;
  an item shows how much is reserved and how much is free. A project's BOQ
  counts only stock not reserved for someone else.

### Search and sync (issue #36)
- A **search** button on every tab finds job cards, equipment, tools,
  documents, inventory, projects, material requests and purchases by code or
  name.
- **Waiting to send** shows when something last reached the server and how
  long the oldest unsent change has waited.

### Backups (issue #31)
- The nightly restore test now compares a checksum of every table's values,
  not just row counts.
- Uploaded files can be copied, encrypted, every night to Google Drive or
  other free storage once set up (docs/backup-files.md).

## 8 November 2026, night

### Stock take
- **Past counts** (Inventory → clock icon, `/inventory/counts`): every count
  with who, when, how many items and which were corrected, from what to what.
- A count in progress is kept on the phone: leaving the screen (a call,
  another app) no longer loses it. **Start again** clears it.
- A count typed without signal and sent later no longer wipes out stock
  issued or received in between: each line is corrected as of when it was
  counted (migration 0039).

### Nothing is lost by accident (issues #28, #29)
- **Signing out** with changes not yet sent no longer deletes them: the app
  says how many, and offers to wait, see them, or sign out and delete them.
- A change whose photo or file the server refused waits (with the reason in
  **Waiting to send**) instead of being saved pointing at a missing file.
  Trying the file again sends both; discarding the file discards the change.

### Documents
- Drag a document that is not in a folder onto a folder to move it there
  (with the mouse on a computer, long-press on a phone), with Undo.

### Releases (issue #30) and README (issue #32)
- A release without the signing key now stops instead of producing an APK
  signed with the debug key. The README describes the system as it is now.

## 8 November 2026, evening

### Work done without signal is never lost (issue #17)
- Before, a phone without signal for about two and a half minutes gave up
  on changes waiting to send. Now no signal never counts as a failure: the
  app waits a little longer each time and sends as soon as it can. Changes
  an older version gave up on come back by themselves.
- **Settings → Waiting to send** shows everything not yet on the server,
  with **Try again** and **Discard** for anything the server refused, and
  **Send now**.
- **App errors** (Settings → Admin): errors on people's phones are reported
  and grouped, so they can be fixed.
- Faster lookups: every link between tables now has an index.
- Releases now also build the bundle the Play Store needs; the privacy
  policy is published with the web app.

## 8 November 2026, afternoon

### Smaller things
- **All my sites** now also works on Inventory, Projects and Documents:
  everything from every site, each tagged with its site.
- **Excel files**: the BOQ import takes .xlsx files as well as CSV.
- **Drag and drop**: on a PC, drop files onto Documents to upload them.

### Statistics, imports, backups and admin (issue #16)
- **Inventory stats** (chart icon on Inventory): what was used most, stock
  per project, the job cards using the most, corrections and what is low.
- **Import from Excel** on Inventory (items with their opening stock) and
  on Equipment & tools (tools with serial numbers and calibration dates).
  The first row names the columns; the app works out which is which.
- **Roles and permissions** (Settings → Admin): switch what each role may
  do.
- **Reports archive** (archive icon on the daily report): every daily
  report, with search through what people wrote.
- **Nightly backups**: the database is copied every night, test-restored to
  prove it works, encrypted and kept for 90 days.

## 8 November 2026

### The store is now called Inventory
- Menu → **Inventory** (was Store). Old links still open.

### Projects, calendar and roster (issue #14)
- **Projects** (Menu): each with a progress ring from its job cards, a
  team, the materials issued to it and its bill of quantities. Add or take
  off job cards from the project page.
- **Calendar**: a month view with a coloured dot for everything due (job
  cards, meetings, tools coming back, calibration, planned maintenance,
  project deadlines, your shifts and reminders); tap a day for its list.
- **Roster**: your shifts for the week at the top. Supervisors tap a day to
  set day, night, off or leave, press and hold for standby, then publish;
  everyone on it is told, and standby people are reminded the day before.

### Materials and purchases (issue #13)
- **Request materials** from ➕ New, a project or Menu → Materials: pick
  from inventory or type what is not stocked. A supervisor approves or
  rejects with a reason.
- The store **issues** from inventory, or **orders** what is missing: a
  purchase with supplier, PO number, expected date and prices, filled in
  from the request. **Receive delivery** puts it into inventory and tells
  whoever asked.
- On a project, **import the BOQ** by pasting three columns from Excel (or
  a CSV file) and see each line issued, requested, on order and in
  inventory. **Request the shortfall** turns what is missing into one
  request.

### Tool stats (issue #27)
- Equipment & tools → the chart icon (or Menu → Tool stats): losses, late
  returns, damage with its repair job card, calibration due or expired, and
  who had what, for 7 days to a year, one site or all.

## 7 November 2026, evening: database for three more features

No screens yet; these are the server side, tested and live.

- **Projects, roster and calendar (issue #14):** projects with P- codes,
  a team and progress from their job cards; store stock can be issued to a
  project. A weekly roster with day, night, off and leave shifts and
  standby; publishing it tells everyone on it, and standby people get a
  reminder the afternoon before. One calendar of job cards due, meetings,
  tool returns, calibration, planned maintenance, project dates, your own
  shifts and your reminders.
- **Material requests, purchases and BOQ (issue #13):** ask for materials
  (MR-) for a job card or project; a supervisor approves; the store issues
  from stock or buys it. Purchases (PO-) with supplier, prices and expected
  date, received into the store; whoever asked is told when it arrives.
  A project's bill of quantities compared with what was issued, requested,
  on order and in stock; the shortfall becomes a request in one go.
- **Tool statistics (issue #27):** losses, late returns, damage with its
  repair job cards, calibration due or expired, and who had what, for one
  site or all of them.

## 7 November 2026

### Electrical store, second half (issue #12)
- **Take back**: unused stock coming back from a job card or a person.
- **Adjust**: add or take off stock with a reason (damaged, found,
  written off); it shows in the item's history.
- **Count stock** (the # icon on Store): items sorted by bin; type what is
  on the shelf and see the difference as you go. Saving corrects only the
  items that differ and keeps the whole count on record.
- **Without signal** the store shows the stock as last loaded on the phone,
  with when that was. Moves and counts are kept and sent when back online.
- The store and supervisors are alerted about low stock whatever caused it:
  an issue, an adjustment or a count.

## 5 November 2026

### Electrical store (first half of issue #12)
- **Menu → Store**: every store item at the site with its I- code, bin and
  stock on hand. Search by name, code or bin; filter by low stock or by
  type (cable, breakers, lugs, glands, lamps, fittings, consumables).
  Stock shows red when empty and amber when below its minimum.
- The storekeeper adds items (unit, category, bin, "alert below" level),
  **receives** deliveries and **issues** stock to a job card or a person.
  Every movement is kept with who, when and the balance after.
- Stock can never go below zero, and the store and supervisors are
  alerted when an item falls under its minimum.
- Next: returns, adjustments, stock counts and issuing to projects.

## 29 October 2026

### One team: everyone works at every site
- Everyone's roles now apply at **all sites**: a Harare technician can
  comment on and work Kamativi job cards, do its checklists, add to its
  daily report and sign its SOPs, as people at Kamativi do.
- Alerts follow: supervisors hear about critical and overdue job cards at
  every site, and everyone is in every site's group chat.
- Admin → Users still lets you limit a role to one site if needed.

### Everyone can see every site
- The site picker now lists all four sites (Harare, Kamativi, Manhizi,
  Selous) for everyone. Sites where you have no role are marked
  **view only**: you see their job cards, tools, store, documents, reports
  and statistics.
- Work stays at your own sites: commenting on or working a job card,
  adding to the daily report, doing checklists and signing SOPs need a
  role at that site. Alerts still come only from your own sites.

### Documents, now a proper file library
- **Folders** per site (supervisors make, rename and archive them). Each
  shows how many files it holds, their size and how many still need
  signing. Move a document with ⋮ → Move to folder; archiving a folder
  moves its documents out and deletes nothing.
- **File-type badges**: PDF red, Word blue, Excel green, PowerPoint amber,
  drawings coral, photos pink.
- **Grid or list**, remembered on each phone or PC. On a wide screen the
  list has columns: updated, added by, size and signatures.
- **Filters**: All, To sign, Recent (30 days), Added by me, and the type
  (SOP, Drawing, Manual, Form, Other).
- **Upload several files at once**: each becomes its own document named
  after the file. Choose the folder, type and signing once; every file
  shows waiting, uploading or done.
- **Quick actions** on each document (⋮): open, download, share in a chat,
  copy a 7-day link for a contractor without the app, move, edit or upload
  a new version, archive.
- Supervisors see how many people signed each SOP's current version.

## 28 October 2026

- **Personal reminders** (issue #7): "Remind me" on a job card or a tool
  (alarm icon), ➕ New → Reminder, or Menu → Reminders. Pick in 1 hour,
  3 hours, today 14:00, tomorrow 08:00, Monday 08:00 or any time; it comes
  as a notification that opens the job card or tool. Works offline.
- **Share from Documents in chat** (issue #23): + → From Documents sends a
  message that opens the SOP or drawing.
- **Repairs close the loop**: when a tool's repair job card is closed, the
  tool is back to Good (in service) and the store is told.
- The unused `meeting-record` function is removed from Supabase on the next
  deploy.
- Issues #4, #5, #6, #8, #9 and #20 closed (done); PR #19 closed (replaced
  by job cards).

## 27 October 2026, evening

### Dark liquid glass is the new look (issue #26)
- The app now opens in a **dark liquid-glass** theme in the Bravura
  colours: a deep burgundy backdrop with soft burgundy and rose glows and
  two slowly drifting blurred blobs (still when the phone asks for less
  motion).
- Four levels of glass, each more solid: panels, tiles, controls, then
  sheets, dialogs and menus (a dark burgundy tint). Panels have a lit top
  edge and a soft shadow; the top bar fades and blurs what scrolls under it.
- The open tab glows; text is near-white with two softer levels; inputs
  are dark wells; focus rings show for keyboards.
- Light is still there: **Settings → Appearance → Light** (or the sun icon
  in the top bar).
- Tool icons now use the Bravura colours only; status colours keep their
  meaning (green in store, amber due, red late).
- Fixed: the Jobs tab showed a big empty gap above My jobs / All job cards.

## 27 October 2026, afternoon

### Tool issue forms, and tools on job cards
- **Tool issue form** (Equipment & tools → Forms → New form): the paper form
  in the app. Issue several tools at once to one person, also someone from
  another company who does not use the app (name, trade, company), with the
  project team lead, the place and the expected return date. Each tool has a
  quantity and its condition going out. The store, the person receiving and
  the team lead sign on the screen. Tools not in the register yet are added
  on the spot with "New tool".
- **Take back** part or all of a form, with each tool's condition and a note
  when it is not good; supervisors hear about damaged or lost tools. The form
  shows Out, "N still out" or Returned.
- **PDF** of the form, laid out like the company's paper form, with the
  signatures, to share or print.
- **Who has it**: tools out on a form show the person's name and company on
  the register and the tool's page, with a link to the form.
- **Tools on job cards**: a job card's Assignment tab lists the tools the job
  needs, who has each one, and issues the ones in store on a form for that
  job. Each tool's page has a **Jobs** tab: the job cards it was used on.
- **Calibration**: a tool whose calibration has expired can no longer be lent
  or issued. Upload the **calibration certificate** (PDF or photo) on the
  tool's Details tab with the date it is valid until; that becomes the
  tool's calibration due date.
- **Repairs**: a tool that comes back Damaged or Needs repair gets a
  **repair job card** straight away, so it queues with the rest of the work
  and shows on the tool's Jobs tab.
- **First official form recorded**: Tinashe Mademe's Tool Issue Form of 27
  October (Manhattan, 15 tools) is in the app at Harare as TI-0001, with its
  15 tools added to the Harare register (migration 0027; the signatures are
  on the paper form).
- **Who has what** (people icon on the tools side): everyone holding tools
  right now, also outside contractors with their company, with overdue
  tools first. What to check before someone goes on leave or leaves.

## 27 October 2026 (on `main`)

### Calls on Android phones
- **Ringing calls.** A direct call rings the other phone with a full-screen
  incoming call and ringtone (Answer / Decline), even when the app is closed
  or the phone is locked. It stops after 45 seconds and becomes a missed
  call. The server sends call pushes to Android as high-priority data
  messages (`push-send`, type `call`, migration 0025).
- **Calls keep going when minimised.** While in a call the phone shows a
  "Call in progress" notification (tap to return, or hang up from it), so
  the microphone and sound keep working with the app in the background.
- **Speaker button** in the call to switch between earpiece and loudspeaker
  (video calls start on the loudspeaker).
- Samsung phones: if calls do not ring with the app closed, set the app's
  battery use to **Unrestricted** (Settings → Apps → Bravura Electrical →
  Battery).

## 26 October 2026 (on `main`)

### New layout and names
The app was rearranged so people find things quickly. Tabs are now
**Home · Jobs · ➕ · Chat · Menu** (phones); the desktop side menu has the same
tabs, a **New** button and direct links to Job cards, Checklists, Daily report,
Equipment, Tools and Documents.

| Was | Now | Address |
|---|---|---|
| Today | Home | `/home` |
| Board | Jobs | `/jobs` |
| More | Menu | `/menu` |
| Store tab | removed (tools are under Tools) | `/tools` |
| Assets | Equipment | `/assets` |
| Recurring jobs | Planned maintenance | `/jobs/recurring` |
| Requests | Work requests | `/requests` |
| Priority targets | Response times | `/admin/targets` |
| Audit log | Activity log | `/admin/activity` |

The old addresses (`/today`, `/board`, `/more`, `/store`) redirect, so old links
still work.

- **➕ New** (middle of the phone bar, top of the desktop menu): one sheet to
  report a fault, add to today's report, do a checklist, lend a tool, send a
  message, add a document or open work requests. It only shows what the
  person's role allows. `lib/widgets/create_sheet.dart`
- **Home** is a to-do list (my jobs, checklists due, documents to sign, tools to
  return; for supervisors urgent jobs with nobody and requests to decide), four
  site numbers that open the matching jobs, and shortcuts on phones.
  `lib/screens/home_screen.dart`
- **Jobs** has one filter row (All active, Mine, Needs someone, Urgent, Overdue,
  Waiting, Done) and groups active jobs as Needs someone / In hand / Waiting.
  `JobFilter` in `lib/jobs/job_rules.dart` changed to these values;
  `openJobs(context, ref, filter)` opens the tab on a filter.
  `lib/screens/jobs_screen.dart` replaces `board_screen.dart`.
- **Menu** is a tile grid (`lib/ui/tiles.dart`: `TileGrid`, `ShortcutTile`).
- Every pushed screen has `AppBackButton` (`lib/widgets/app_back_button.dart`):
  it goes back, or to Home when opened from a link or a notification.
- Job history speaks plainly ("changed the equipment and the lock-out rule") and
  hides the system's own reminder stamps.

### Job Cards Version 2 in the layout
- Reached from the **Job cards** tile on Menu and Home and the desktop menu
  link (people with `jc.view` or `req.submit`).
- Its back link reads **Back to main app** and goes to `/home`.
- The acceptance test uses `/jobs`, `/menu` and `/home`.
- It uses the main app's liquid-glass look: the mesh wallpaper, a floating glass
  menu beside a glass window (floating tab bar on phones), glass panels and KPI
  cards, and the same burgundy, dark rose and blue.

### Also landed today
- **Group chat** (`0011_chat.sql`, `lib/chat/`): department and site groups,
  direct chats, photos, replies, reactions, `#` tags for jobs, equipment and
  tools, "make a job from this message", one push per chat until it is opened.
  Chat pushes use notification type `chat` and are left out of the
  notifications list.
- **Daily report** screen with photos, approval, PDF and week/month totals
  (`lib/reports/`).
- `ReportUpdateForm` and `RequestForm` are public so the ➕ sheet can open them.
