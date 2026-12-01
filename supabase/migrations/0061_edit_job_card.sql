-- 0061_edit_job_card: correct a job card's details after registration
-- (API.md section 5d): what and where, who asked, the equipment, the
-- category, impact, priority and requested completion. Changes go to the
-- activity log like any other change to a job card (trigger
-- job_cards_activity). The site and the number do not change.
--
-- Who: an engineer (jc.assess at the site) while the job card is open, or
-- whoever registered it until someone is assigned.
-- A new priority resets the response and completion targets from the
-- time received; raising it to P1 makes the job card critical and alerts
-- as for a new P1.

create function public.fn_edit_job_card(
  p_job uuid,
  p_area uuid,
  p_location text,
  p_reporter_name text,
  p_department uuid,
  p_asset uuid,
  p_equipment_name text,
  p_equipment_asset_no text,
  p_equipment_location text,
  p_category uuid,
  p_title text,
  p_description text,
  p_impact text,
  p_priority text,
  p_requested_completion_at timestamptz
)
returns public.job_cards
language plpgsql
security definer
set search_path = ''
as $$
declare
  v public.job_cards;
  a public.assets;
  pl public.priority_levels;
  v_title text := nullif(trim(coalesce(p_title, '')), '');
  v_description text := nullif(trim(coalesce(p_description, '')), '');
  v_location text := nullif(trim(coalesce(p_location, '')), '');
  v_reporter text := nullif(trim(coalesce(p_reporter_name, '')), '');
  v_was_critical boolean;
begin
  select * into v from public.job_cards where id = p_job and not is_archived for update;
  if not found or not public._can('jc.view', v.site_id) then
    raise exception 'NOT_FOUND: Job card not found';
  end if;
  if v.status in ('closed', 'cancelled') then
    raise exception 'INVALID: % is %; reopen it to change it', v.number, v.status;
  end if;
  if not (public._can('jc.assess', v.site_id)
          or (v.registered_by = auth.uid() and v.responsible_id is null)) then
    raise exception 'NOT_ALLOWED: Only an engineer, or who registered it before it is assigned, can change a job card';
  end if;
  if v_title is null or length(v_title) not between 3 and 120 then
    raise exception 'INVALID: The title needs 3 to 120 characters';
  end if;
  if v_description is null or length(v_description) not between 5 and 4000 then
    raise exception 'INVALID: The description needs 5 to 4000 characters';
  end if;
  if v_reporter is null or length(v_reporter) not between 2 and 120 then
    raise exception 'INVALID: Give the name of the person who asked for it';
  end if;
  if p_impact is null or p_impact not in ('none', 'minor', 'reduced_output', 'production_stopped', 'safety_hazard') then
    raise exception 'INVALID: Choose the operational impact';
  end if;
  select * into pl from public.priority_levels where code = p_priority;
  if not found then
    raise exception 'INVALID: Choose a priority from P1 to P4';
  end if;
  perform public._jc_check_place(v.site_id, p_area, v_location, p_asset);
  if p_asset is not null then
    select * into a from public.assets where id = p_asset;
  end if;

  v_was_critical := v.is_critical;
  update public.job_cards set
    area_id = p_area,
    location = v_location,
    reporter_name = v_reporter,
    requesting_department_id = p_department,
    asset_id = p_asset,
    equipment_name = coalesce(nullif(trim(coalesce(p_equipment_name, '')), ''), a.name),
    equipment_asset_no = coalesce(nullif(trim(coalesce(p_equipment_asset_no, '')), ''), a.asset_no),
    equipment_location = coalesce(nullif(trim(coalesce(p_equipment_location, '')), ''), a.location),
    category_id = p_category,
    title = v_title,
    description = v_description,
    operational_impact = p_impact,
    requested_completion_at = p_requested_completion_at,
    priority = pl.code,
    target_response_at = case when pl.code = v.priority then v.target_response_at
      else v.received_at + make_interval(mins => pl.response_minutes) end,
    target_completion_at = case when pl.code = v.priority then v.target_completion_at
      else v.received_at + make_interval(mins => pl.completion_minutes) end,
    is_critical = v.is_critical or pl.code = 'P1',
    critical_reason = case when not v.is_critical and pl.code = 'P1' then 'P1 emergency' else v.critical_reason end,
    escalated_by = case when not v.is_critical and pl.code = 'P1' then auth.uid() else v.escalated_by end,
    escalated_at = case when not v.is_critical and pl.code = 'P1' then now() else v.escalated_at end
  where id = v.id
  returning * into v;

  if v.is_critical and not v_was_critical then
    perform public._jc_notify_critical(v);
  end if;
  return v;
end;
$$;

revoke execute on function public.fn_edit_job_card(
  uuid, uuid, text, text, uuid, uuid, text, text, text, uuid, text, text, text, text, timestamptz
) from public, anon;
grant execute on function public.fn_edit_job_card(
  uuid, uuid, text, text, uuid, uuid, text, text, text, uuid, text, text, text, text, timestamptz
) to authenticated;

insert into public.schema_migrations (filename) values ('0061_edit_job_card.sql')
on conflict do nothing;
