-- simulate_ai_alert (HU-06, HU-16): the simulated AI raises one new pending alert, so the
-- notify_new_alert trigger creates a real notification per analyst.
--
-- It picks a recent outgoing transaction of a customer that is in no alert yet (the most
-- unusual of a random sample), measures what is odd about it with the customer's own
-- history, and writes the alert, its transaction and 2–5 reasons. The reason texts come
-- from the seed generator (seed.reason_text, seed.fmt_money, seed.fmt_x), so a simulated
-- alert reads like the seeded ones. It needs supabase/seed/generator.sql installed.
--
-- Not for the app: only service_role (and postgres) may run it, from the SQL editor, a
-- script with the service key or the alert simulator in tool/alert_simulator. Analysts
-- (authenticated) and anon cannot. See supabase/seed/README.md.
--
-- Keys: seed_not_installed, no_candidate_transaction.

create or replace function public.simulate_ai_alert()
returns jsonb
language plpgsql
volatile
security definer
set search_path to ''
as $$
declare
  v_tx         record;
  v_ratio      double precision;
  v_new_benef  boolean;
  v_new_device boolean;
  v_night      boolean;
  v_pct_income numeric;
  v_device     text;
  v_benef      text;
  v_benef_bank text;
  v_local      timestamp;
  v_codes      text[] := '{}';
  v_values     jsonb;
  v_type       text;
  v_score      integer;
  v_summary    text;
  v_weights    double precision[] := array[0.36, 0.25, 0.18, 0.12, 0.09];
  v_sum        double precision := 0;
  v_alert      public.ai_alerts;
  v_reason     record;
  v_notified   integer;
  i            integer;
