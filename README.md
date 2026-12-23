<div align="center">

<img src="docs/images/banner.png" alt="Tsumugi Mobile: weaving ideas into finished work, from your pocket" width="100%">

# Tsumugi Mobile · つむぎ

**🧵 The phone companion to Tsumugi: tasks, projects and notes, with why each one exists.**<br>
つむぎ、手のひらで。<br>
<sub>By Moeko Works</sub>

[![Web app](https://img.shields.io/badge/web%20app-tsumugi--webapp.vercel.app-c73579?style=for-the-badge&logo=vercel&logoColor=white)](https://tsumugi-webapp.vercel.app)
![Status: early](https://img.shields.io/badge/status-early%20development-8ed1b2?style=for-the-badge)

![Flutter](https://img.shields.io/badge/Flutter-stable-02569B?logo=flutter&logoColor=white)
![Android](https://img.shields.io/badge/platform-Android-3ddc84?logo=android&logoColor=white)
![Riverpod](https://img.shields.io/badge/state-Riverpod-7db7ee)
![Light and dark](https://img.shields.io/badge/themes-light%20%26%20dark-b59ad8)

[About](#about) · [Screenshots](#screenshots) · [Features](#features) · [Run it](#run-it) · [Server](#signing-in-and-the-server) · [Brand](#brand-and-design) · [Documents](#documents)

</div>

---

## About

Tsumugi (つむぎ) is spun silk: many threads drawn into one cloth. [The web app](https://github.com/PastelSalt/tsumugi-webapp) links objectives, requirements, milestones, tasks and notes so any piece of work can be traced to the reason it started. This is the same workspace, designed for a phone.

There are two ways in:

- **Demo:** bundled sample data, no account, no network. It sends and stores nothing, and stays in every build.
- **Signed in:** your real workspace from the Tsumugi server.

## Screenshots

These are the app's own test renderings, with sample data.

| Home | Calendar | Note | Insights |
|---|---|---|---|
| <img src="test/goldens/home.png" alt="Home: what needs you today"> | <img src="test/goldens/tasks_calendar.png" alt="Tasks on a month calendar"> | <img src="test/goldens/note.png" alt="A note"> | <img src="test/goldens/insights.png" alt="Insights: progress and coverage"> |

| Dark home | Dark tasks | Dark project | Projects |
|---|---|---|---|
| <img src="test/goldens/dark_home.png" alt="Home in the dark theme"> | <img src="test/goldens/dark_tasks.png" alt="Tasks in the dark theme"> | <img src="test/goldens/dark_project.png" alt="A project in the dark theme"> | <img src="test/goldens/projects.png" alt="Project list"> |

## Features

- 🏠 **Home** shows what needs you now and what is next.
- ✅ **Tasks** by today, upcoming or calendar. Swipe right to complete, left to move to tomorrow, with Undo.
- ➕ **Quick add,** also from a long press on the launcher icon.
- 🗂️ **Projects** with milestones, requirements and history.
- 📝 **Notes** that save as you type, with Markdown preview, pins, tags and search.
- 📊 **Insights** on progress, coverage and what is overdue.
- 📱 **Phone and tablet layouts,** light and dark themes, reduced-motion support.
- ♿ **Accessibility guidelines** are checked by automated tests in both themes.

**Still preview-only when signed in:** editing a project, milestone and requirement writes, marking history reviewed, syncing preferences, changing the password, pull to refresh and an offline outbox.

## Run it

You need Flutter (stable) with the Android toolchain. Android is the only platform for now.

```bash
flutter pub get
flutter run
```

The demo needs nothing else: choose **Continue as demo user**.

## Signing in and the server

Release builds use the live server, `https://tsumugi-webapp.vercel.app/api/v1`; debug builds use a server on your computer. `--dart-define=API_BASE=…` overrides both. The API contract is in the web repository's [`docs/PLAN-D-01.md`](https://github.com/PastelSalt/tsumugi-webapp/blob/main/docs/PLAN-D-01.md).

The free server sleeps when unused and takes about a minute to wake, so the app waits up to 100 seconds and says the server is waking. It retries a read once and never repeats a change by itself.

<details>
<summary><b>Running against a local server</b></summary>

```bash
# In the web repository: npm run setup, npm run seed (optional),
# set HOST=0.0.0.0 in Server/.env, then npm run dev --prefix Server
flutter run                                              # an emulator reaches the computer at http://10.0.2.2:3001/api/v1
flutter run --dart-define=API_BASE=http://<computer-ip>:3001/api/v1   # a phone on the same Wi-Fi
```

Debug builds allow plain http to the local server; release builds require https and ask only for the `INTERNET` permission.

</details>

<details>
<summary><b>Signing a release with your own key</b></summary>

Without a key, a release build is signed with this computer's debug key: fine for your own phone, not for sharing. To use your own, create a keystore:

```bash
keytool -genkeypair -v -keystore tsumugi-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias tsumugi
```

Then write `android/key.properties` with `storeFile` (the full path of the keystore), `storePassword`, `keyAlias` and `keyPassword`. Both files are git-ignored. **Back them up:** without them an installed app cannot be updated. Raise `version` in `pubspec.yaml` for every build you share.

</details>

## Checks

```bash
flutter analyze
flutter test                          # server checks are skipped by default
flutter build apk --release
```

<details>
<summary><b>Server tests, goldens and icons</b></summary>

```bash
# Read-only check against the live server, creates nothing
flutter test test/integration/live_smoke_test.dart --dart-define=TSUMUGI_SMOKE=https://tsumugi-webapp.vercel.app/api/v1
# Full test against your own server (creates and deletes a throwaway account)
flutter test test/integration --dart-define=TSUMUGI_API=http://127.0.0.1:3001/api/v1
# Only after an intentional visual change
flutter test --update-goldens test/goldens
# Regenerate the launcher icons after changing the brand mark
flutter test tool/render_launcher_icons_test.dart
dart run flutter_launcher_icons
```

Node.js is only needed to re-run the one-off tools in `tool/` (font conversion and the fixtures export).

</details>

**Tested on** a Galaxy A05s with Android 15. Not yet done: a TalkBack pass, usability sessions with other people and a side-by-side check against the live website.

## Brand and design

- **Logo:** the website's "ts" badge (pink `#C73579`, rotated -8 degrees) with the lowercase "tsumugi" wordmark, drawn in `lib/shared/widgets/brand_mark.dart`.
- **Font:** Fredoka, bundled in `assets/fonts/` under the SIL Open Font License (`OFL-Fredoka.txt`).
- **Tokens:** colours, spacing, radii and status tones live in `lib/core/theme/tokens.dart`, taken from the website's styles.

## Documents

| File | What is in it |
|---|---|
| [CODEMAP.md](CODEMAP.md) | Where things live |
| [LOG.md](LOG.md) | Change history |
| [CONTEXT.md](CONTEXT.md) | Rules, decisions and what remains |
| [docs/PLAN-FLUTTER-MOBILE.md](docs/PLAN-FLUTTER-MOBILE.md) | Scope and phases |
| [docs/PLAN-MOBILE-UI.md](docs/PLAN-MOBILE-UI.md) | The mobile-native interface plan |
| [docs/PLAN-UX.md](docs/PLAN-UX.md) | Users, journeys, research and backlog |
| [docs/REFERENCE-WEB-ALIGNMENT.md](docs/REFERENCE-WEB-ALIGNMENT.md) | Tokens and components shared with the website |

## Licence

No open-source licence yet, so all rights are reserved. The Fredoka font keeps its own licence.

---

<div align="center">

🧵 <sub>Weaving ideas into finished work.</sub>

</div>
