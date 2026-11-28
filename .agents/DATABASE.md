# Database (Supabase)

The backend is Supabase only: Auth, Postgres 15+, Row Level Security and Realtime. There is no
custom server. The schema contract is the ERM in [`docs/mer.puml`](../docs/mer.puml) (rendered
as `docs/mer.svg`). This file says how to implement and change it. App-side access rules are in
[`ARCHITECTURAL_SPINE.md`](./ARCHITECTURAL_SPINE.md).

## Layout

```text
supabase/
  config.toml                 supabase init; seed runs catalogs.sql, generator.sql, reset.sql
  migrations/                 <timestamp>_<what>.sql, applied in order, never edited once merged
  seed/
    README.md                 how to reset, analyst accounts, volumes, injected patterns
    catalogs.sql              seed.load_catalogs(): currencies, countries, cities, banks, channels,
                              MCCs, fraud_types, confidence_levels, severity_levels,
                              severity_thresholds, exchange_rates
    generator.sql             installs seed.reset_demo_data() in the private seed schema (pure SQL,
                              deterministic: customers, accounts, transactions, alerts, labels…)
    reset.sql                 select seed.reset_demo_data();
    reset.sh / reset.ps1      run the three files with psql against $SUPABASE_DB_URL
  tests/                      pgTAP tests (supabase test db)
```

The baseline `20261103000100`–`20261103001400` follows the list below and reproduces the
schema first built by hand in the hosted project. Those versions are recorded as applied in
the hosted migration history, so `supabase db push` only sends what comes after them. The
baseline is applied, so treat it like any merged migration and never edit it.

Baseline migrations, one concern each:

1. extensions (`citext`, `pg_trgm`)
2. enums
3. catalogs
4. analysts and the trigger on `auth.users`
5. banking tables
6. labeling
7. AI alerts
8. notifications and audit
9. triggers
10. RPCs
11. views
12. RLS and grants
13. realtime publication
14. indexes

## Rules

1. **The ERM is the contract.** Any schema change updates, in the same change:
   - `docs/mer.puml` (and the re-rendered `mer.svg`)
   - a **new** migration
   - the affected Dart models and their tests
   - the seed, if it is affected

   Never edit a migration that others may have applied.
2. **Naming:**
   - English, `snake_case`, plural table names, enum values as in the ERM.
   - `timestamptz` for instants, `date` for days.
   - Money is `numeric(18,2)` with its `currency_code` next to it. Never floats.
   - Coordinates are `numeric(9,6)`.
3. **The database enforces the business rules.** CHECKs, triggers and RPCs implement every rule
   in the ERM notes. The app's checks are only a convenience. If a rule can be broken by a
   direct API call, it is not implemented.
4. **Catalogs are read only for the app.** This covers `fraud_types`, `confidence_levels`,
   `severity_levels`, `severity_thresholds`, `currencies`, `countries`, `cities`, `banks`,
   `channels`, `merchant_categories` and `exchange_rates`. The seed loads them and `authenticated`
   only gets `SELECT`.
5. **One current label per transaction, last write wins.** `labels.transaction_id` is unique.
   Each save bumps `version` and sets `analyst_id = auth.uid()` and `updated_at` **in the
   database** (default / trigger), never from client input. The history lives in `audit_log`.
6. **Audit is append only.** AFTER INSERT/UPDATE triggers on `labels` (with its fraud types) and
   `ai_alerts` write `audit_log` (analyst, action, entity, entity id, transaction id, old and new
   JSON). `authenticated` has no `INSERT`, `UPDATE` or `DELETE` on `audit_log`. The trigger is
   `security definer`.
7. **`transactions.is_labeled`** is maintained by a trigger on `labels`. Never set it from the app.
8. **Notifications:** an AFTER INSERT trigger on `ai_alerts` creates one `alert_new` row per
   analyst ("Nueva alerta · score 92"). Analysts can only read and mark as read (`read_at`)
   their own rows.

## RLS and grants

