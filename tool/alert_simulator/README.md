# Alert simulator

A small desktop app, **separate from Moneda Segura**, that raises simulated AI alerts in a
Supabase project with `public.simulate_ai_alert()` (HU-06, HU-16). Every alert reaches all the
analysts as a notification, so the app's toast, bell and realtime inbox can be shown with
alerts that are really new.

It is a demo and testing tool: it is not part of the app, never ships and is not built with it.

## Why a separate app

The function needs the **service key**, because analysts must not be able to raise alerts from
the app. That key skips every RLS policy, so:

- It is **read from environment variables when the tool starts**, never passed with
  `--dart-define` (that would compile it into the binary) and never written to `env.json` (the
  app compiles that file).
- It lives in its own package, so nothing of it reaches the app's build.

## Run it

1. The project needs the migration `20261128120000_simulate_ai_alert.sql` and the seed's
   `generator.sql` (see [`supabase/seed/README.md`](../../supabase/seed/README.md)).
2. Get the service key from the dashboard: Project Settings → API Keys (`secret` /
   `service_role`).
3. Set the variables in the terminal and run the app from this folder:

   ```powershell
   cd tool/alert_simulator
   # The same project as the app: the URL comes from env.json.
   $env:SUPABASE_URL = (Get-Content ..\..\env.json | ConvertFrom-Json).SUPABASE_URL
   # The real service key, copied from the dashboard (sb_secret_… or eyJ…).
   $env:SUPABASE_SERVICE_ROLE_KEY = 'sb_secret_...'
   flutter pub get
   flutter run -d windows
   ```

   Replace the example values: an address with `<ref>` or a key with `<…>` opens the
   configuration screen instead of the simulator.

   ```bash
   cd tool/alert_simulator
   export SUPABASE_URL='https://<ref>.supabase.co'
   export SUPABASE_SERVICE_ROLE_KEY='<service key>'
   flutter pub get
   flutter run -d macos   # or -d linux
   ```

   The variables last while the terminal is open. Without them the app opens a screen that
   says which one is missing.

## What it does

- **Generar 1 alerta** and **Generar 5** raise alerts one after another.
- **Automático cada 1 · 2 · 5 min** raises one now and then one per interval, only while the
  window is open. It stops on the first error.
- The list shows the alerts of this session: code, customer, score, suggested type,
  transaction, number of reasons and the notifications created.
- Errors say what to fix: the key is not the service key, the migration or the seed generator
  is missing, or no recent transaction is left without an alert.

## Code

| Path | What |
| --- | --- |
| `lib/main.dart` | Reads the environment, loads the app's font, opens the simulator |
| `lib/src/simulator_config.dart` | URL and service key from the environment |
| `lib/src/simulator_client.dart` | `POST /rest/v1/rpc/simulate_ai_alert`, typed failures |
| `lib/src/simulator_controller.dart` | Riverpod state: generate, automatic mode, last failure |
| `lib/src/simulator_screen.dart` | The screen, built with the app's `core/ui` kit |
| `lib/src/package_assets.dart` | Finds the app's icons and font from this package |

It depends on the app by path (`monedasegura: path: ../..`) only to reuse its theme, its
component kit and its domain labels. The app's `analysis_options.yaml` excludes this folder:
analyze and test it here.

```bash
flutter analyze
flutter test
```
