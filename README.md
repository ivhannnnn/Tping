# Tkeeping (OJT)

Daily time records (DTR) app for an OJT program. Two kinds of users:

- **Admin** (OJT supervisor): creates the program and gets an invite code,
  approves interns, sees today's attendance (present, on the clock, late,
  not in), each intern's DTR and punch locations, and exports DTRs as PDF.
- **Intern**: registers with the admin's invite code, waits for approval,
  then gets one Time In and one Time Out per day, each saved with GPS, and
  tracks rendered vs. required OJT hours.

Flutter + Firebase (Auth, Cloud Firestore).

## Firebase setup (one time, in the Firebase console for project `tkeeping`)

1. **Authentication → Sign-in method → Email/Password → Enable.**
2. **Firestore Database → Create database** (production mode, a region near your users).
3. **Firestore → Rules:** paste the contents of `firestore.rules` and Publish,
   or with the Firebase CLI: `firebase deploy --only firestore:rules`.

The Android app is already linked: `android/app/google-services.json`
(package `tkeeping.app`) and the Google services Gradle plugin.

## Run

```bash
flutter pub get
flutter run
```

## Web version (iPhone)

The same app runs in a browser at **https://tkeeping.web.app**. iPhone users
open it in Safari and tap Share → Add to Home Screen. It uses the "Tkeeping
Web" Firebase app (settings in `lib/firebase_options.dart`).

Update the site after changes:

```bash
flutter build web --release && firebase deploy --only hosting
```

## How the data is stored

| Collection | Document | Holds |
|---|---|---|
| `users` | `{uid}` | role (admin / intern), status (pending / approved / declined), name, email, programId; intern: school, course, requiredHours; admin: company, position |
| `programs` | `{id}` | company name, admin, invite code, shift start/end, lunch minutes, office location + radius |
| `inviteCodes` | `{TK-1234}` | programId |
| `punches` | `{uid}_{yyyy-MM-dd}` | timeIn / timeOut: server time + lat, lng, accuracy |

`firestore.rules` enforces on the server: only approved interns can punch,
2 punches per day, Time Out only after Time In, times from the server clock,
records can't be deleted, interns see only their own records, and an admin
sees only their own program's interns.

Rules the app applies when showing records: a Time In after the shift start
is **Late**; hours rendered subtract the lunch break on days of 5 hours or
more; absences are weekdays with no Time In since the intern registered; a
punch within the office radius shows as **At office**.

## Code map

- `lib/main.dart`: Firebase start-up; sends each user to the Admin app, the Intern app, or the waiting-for-approval screen
- `lib/data/repo.dart`: every Firebase read and write
- `lib/data/models.dart`: users, program (late / lunch / office rules), punches
- `lib/data/dtr.dart`: DTR counts and the PDF export
- `lib/data/location.dart`: GPS reading at punch time
- `lib/ui/auth_screens.dart`: Welcome, Log in, Register (Intern / Admin), Forgot password
- `lib/ui/intern/`: Today, My DTR
- `lib/ui/admin/`: Today's attendance, Interns (approvals, invite code, office, shift), one intern's DTR