- RLS is **enabled on every table in `public`**. The `anon` role gets nothing.
- `authenticated` can `SELECT` all banking data, catalogs, alerts, labels and audit. There is no
  per-customer restriction and no masking.
- Writes allowed to `authenticated`:
  - `labels` / `label_fraud_types`: the app writes them only through `label_transactions`
    (manual labels) and `resolve_alert` (alert labels). The direct policies that remain only
    let an analyst write a manual label as themselves (`analyst_id = auth.uid()`) and its
    fraud types. Nobody may `DELETE` labels or `TRUNCATE` the labeling tables or
    `notifications`.
  - `ai_alerts`: **only** through `resolve_alert` (`security definer`). No direct `UPDATE`.
  - `notifications`: `UPDATE (read_at)` where `analyst_id = auth.uid()`.
- Views are created with `security_invoker = true` so the caller's RLS applies.
- The service-role key is used only by the local seed script. It never goes in the app or in
  git.

## RPCs

All RPCs:

- run in one transaction
- validate their input
- raise errors with a stable **key** in the message, which the app maps to Spanish text in
  `core/errors`: `raise exception 'alert_already_resolved' using errcode = 'P0001'`. The
  message is the key alone, with no other text. A caller that is not an analyst gets `42501`.

| Function | Does | Error keys |
| --- | --- | --- |
| `label_transactions(p_transaction_ids bigint[], p_verdict, p_confidence int, p_fraud_type_ids int[] = '{}', p_severity = null, p_justification = null)` | Applies one label to one or many transactions (HU-04 sends one id, HU-05 many), `source = 'manual'`, and replaces their fraud types. There is no `save_label`: a single label is this call with one id. Fraud needs types and a severity; fraud types sent with another verdict are ignored. Every id must exist. Returns how many already had a label (`int`). | `transaction_not_found`, `fraud_type_required`, `severity_required`, `severity_not_allowed`, `justification_required` |
| `resolve_alert(p_alert_id uuid, p_action alert_status, p_confidence int, p_final_type_id int = null, p_severity = null, p_justification = null, p_excluded_transaction_ids bigint[] = '{}')` | Locks the alert (`SELECT … FOR UPDATE`) and fails if it is not `pending`, so the first analyst wins. Sets status, `resolved_by`, `resolved_at`, `final_type_id`, then creates or replaces the label of each involved transaction not excluded (`source = 'alert'`, the confidence sent, for every action): confirm → fraud + suggested type; reject → not_fraud, no severity; reclassify → fraud + `p_final_type_id`. For fraud, a null `p_severity` falls back to `severity_for_amount` per transaction. Excluded transactions keep their current label. Returns the alert row. | `alert_not_found`, `alert_already_resolved`, `invalid_action`, `fraud_type_required` (reclassify without type), `final_type_must_differ`, `severity_not_allowed`, `justification_required` |
| `global_search(q text, max_results int = 20)` | Searches customers (`search_vector`, trigram on names, document number), accounts (`last4`) and transactions (`code`). Returns `kind` (customer, account, transaction), `ref_id`, `title`, `subtitle`, `score`. | — |
| `customer_range_totals(p_customer_id uuid, p_from timestamptz = null, p_to timestamptz = null, p_account_id uuid = null)` | A-02 header (HU-03): money in, out and net of the customer's accounts per currency, from `ledger_entries`. `p_from` inclusive, `p_to` exclusive, null leaves that end open. | — |
| `customer_monthly_activity(p_customer_id uuid, p_from timestamptz = null, p_to timestamptz = null)` | Transactions and amount per calendar month (UTC) and currency. It fed the «Actividad por mes» chart, removed from the report; the app no longer calls it. | — |
| `fraud_stats_kpis(p_from date, p_to date, p_country text)` | Statistics "Fraude" cards: `total_transactions`, `labeled`, `fraud` and `committed_amount_cop` (one total, converted with `exchange_rates`). A fraud counts once, whatever its types. | — |
| `fraud_over_time(p_from, p_to, p_country)` | Frauds per week: `period_start` (Monday, UTC) and `fraud_count`. A week without frauds has no row; the app fills it with 0. | — |
| `fraud_grouped(p_by text, p_from, p_to, p_country)` | Frauds per `'type'`, `'channel'` or `'country'` as `key` (the code) and `count`. By type, a fraud with two types counts once in each. | `invalid_group_by` |
| `ai_performance(p_from, p_to, p_country)` | Alerts per `suggested_type_code`, `status` and `final_type_code` (`NONE` when rejected, null while pending), for the alerts generated in the range, of customers of the country. Feeds the "IA" tab and the confusion matrix. | — |
| `simulate_ai_alert()` | The simulated AI (HU-06, HU-16): raises one new pending alert on the most unusual of 200 random recent outgoing transactions that are in no alert, with its transaction and 2–5 reasons written with the seed's texts (`seed.reason_text`); the `notify_new_alert` trigger then notifies every analyst. `security definer`, **only `service_role`** can execute it (SQL editor, a script with the service key, `tool/alert_simulator`), never an analyst. Returns the alert as JSON. | `seed_not_installed`, `no_candidate_transaction` |

