# The Fajr Movement: Development Plan

## Decisions so far

| Topic | Decision |
|---|---|
| Platforms | Android and iOS together, from one Flutter codebase |
| Wake-up call | Full-screen alarm ring (Android alarm system; iOS AlarmKit on iOS 26+, time-sensitive notification below that) |
| Fajr time | GPS or typed city; calculation method chosen by country; ± minutes adjustment |
| Attendance | Tapping **Join** (opens the Zoom/Meet link) marks the member present |
| Missed wake-up | Class call still rings |
| Meeting time | One meeting for everyone at **6:00 AM IST**, shown in each member's local time. For Gulf members it falls before Fajr (e.g. 03:30 in Riyadh), so the meeting reminder and the wake-up call are scheduled **independently** and either may ring first. |
| Organisation | One community with groups inside; each group has its own class time and link |
| Backend | Firebase: phone OTP login, Firestore, Cloud Functions, Cloud Messaging, Hosting |
| Admin | Web dashboard for full admin, plus a basic admin view in the app |
| Members | Adults only (18+) |
| Login | **Sign in with Google** (Android) and **Sign in with Apple** (iPhone). Both are free. The WhatsApp number is collected at registration but not verified. |
| Joining | Anyone can register. **With a valid referral code** (typed, or from a shared link) the member is **approved automatically** and joins the referrer's group. **Without one**, they are **pending** until an admin approves them and assigns a group. |
| Referrals | Each member gets a unique code (e.g. `AHMAD-7K2`, not the phone number) and a share link. The referrer and the full upward chain are stored at signup. |
| Admin levels | Roles go by the **signed-in email**. **Super admin** (everything, including marks and roles) and **admin** (own group: community, approvals, class). The initial super admin email is set once in private config. Only a super admin can promote or demote, and the last super admin can't be removed. |
| Store accounts | Personal developer accounts |
| Languages | English and Tamil |
| Builder | Claude writes the code; the owner tests on real phones and handles the accounts |
| App name | **fajarMov** (launcher and store name). See [SPEC.md](SPEC.md). |
| Versions and updates | Every CI build gets a new version `MAJOR.MINOR.BUILD`. While testing, the Android app checks GitHub Releases on open and installs updates itself. Later, Google Play and the App Store handle updates. See [SPEC.md](SPEC.md). |

## Setup facts (2026-12-02)

| Item | Answer | Effect |
|---|---|---|
| Mac | None | iOS builds go through **Codemagic** (cloud Mac), once an Apple Developer account exists |
| Test phones | Android only | Android is built and tested first. The Flutter code stays cross-platform, but iOS testing and release wait for an Apple Developer account and at least one iPhone tester. |
| Meeting days | Every day | `activeDays` = all 7 days |
| Firebase | Free **Spark** plan, project under the owner's Google account | No card needed. Server logic is designed for Spark (see below). |
| Store accounts | Not now | Not needed until Phase 6. Create the Google Play account about **4 weeks before launch** because of the 14-day closed test. |
| First group | `TAMILNADU_MALE` | More groups can be added later from the admin dashboard |
| Test phone | Motorola (close to standard Android) | Fewest battery-saver problems. Other brands are tested in the Phase 6 closed test. |

## Phase 0 status (2026-12-02)

- [x] Flutter app `app/` (fajarMov, `com.fajarmov.app`, version 0.1), brand screen with installed version
- [x] Release keystore created outside the repo (`fajarMov-secrets/`). **Owner to back it up twice.**
- [x] Signing secrets stored in GitHub Actions secrets
- [x] CI: analyze → test → signed APK `0.1.<build>` + `latest.json` → GitHub Release (main = latest, `phase-*` = pre-release). First build **0.1.1** passed; release certificate verified in the APK.
- [x] Firebase project **`fajarmov-7f51d`** (Spark, free) under the owner's Google account. Analytics and Gemini off.
  - Android app registered: `com.fajarmov.app`, app ID `1:670128663023:android:938497e2b65b5a23b7ee1a`
  - SHA-1 and SHA-256 of the release key added (needed for Google sign-in)
- [ ] Owner installs 0.1.x on the Motorola and confirms the version shows
- [ ] Merge to `main` → first full release, and a second build with a higher version
- Deferred to Phase 1: `google-services.json` (after enabling Google sign-in), Firestore setup

