-- simulate_ai_alert (HU-06, HU-16): only service_role runs it, and one call leaves a new
-- pending alert with its transaction, its reasons and one notification per analyst.
--
-- Runs on the seed (supabase db reset) and rolls back.

begin;
create extension if not exists pgtap with schema extensions;
select plan(9);

select has_function('public', 'simulate_ai_alert', array[]::text[],
  'simulate_ai_alert exists');

-- ---------------------------------------------------------------------------------------
-- Not for the app
-- ---------------------------------------------------------------------------------------
select set_config('request.jwt.claims',
  json_build_object(
    'sub', (select id::text from public.analysts where email = 'demo@monedasegura.test'),
    'role', 'authenticated')::text, true);
set local role authenticated;
select throws_ok($$ select public.simulate_ai_alert() $$,
  '42501', null, 'an analyst cannot run it from the app');
reset role;

select ok(not has_function_privilege('anon', 'public.simulate_ai_alert()', 'execute'),
  'anon cannot run it');
select ok(has_function_privilege('service_role', 'public.simulate_ai_alert()', 'execute'),
  'service_role can run it');

-- ---------------------------------------------------------------------------------------
-- One call, as the simulator would make it
-- ---------------------------------------------------------------------------------------
set local role service_role;
select set_config('test.alert', public.simulate_ai_alert() ->> 'id', true);
reset role;

select is(
  (select status from public.ai_alerts where id = current_setting('test.alert')::uuid),
  'pending'::public.alert_status,
  'the new alert is pending');

select is(
  (select count(*)::integer from public.ai_alert_transactions
    where alert_id = current_setting('test.alert')::uuid and is_primary),
  1,
  'it has its main transaction');

select cmp_ok(
  (select count(*)::integer from public.ai_alert_reasons
    where alert_id = current_setting('test.alert')::uuid),
  '>=', 2,
  'it has at least two reasons');

select is(
  (select round(sum(weight), 1) from public.ai_alert_reasons
    where alert_id = current_setting('test.alert')::uuid),
  1.0,
  'its reason weights add up to 1');

select is(
  (select count(*)::integer from public.notifications
    where alert_id = current_setting('test.alert')::uuid),
  (select count(*)::integer from public.analysts),
  'every analyst gets one notification');

select * from finish();
rollback;