The four statistics functions are `security invoker` (RLS applies), take the same three
filters and treat a null filter as "no filter". They return a few dozen rows at most.

## Views (read models)

The app reads lists and statistics from views, so it never joins on the client:

| View | Feeds |
| --- | --- |
| `v_transactions_list` | A-01 and the customer view table: transaction + customer + masked account + country + channel + top pending/any alert score + label verdict and status + latitude, longitude and city name (timeline and map, HU-10, HU-11) + `customer_local_at`, the time on the clock of the customer's country (`countries.time_zone`), for unusual hours |
| `v_customer_label_progress` | Customer view header: labeled / total, pending alerts |
| `v_labeling_progress` | Overall labeling progress. The statistics page uses `fraud_stats_kpis`, which filters |
| `v_fraud_stats` | Frauds by type and currency, with amounts per currency. It has no date or country: the statistics page uses the functions above |
| `v_ai_performance` | Alerts by suggested type, status, final type and score range, without date or country. The statistics page uses `ai_performance` |
| `v_stats_transactions` | One row per transaction with date, channel, customer country, amount in COP (`amount * exchange_rates.rate_to_cop`) and label verdict. The base of `fraud_stats_kpis`, `fraud_over_time` and `fraud_grouped` |
| `v_account_balance_history` | Report "Cuentas" and the summary activity chart |

`v_transfer_edges` (transfer graph) and precision by score range are **out of scope**. Do not
build on them: `v_transfer_edges` exists only because the baseline copied the hosted schema,
and the app never reads it. Statistics filters (date range, country) go through the parameters of the
statistics functions, which apply them in the `WHERE` on the server.

## Realtime

- Add `ai_alerts`, `labels`, `transactions` and `notifications` to the `supabase_realtime`
  publication.
- `REPLICA IDENTITY FULL` on `ai_alerts` and `labels`, so updates carry the old status.
- Realtime respects RLS: the analysts' `SELECT` policies are what let them receive events.

## Indexes

From the ERM:

- `transactions(source_account_id, occurred_at)`, `transactions(destination_account_id, occurred_at)`
- `transactions(is_labeled, occurred_at)`
- `ai_alerts(status, score desc)`
- `security_events(customer_id, occurred_at)`
- `audit_log(entity, entity_id)`, `audit_log(transaction_id)`
- `notifications(analyst_id) where read_at is null`
- `pg_trgm` GIN on customer names, GIN on `customers.search_vector`

Add an index for every new filter or sort the UI offers, and check it with
`explain analyze` against the full seed.

## Seed

- **Reproducible:** values come from `seed.h(key)` (md5 of a stable key), never `random()`.
  `select seed.reset_demo_data();` (or `supabase db reset` locally) rebuilds the same rows and
  ids every time. How to run it and what it produces: [`supabase/seed/README.md`](../supabase/seed/README.md).
