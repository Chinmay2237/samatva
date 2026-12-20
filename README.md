# Samatva

**Shared money, in balance.**

Samatva is a trip / flat expense-splitting app (Splitwise-style) with a real
backend, a polished Flutter mobile UI themed on the **VS Code Dark+** palette,
and adaptive layouts that fit everything from small phones to large tablets.

- **Circles** (groups/trips) with invite codes, budgets and currencies
- **Expenses** with four split modes: equal, exact amounts, percentages, shares
- **Balances** per member, simplified settle-up plans, settlements log
- **Insights**: spend totals, category donut, daily bars, per-member paid vs share
- **Activity** feed, global **search**, profile with avatar colour picker
- Money is stored as integer minor units (paise/cents) — every circle always
  sums to exactly zero.

## Design system

The app uses a matte VS Code Dark+ design language: editor surfaces
(`#1E1E1E` / `#252526`), `#3C3C3C` hairline borders, `#D4D4D4` text and the
`#007ACC` blue accent, with Dark+ syntax hues used sparingly. Layouts adapt
from 320dp phones to wide screens: a compact bottom bar on phones and a
macOS-like source-list rail on tablets/desktop. Field hints are generic and
instruction-led (no one-off examples), with Indian currency formatting (`₹`,
lakh/crore grouping) out of the box. Icons are generated as flat,
square/dense launchers with a balanced-split mark on a matte editor panel
(see `android/app/src/main/res/mipmap-*` and `web/icons/`).

## Demo login

```
aarav@demo.app / demo1234
```

The backend seeds itself on first run: 6 users and 3 circles —
`Goa Trip '26` (code `GOA26X`), `Flat 4B` (`FLAT4B`), `Sunday Brunch Club`
(`BRNCH7`). Delete `backend/data/` and restart for a clean seed.

## Run it

### 1. Backend (Dart + shelf + SQLite, port 8787)

```sh
cd backend
dart pub get
dart run bin/server.dart --port 8787
```

Health check: `http://localhost:8787/api/health`. If a Flutter web build
exists in `../build/web`, the same server also serves the app at `/`.

> Linux note: the `sqlite3` package loads the system library
> (`libsqlite3.so.0`) via an override in `backend/lib/db.dart`.
> Auth uses PBKDF2 password hashing and HMAC-signed tokens
> (`SAMATVA_SECRET` env var overrides the dev secret).

### 2. App

```sh
flutter pub get
flutter run                     # Android emulator / device
flutter run -d chrome           # web
```

Default API addresses: web/desktop `http://localhost:8787` (or
`127.0.0.1`), Android emulator `http://10.0.2.2:8787`. Override with
`--dart-define=SAMATVA_API=http://<host>:8787`, or from inside the app via
**Profile → Server** (persisted locally).

### Hosted backend (free)

For a phone on any network, the Dart API can be fronted by a free Cloudflare
Quick Tunnel (no account required):

```sh
# 1. start the API
cd backend
SAMATVA_SECRET=<a-long-random-secret> dart run bin/server.dart --port 8787

# 2. in another terminal, expose it publicly
cloudflared tunnel --url http://127.0.0.1:8787
# prints a URL like https://xxxx.trycloudflare.com
```

Then bake that URL into the app build:

```sh
flutter build apk --release --split-per-abi \
  --dart-define=SAMATVA_API=https://xxxx.trycloudflare.com
```

For a permanent free deployment, `render.yaml` + `backend/Dockerfile` are
included: import the repository as a Render Blueprint (Docker web service),
set `SAMATVA_SECRET`, and point the app at the Render URL. Render's free
plan sleeps when idle; attach a persistent disk if you need data to survive
redeployments.

### 3. Production builds

```sh
flutter build web --release
flutter build apk --release --split-per-abi   # smaller per-device APKs (recommended)
flutter build appbundle --release             # Play Store upload
```

Android release builds enable R8 code shrinking and resource shrinking
(`minifyEnabled` + `shrinkResources`) for smaller app size. The app targets
`minSdk 24` (Android 7+) and uses the Flutter-configured `targetSdk`.

## Sharing with your trip

No accounts to manage: on first launch each phone asks only for a display
name (no password). The app registers a generated local identity on the
backend and remembers it on-device, so everyone joins as themselves and
later launches open straight into the app.

1. Install the APK (or open the web build) on each friend's phone.
2. Point the app at your backend: **Profile → Server** (or the server chip
   on the name screen). Same Wi-Fi? Your PC's LAN address
   (`http://192.168.x.x:8787`) works. Across the internet, expose the
   backend with a tunnel, e.g.
   `cloudflared tunnel --url http://localhost:8787`, and share that
   `https://…trycloudflare.com` address instead. The tunnel/backend must
   keep running while friends use it.
3. In an existing circle: **Circle settings → Share** copies a ready-made
   invite (code + server address + steps). Friends enter their name once,
   then **Circles → Join with code**.

The owner's own phone can be baked with the LAN address at build time:
`flutter build apk --release --dart-define=SAMATVA_API=http://192.168.x.x:8787`.

## Tests

```sh
flutter test                    # unit + widget + live-backend e2e (skips if backend down)
cd backend && dart test         # money math + auth
```

The e2e widget test logs in against a real backend and walks home → group
tabs → composer split modes → settle screen at 320px and 411px widths,
so layout regressions fail loudly.

## API summary

| Method | Path | Notes |
|---|---|---|
| POST | `/api/auth/register` · `/api/auth/login` | returns `{token, user}` |
| GET | `/api/me` · PATCH `/api/me` | profile + avatar colour |
| GET | `/api/home` | totals, circles, activity, 30-day spend |
| GET/POST | `/api/groups` | list / create (placeholder emails OK) |
| POST | `/api/groups/join` | join by invite code |
| GET/PATCH/DELETE | `/api/groups/<id>` | detail / rename+budget / leave (`?hard=1` deletes) |
| POST | `/api/groups/<id>/members` | invite by email (placeholder until signup) |
| POST | `/api/groups/<id>/expenses` | equal / exact / percent / shares splits |
| DELETE | `/api/expenses/<id>` | removes expense, recomputes balances |
| POST | `/api/groups/<id>/settlements` | record a settle-up payment |
| GET | `/api/activity?limit=` · `/api/search?q=` | feed + expense search |

## Project map

```
lib/
  core/     theme, models, api client, store (ChangeNotifier), format, categories
  ui/
    screens/  splash, name gate (first launch), shell (home/circles/activity/you),
              group, add expense, settle, new/join circle, search
    sheets/   server URL, expense detail, circle settings
    widgets/  aurora backdrop, glass, motion, logo, avatars, buttons, fields,
              charts (donut, bars, rings), shared cards
backend/
  lib/      db (schema + seed), store (business logic), api (routes),
            money (split + debt simplification), auth (PBKDF2 + HMAC tokens)
  test/     money_test.dart, auth_test.dart
test/       format_test.dart, widget_test.dart, e2e_smoke_test.dart
assets/fonts/  Manrope + Sora (bundled)
```

State management is intentionally dependency-free: a single `AppStore`
`ChangeNotifier` exposed through `AppScope`, custom page transitions, and
the `http` + `shared_preferences` packages. The layout adapts from compact
phones (320dp) to wide screens via page-padding breakpoints and a max
content width.