## Running on the free Spark plan

Cloud Functions need the paid Blaze plan, so the first release works without them:

| Needs a server? | Spark-plan approach |
|---|---|
| Roles (admin, super admin) | `roles/{email}` documents, read by **Firestore security rules** with `get()`. Only a super admin can write them. The initial super admin is created once with a local setup script using a service account kept off GitHub. |
| Referral check + auto-approve | Rules check that the referral code exists in `referralCodes/{code}` and is active. If it does, the member may set `status: active` with the referrer's `groupId`. Otherwise only `pending` is allowed. |
| Trusted join time | Rules require `joinedAt == request.time` (server time), so the phone clock can't fake it. |
| Absent after the join window | No record needed: no join inside the window means **absent** when reports are calculated. |
| Marks, %, grade | Calculated in the app and admin dashboard from records and `config/rules` (the same code everywhere). |
| Push notifications for schedule changes | Not needed: the app reads the group schedule on open and re-schedules alarms locally. |
| App Check | Added later, with the Play Store release. |

Moving to Blaze later (if member numbers grow) only moves this logic into Cloud Functions. The data model stays the same.

## Open decisions

| Decision | Options | Decide by |
|---|---|---|
| GitHub repo visibility | Keep **public** (test APKs downloadable by anyone) or make **private** and host the APK and `latest.json` on Firebase Hosting/Storage | **Before Phase 0 CI setup** (before the first release build) |

## Tech stack

- **App:** Flutter (Dart), with native parts for the alarm (Kotlin on Android, Swift on iOS).
- **Prayer times:** the `adhan_dart` library.
- **Backend:** Firebase Auth (phone OTP), Firestore, Cloud Functions (TypeScript), Firebase Cloud Messaging.
- **Admin dashboard:** Flutter web, hosted on Firebase Hosting, sharing data models with the app.
- **Code and builds:** GitHub, with GitHub Actions for Android builds and Codemagic (or a Mac) for iOS builds.

## Data model (Firestore)

```
users/{uid}            name, email, authProvider (google|apple), whatsapp {countryCode, number}, language,
                       role (member|groupAdmin|superAdmin — mirrors the custom claim), status (pending|active|blocked),
                       approvedBy, approvedAt, groupId,
                       referralCode (unique), referredBy (uid|null), referralChain [uid of referrer, their referrer, …],
                       referralCount,
                       city, country, lat/lng (city level), tz, wakeOffsetMin, snoozeMin, maxSnooze, fajrAdjustMin,
                       meetingReminder {on, beforeMin}, onboardingComplete, createdAt, updatedAt
groups/{groupId}       name, teacherUid, classTitle, classMode (afterFajr|fixed), classAfterMin,
                       classFixedTime + classTimeZone (default 06:00 Asia/Kolkata), joinWindowMin, meetingLink, activeDays
records/{uid_date}     uid, groupId, date, fajrTime, wake (ontime|snoozed|missed), snoozes, wakeAt (server time),
                       cls (present|absent), joinedAt (server time), marks
config/rules           wakeOnTime, wakeSnoozed, wakeMissed, present, absent, gradeA, gradeB, gradeC
```

