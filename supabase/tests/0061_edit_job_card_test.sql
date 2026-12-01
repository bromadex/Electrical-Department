-- Behaviour checks for 0061_edit_job_card. Runs in a transaction and rolls back.
begin;

create function pg_temp.act_as(p_user uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', p_user, 'role', 'authenticated')::text, true);
  execute 'set local role authenticated';
end $$;

create function pg_temp.as_owner() returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims', '', true);
end $$;

create function pg_temp.check(p_ok boolean, p_label text) returns void language plpgsql as $$
begin
  if p_ok is not true then raise exception 'FAILED: %', p_label; end if;
  raise notice 'ok - %', p_label;
end $$;

create function pg_temp.fails(p_sql text, p_code text, p_label text) returns void language plpgsql as $$
begin
  execute p_sql;
  raise exception 'FAILED: % (no error)', p_label;
exception when others then
  if sqlerrm like 'FAILED:%' then raise; end if;
  if p_code <> '' and sqlerrm not like p_code || ':%' then
    raise exception 'FAILED: % (got: %)', p_label, sqlerrm;
  end if;
  raise notice 'ok - %', p_label;
end $$;

insert into public.sites (id, code, name) values ('f6100000-0000-0000-0000-0000000000a1', 'EJC', 'Edit site');
insert into auth.users (id, email, raw_user_meta_data) values
  ('f6100000-0000-0000-0000-000000000001', 'ej-sup@test', '{"full_name":"JK Supervisor"}'),
  ('f6100000-0000-0000-0000-000000000002', 'ej-tech@test', '{"full_name":"JK Tech"}'),
  ('f6100000-0000-0000-0000-000000000003', 'ej-sup2@test', '{"full_name":"JK Other"}');
insert into public.user_roles (user_id, role_id, site_id)
select u.id, r.id, 'f6100000-0000-0000-0000-0000000000a1'::uuid
from (values
  ('f6100000-0000-0000-0000-000000000001'::uuid, 'Supervisor'),
  ('f6100000-0000-0000-0000-000000000002'::uuid, 'Technician')
) as u (id, role)
join public.roles r on r.name = u.role;

select pg_temp.act_as('f6100000-0000-0000-0000-000000000001');
select public.fn_register_job_card('f6100000-0000-0000-0000-0000000000b1', null,
  'f6100000-0000-0000-0000-0000000000a1', null, 'Plant area', null, 'Electrical', null, null, null, null, null, null,
  'Tubing and Wiring', 'Tubing and wiring of ablution facility', 'none', 'P2', null);
select public.fn_edit_job_card('f6100000-0000-0000-0000-0000000000b1', null, 'New ablution block, plant area',
  'Clement', null, null, null, null, null, null, 'Ablution block: conduit tubing and wiring',
  'Supply and install conduit and wiring for the ablution block.', 'none', 'P3', null);
select pg_temp.check((select title = 'Ablution block: conduit tubing and wiring' and priority = 'P3'
    and location = 'New ablution block, plant area' and reporter_name = 'Clement'
    and target_completion_at = received_at + (select make_interval(mins => completion_minutes) from public.priority_levels where code = 'P3')
  from public.job_cards where id = 'f6100000-0000-0000-0000-0000000000b1'),
  'an engineer corrects the title, place and priority; the deadline follows the priority');
select pg_temp.as_owner();
select pg_temp.check((select count(*) >= 1 from public.activity
  where table_name = 'job_cards' and record_id = 'f6100000-0000-0000-0000-0000000000b1' and action = 'update'),
  'the change is in the activity log');
select pg_temp.act_as('f6100000-0000-0000-0000-000000000001');
select pg_temp.fails($$select public.fn_edit_job_card('f6100000-0000-0000-0000-0000000000b1', null, 'x', 'Clement',
  null, null, null, null, null, null, 'ab', 'Supply and install.', 'none', 'P3', null)$$,
  'INVALID', 'the title still needs three characters');

select pg_temp.act_as('f6100000-0000-0000-0000-000000000002');
select pg_temp.fails($$select public.fn_edit_job_card('f6100000-0000-0000-0000-0000000000b1', null, 'Somewhere',
  'Clement', null, null, null, null, null, null, 'A new title', 'Supply and install.', 'none', 'P3', null)$$,
  'NOT_ALLOWED', 'a technician who did not register it cannot change it');

-- P1 makes it critical.
select pg_temp.act_as('f6100000-0000-0000-0000-000000000001');
select public.fn_edit_job_card('f6100000-0000-0000-0000-0000000000b1', null, 'New ablution block, plant area',
  'Clement', null, null, null, null, null, null, 'Ablution block: conduit tubing and wiring',
  'Supply and install conduit and wiring for the ablution block.', 'none', 'P1', null);
select pg_temp.check((select is_critical from public.job_cards where id = 'f6100000-0000-0000-0000-0000000000b1'),
  'raising it to P1 makes it critical');
select pg_temp.as_owner();

rollback;