begin
  if to_regprocedure('seed.reason_text(text, jsonb)') is null then
    raise exception 'seed_not_installed' using errcode = 'P0001';
  end if;

  -- The most unusual of 200 random outgoing transactions of the last 30 days of data
  -- (the seed may end before today), compared with the account's 90 previous days.
  with sample as (
    select t.id, t.occurred_at, t.type, t.amount, t.currency_code, t.destination_account_id,
           t.device_id, a.id as account_id, a.customer_id
      from public.transactions t
      join public.accounts a on a.id = t.source_account_id and a.customer_id is not null
     where t.status = 'approved'
       and t.type in ('transfer', 'purchase', 'payment', 'withdrawal')
       and t.occurred_at >= (select max(occurred_at) from public.transactions) - interval '30 days'
       and not exists (
         select 1 from public.ai_alert_transactions x where x.transaction_id = t.id)
     order by random()
     limit 200
  ), measured as (
    select s.*,
           (select avg(p.amount)
              from public.transactions p
             where p.source_account_id = s.account_id
               and p.occurred_at >= s.occurred_at - interval '90 days'
               and p.occurred_at < s.occurred_at) as baseline
      from sample s
  )
  select m.*, c.first_names || ' ' || c.last_names as customer_name, c.declared_income,
         c.income_currency, co.time_zone
    into v_tx
    from measured m
    join public.customers c on c.id = m.customer_id
    join public.countries co on co.code = c.country_code
   order by m.amount / nullif(m.baseline, 0) desc nulls last
   limit 1;

  if not found then
    raise exception 'no_candidate_transaction' using errcode = 'P0001';
  end if;

  -- What is odd about it.
  v_ratio := (v_tx.amount / nullif(v_tx.baseline, 0))::double precision;

  v_new_benef := v_tx.destination_account_id is not null and not exists (
    select 1 from public.transactions p
     where p.source_account_id = v_tx.account_id
       and p.destination_account_id = v_tx.destination_account_id
       and p.occurred_at < v_tx.occurred_at);
  if v_new_benef then
    -- Accounts of other banks carry the holder's name; the bank's own, their customer's.
    select coalesce(a.holder_name, c.first_names || ' ' || c.last_names, 'otra cuenta'), b.name
      into v_benef, v_benef_bank
      from public.accounts a
      join public.banks b on b.id = a.bank_id
      left join public.customers c on c.id = a.customer_id
     where a.id = v_tx.destination_account_id;
  end if;

  select trim(coalesce(d.brand || ' ' || d.model, d.type::text)),
         cd.first_seen_at >= v_tx.occurred_at - interval '2 days'
    into v_device, v_new_device
    from public.customer_devices cd
    join public.devices d on d.id = cd.device_id
   where cd.customer_id = v_tx.customer_id and cd.device_id = v_tx.device_id;
  v_new_device := coalesce(v_new_device, false);

  v_local := v_tx.occurred_at at time zone v_tx.time_zone;
  v_night := extract(hour from v_local) < 5;

  if v_tx.declared_income > 0 and v_tx.income_currency = v_tx.currency_code then
    v_pct_income := round(100 * v_tx.amount / v_tx.declared_income);
  end if;

  -- The reasons, strongest first.
  if v_ratio >= 2 then v_codes := array_append(v_codes, 'AMOUNT_RATIO'); end if;
  if v_new_device then v_codes := array_append(v_codes, 'NEW_DEVICE'); end if;
  if v_new_benef then v_codes := array_append(v_codes, 'NEW_BENEFICIARY'); end if;
  if v_night then v_codes := array_append(v_codes, 'NIGHT'); end if;
  if v_pct_income >= 40 then v_codes := array_append(v_codes, 'INCOME_SHARE'); end if;
  -- Every alert has at least two reasons, like the seeded ones.
  if cardinality(v_codes) < 2 then v_codes := array_append(v_codes, 'ATYPICAL'); end if;
  if cardinality(v_codes) < 2 then v_codes := array_append(v_codes, 'AMOUNT_RATIO'); end if;

  v_values := jsonb_build_object(
    'cur', v_tx.currency_code,
    'max_out', v_tx.amount,
    'baseline', round(coalesce(v_tx.baseline, v_tx.amount), 2),
    'ratio', coalesce(v_ratio, 1),
    'device', coalesce(v_device, 'dispositivo'),
    'n_benef', 1,
    'benef', v_benef,
    'benef_bank', v_benef_bank,
    'n', 1,
    'first_hhmi', to_char(v_local, 'HH24:MI'),
    'last_hhmi', to_char(v_local, 'HH24:MI'),
    'pct_income', v_pct_income,
    'income', v_tx.declared_income);

  -- The suggested type follows the reasons, as the seeded patterns do.
  v_type := case
    when v_new_device and v_new_benef then 'ATO'
    when v_new_benef then 'PHI'
    when v_tx.type = 'purchase' and v_night then 'CNR'
    when v_tx.type in ('purchase', 'withdrawal') then 'CLO'
    else 'PHI'
  end;

  v_score := least(99, 45 + 9 * cardinality(v_codes)
                       + round(least(coalesce(v_ratio, 1), 10) * 2)::integer
                       + floor(random() * 10)::integer);

  v_summary := case v_type
    when 'ATO' then format('Operación de %s desde un dispositivo nuevo hacia un beneficiario nuevo.',
      seed.fmt_money(v_tx.amount, v_tx.currency_code))
    when 'PHI' then format('Transferencia de %s a un beneficiario nuevo, %s el promedio de 90 días.',
      seed.fmt_money(v_tx.amount, v_tx.currency_code), seed.fmt_x(coalesce(v_ratio, 1)))
    when 'CNR' then format('Compra no presencial de madrugada por %s.',
      seed.fmt_money(v_tx.amount, v_tx.currency_code))
    else format('Operación con tarjeta por %s, %s el promedio de 90 días.',
      seed.fmt_money(v_tx.amount, v_tx.currency_code), seed.fmt_x(coalesce(v_ratio, 1)))
  end;

  -- The alert; trg_ai_alerts_notify creates one notification per analyst.
  insert into public.ai_alerts (customer_id, account_id, score, suggested_type_id, summary,
    model_version)
  select v_tx.customer_id, v_tx.account_id, v_score, ft.id, v_summary, 'ms-fraud-2.4.0'
    from public.fraud_types ft
   where ft.code = v_type
  returning * into v_alert;

  insert into public.ai_alert_transactions (alert_id, transaction_id, is_primary)
  values (v_alert.id, v_tx.id, true);

  -- Weights like the seed: decreasing, jittered, normalized to 1.
  v_codes := v_codes[1:5];
  for i in 1 .. cardinality(v_codes) loop
    v_weights[i] := v_weights[i] * (0.85 + 0.3 * random());
    v_sum := v_sum + v_weights[i];
  end loop;
  for i in 1 .. cardinality(v_codes) loop
    select * into v_reason from seed.reason_text(v_codes[i], v_values);
    insert into public.ai_alert_reasons (alert_id, position, weight, title, evidence, metric)
    values (v_alert.id, i, round((v_weights[i] / v_sum)::numeric, 2), v_reason.title,
            v_reason.evidence, v_reason.metric);
  end loop;

  select count(*) into v_notified from public.notifications n where n.alert_id = v_alert.id;

  return jsonb_build_object(
    'id', v_alert.id,
    'code', v_alert.code,
    'score', v_alert.score,
    'suggested_type', v_type,
    'customer_id', v_tx.customer_id,
    'customer_name', v_tx.customer_name,
    'transaction_id', v_tx.id,
    'summary', v_summary,
    'reasons', cardinality(v_codes),
    'notified_analysts', v_notified,
    'generated_at', v_alert.generated_at);
end;
$$;

-- Only service_role: never an analyst from the app (task F-12 · «no dársela a la app»).
revoke execute on function public.simulate_ai_alert() from public, anon, authenticated;
grant execute on function public.simulate_ai_alert() to service_role;