referralCodes/{code}   uid  (reserves each code so two members can't share one)

Times that count toward marks use **server timestamps**, so changing the phone clock can't change them.

## How members and admins are validated

1. **Login:** Google or Apple sign-in through Firebase Auth. The same account always maps to the same `uid`, so a new phone or reinstall brings the profile back.
2. **Status:** a Cloud Function decides it at registration.
   - **Valid referral code** → `active`, placed in the referrer's group.
   - **No code** → `pending`. Alarms work, but they're left out of community reports until an admin sets them to `active` and assigns a group.
   - Admins can also set `blocked`.
3. **Roles by email:** stored as **Firebase custom claims** and mirrored in `users/{uid}.role`.
   - **Initial super admin:** a one-time setup function reads the super admin email from private config (a Firebase environment secret, **never committed to the public repo**). When that email signs in, it receives the `superAdmin` claim.
   - **Changes:** only a super admin can promote a member to `admin` or `superAdmin`, or demote one, from the Roles screen. That calls a Cloud Function, which checks the caller's claim. The last super admin can't be demoted.
   - **Admin:** an admin manages only their own group (community, approvals, class). A super admin also manages marking rules and roles.
   - The app and the web dashboard show admin screens only when the claim allows it.
4. **Firestore security rules** (enforced on the server):
   - A member reads and edits only their own profile, and can't change `role`, `status`, `groupId`, `referredBy` or `referralChain`.
   - Attendance and marks are written only by Cloud Functions (Join → present with server time; window closed → absent; nightly marks).
   - A group admin reads only members and records in their own groups. A super admin reads everything.
5. **App Check** (Play Integrity / App Attest) blocks modified apps and scripts from using the database.

## Referral flow

1. Every member gets a unique code at registration, e.g. `AHMAD-7K2` (name plus 3 random characters, checked against `referralCodes`). Phone numbers are not used because shared links would expose them.
2. **Share app** opens the phone's share sheet with `https://<domain>/r/AHMAD-7K2`. The page is hosted on Firebase Hosting, since Firebase Dynamic Links shut down in 2025.
3. The link page:
   - On Android, opens Google Play with the code. The **Play Install Referrer API** passes it to the app, which prefills it.
   - On iPhone, copies the code and opens the App Store. Registration offers to paste it.
4. Registration has an optional **Referral code** field. A Cloud Function checks it, saves `referredBy` and `referralChain`, and increases the referrer's `referralCount`.
5. Reports:
   - **Member:** "Referred by", and the people they referred.
   - **Admin:** each member's chain, a referral tree, the top referrers, all filtered by date range.

---

## Phases

### Phase 0: Setup (week 1)
- Google Play Console personal account ($25 one-time). New personal accounts must run a **closed test with 12+ testers for 14 days** before production.
- Apple Developer account ($99/year).
- Firebase project on the Blaze plan. Cloud Functions require it; phone OTP SMS is billed past the free quota.
- iOS build route: a Mac, or Codemagic cloud builds.
- Test phones: at least one Xiaomi/Oppo/Vivo, one Samsung, and one iPhone on iOS 26+ (plus one older iPhone if possible).
- App name, package ID (e.g. `org.fajrmovement.app`), and a URL for the privacy policy.

- Release keystore created and backed up; GitHub Actions secrets set.
- CI pipeline: every build → version `MAJOR.MINOR.BUILD`, signed APK and `latest.json` in a GitHub Release; iOS build to TestFlight.

**Done when:** accounts exist, the Firebase project exists, the empty fajarMov app runs on both phones, and two CI builds produce two increasing versions.

### Phase 1: Foundation (weeks 2–3)
- Flutter project, navy and gold theme, logo, English and Tamil text files.
- Google / Apple sign-in, custom-claim roles, pending → active status, Firestore security rules, App Check.
- Referral code generation, the optional referral field at registration (prefilled from Play Install Referrer or paste), the Share app button, and the `/r/<code>` link page.
- **Registration, page by page (1/6 → 6/6).** It shows only the steps, with no Today, Report or Settings tabs and no Member/Admin switch:
  1. Language and name
  2. Primary WhatsApp number (country code and number) and an optional referral code
  3. Location (GPS or typed city)
  4. Fajr wake-up call and snooze
  5. Meeting reminder on/off (meeting default 6:00 AM IST, shown in local time) and "ring me before"
  6. Summary of today's times and profile, with Edit on each row, then **Save and start**
- **Profile saved in Firebase:** Save and start writes `users/{uid}` to Firestore. On every launch after login, the app reads the profile: if `onboardingComplete` is true it skips registration and goes to Today. App updates, reinstalls and new phones keep the data. Firestore offline cache lets the app open without internet, and Settings edits update the same document.
- Fajr calculation with `adhan_dart`, method by country, ± minutes adjustment, daylight saving and time zone changes.
- Today screen showing Fajr, wake-up and class times.

- In-app updater (Android `github` flavor): check on open, optional or required update, download, SHA-256 check, install, re-schedule alarms. Settings → About shows the version and a Check for updates button.

**Done when:** a member signs up in Tamil or English and sees correct Fajr times for Riyadh and Chennai. Installing an older build and opening it offers the newer GitHub version, and updating keeps the profile. After uninstalling and reinstalling, they log in and land on Today without registering again.

### Phase 2: Wake-up alarm, the critical part (weeks 4–6)
- **Android:** exact alarms, full-screen ringing screen over the lock screen, ringing on the alarm volume channel, re-scheduling after reboot or update, and a guided screen to turn off battery optimisation (per phone brand).
- **iOS 26+:** AlarmKit alarm with lock-screen controls. **Older iOS:** time-sensitive notifications with a "less reliable" notice.
- Hold-to-stop, snooze with a limit, auto-miss after timeout.
- Schedule the next 14 days on the phone so it works offline. Re-schedule when location or settings change.
- Save each result on the phone, then sync it to Firestore.

**Done when:** the alarm rings on a locked phone, on silent, after a restart and in airplane mode, on every test phone, 7 mornings in a row.

### Phase 3: Class call and attendance (week 7)
- The group's class time and link come from Firestore, and changes reach phones through push.
- The meeting reminder is its own alarm, not chained to the wake-up call. In the Gulf it rings before Fajr, in India after. The Today screen orders the two by time.
- A day's result is final only when both the wake-up and the meeting have an outcome, whichever comes first.
- Full-screen class ring. **Join** opens the meeting link and records `present` with server time.
- A Cloud Function marks `absent` when the join window closes with no join.

**Done when:** joining within the window gives Present, and ignoring the call gives Absent, both visible to the admin.

### Phase 4: Results and member report (week 8)
- A Cloud Function calculates daily marks from `config/rules`, plus attendance %, wake-up % and grade.
- Member report: summary, day-by-day strip, daily log.
- Basic in-app admin: today's group status.

**Done when:** a member's numbers match a hand calculation for a test week.

### Phase 5: Web admin dashboard (weeks 9–10)
- Admin login (Google sign-in plus the admin custom claim).
- **Approvals:** a list of pending members with their referrer, approve or reject, and assign a group.
- **Roles** (super admin only): promote or demote any member to Admin or Super admin. The last super admin is protected.
- Groups: create and edit, assign members, set class time, link, join window and active days.
- Referral reports: chain per member, referral tree, top referrers, with a date range.
- Community list with a **From / To date range**; member detail report.
- Marking rules and grade boundaries.
- Export to Excel (CSV) and PDF.
- Hosted on Firebase Hosting.

**Done when:** an admin can run a group for a week entirely from the dashboard.

### Phase 6: Testing and beta (weeks 11–13)
- Device test matrix (brands × Android versions × iOS versions). Scenarios: locked, silent, Do Not Disturb, low battery, reboot, travel to another time zone, no internet.
- Native Tamil review of every screen.
- Privacy policy, Play **Data safety** form, Apple privacy labels.
- Play declarations for **exact alarm** and **full-screen intent** (alarm app).
- Switch Android to the **`play` flavor**: self-updater removed, Play In-App Updates added. Enroll in Play App Signing with our existing keystore.
- Google Play closed test: 12+ testers for 14 days. iOS: TestFlight.

**Done when:** the closed test passes 14 days with no missed alarms caused by the app.

### Phase 7: Launch (week 14)
- Publish to Google Play and the App Store.
- Watch crash reports (Firebase Crashlytics) and feedback, and fix issues weekly.

### Later ideas (not in the first release)
- Arabic language; an adhan sound with escalating volume; streaks and badges; parent or mentor view; check-in code for stricter attendance.

---

## How we work each phase

1. **Plan:** I confirm the phase's scope and any questions with you.
2. **Build:** I write the code on a branch (`phase-1-foundation`, …) and push it to GitHub.
3. **Build the app:** GitHub Actions produces an Android APK, and Codemagic (or a Mac) produces an iOS TestFlight build.
4. **You test:** install on your phones and follow that phase's test checklist.
5. **Feedback:** you send issues (screenshots help), and I fix them on the same branch.
6. **Merge:** when the phase's "Done when" is met, merge to `main` and start the next phase.

## Costs to expect

| Item | Cost |
|---|---|
| Google Play developer | $25 once |
| Apple Developer | $99 / year |
| Firebase | Google/Apple sign-in is free. Cloud Functions need the Blaze plan, which is small at this scale and starts with a one-time $300 credit. No SMS cost. |
| Codemagic (if no Mac) | Free tier covers some build minutes per month |
| Domain for privacy policy | Optional, about $10 / year (Firebase Hosting can host the page for free) |