- **Target volumes:** about 2,000 customers, 3,500 accounts, 50,000+ transactions over several
  months, and 1,500 AI alerts.
- **Countries and data:**
  - Colombia, Mexico, Peru, Chile, Argentina and Brazil, with their currencies (COP, MXN, PEN,
    CLP, ARS, BRL), real cities and coordinates.
  - Local channels (PSE, SPEI, Yape, Pix, interbank, ATM, POS, app, web, payroll).
  - Faker locales per country and documents per `countries.primary_document_type`.
- **Fraud patterns are injected on purpose** and recorded in the private `seed` schema
  (`seed.injected_patterns`), never exposed through the API:
  - burst after a password change
  - impossible travel
  - structuring
  - new device + SIM change
  - mule accounts
  - and so on
  
  Include **false-positive alerts** (alerts that should be rejected) and alerts whose
  transactions already have a label.
- Alerts carry 2–5 readable reasons with `weight`, `evidence` and `metric` (the "dato que las
  respalda"), in Spanish, e.g. "Monto 8,2× mayor al promedio de 90 días".
- **Labels:** pre-label a share of transactions so progress, statistics and history are not
  empty, with several analysts and edits.
- **Analysts:** one user per team member plus a demo user (`*@monedasegura.test`), inserted
  into `auth.users` / `auth.identities` by the generator. Demo password only.
- **Severity thresholds per currency:** an open point in the stories. Define them in
  `catalogs.sql` and keep them consistent with the injected amounts.
- **Exchange rates:** fixed `rate_to_cop` per currency in `catalogs.sql`, dated with
  `as_of`. It is simulated data, not a live feed.

## Alert generator (HU-16)

New alerts reach the app only as rows inserted in `ai_alerts`; there is no simulated
realtime on the client. Whatever inserts them must respect the same contract as the seed:

- one `ai_alerts` row (`status = 'pending'`, `score` 0–100, `suggested_type_id`,
  `model_version`, `generated_at`), its `ai_alert_transactions` (one `is_primary`) and 2–5
  `ai_alert_reasons` in Spanish;
- it runs with a role that may write `ai_alerts` (never `authenticated`, which has no
  privileges on it), so it is not part of the app;
- the AFTER INSERT trigger then creates one `alert_new` notification per analyst, and the
  `supabase_realtime` publication delivers the alert and the notification to the app.

> **TODO (F-10):** the generator's function or script name, how to run it (local and hosted)
> and how often. Fill in when the generator is merged.

## Tests (`supabase/tests`, pgTAP)

Run them against the **local** stack only, never the hosted project:

```bash
supabase start        # local stack (Docker)
supabase db reset     # migrations + seed: the tests read the seed data
supabase test db      # every file in supabase/tests, through pg_prove
supabase test db supabase/tests/resolve_alert_test.sql   # one file
```

Each file runs inside `begin … rollback`, so a run leaves the database as the reset left it.
The tests act as a seed analyst (`set role authenticated` + `request.jwt.claims`), so
`auth.uid()`, RLS and grants behave as they do for the app. What each file covers is listed
in [`supabase/README.md`](../supabase/README.md):

| File | Covers |
| --- | --- |
| `resolve_alert_test.sql` | HU-08: each action, excluded transactions, the second resolver getting `alert_already_resolved`, every error key |
| `label_transactions_test.sql` | HU-04, HU-05: every label rule and error key, the overwritten count, the CHECKs and the fraud-type trigger without the RPC |
| `label_triggers_test.sql` | HU-15, HU-16: version, last write wins, `is_labeled`, audit rows, notifications for a new alert |
| `rls_test.sql` | `anon` sees nothing; analysts cannot write `audit_log`, `ai_alerts` or catalogs, write labels as someone else, delete labels, or read other analysts' notifications |

A new rule in a migration comes with its test in the same change.
