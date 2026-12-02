# The Fajr Movement

Clickable mobile prototype for testing the app flow before building the real app.

**Rise • Pray • Lead • Serve**

## Flow
1. **Start:** set name, language (English / Tamil), location (GPS or city), and wake-up preferences.
2. **Process 1, Fajr wake-up:** a full-screen ringing call before Fajr, with hold-to-stop and snooze.
3. **Process 2, class call:** a full-screen class call. Tapping Join opens the meeting link and marks the member present.
4. **Process 3, results:** update the database, calculate %, give marks.
5. **Report:** attendance, Fajr wake-up rate, marks and grade.

The admin view has the Community list with a date range (from / to), the class schedule, and the marking rules.

## Try it
Open the GitHub Pages link on your phone. Test mode shortens the waits (snooze = 5 s, ring timeout = 30 s).

Files: `index.html` (the prototype), `app flow.jpg` (flow diagram), `theme.jpg` (brand theme).

## Repository layout
- `app/`: the **fajarMov** Flutter app (Android first; iOS later)
- `prototype/`, `index.html`: clickable prototype (GitHub Pages)
- `PLAN.md`: phases and decisions · `SPEC.md`: app specification (versions, builds, updates)
- `.github/workflows/android.yml`: every build gets a new version `MAJOR.MINOR.BUILD`, a signed APK and `latest.json` on GitHub Releases

## Install the test app (Android)
Open the [latest release](https://github.com/adetivedesk/fajarMovment/releases/latest) on your phone, download `fajarMov-x.y.z.apk`, and allow "Install unknown apps" for your browser when asked.
