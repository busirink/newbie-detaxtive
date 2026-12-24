-- Newbie DeTAXtive — Server-Side Tax Computation & Game RPCs

-- Recompute computed totals on public.cases & sync Evidence slot 1 amount
create or replace function public.recompute_case_totals(p_case_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_threshold integer;
  v_source_count integer;
  v_total_gross integer;
  v_shared_raw numeric := 0;
  v_other_capped numeric := 0;
  v_total_expense integer;
  v_personal integer;
  v_other integer;
  v_net integer;
  r record;
begin
  select tax_threshold into v_threshold from public.game_settings where id = 1;
  v_threshold := coalesce(v_threshold, 150000);

  select count(*), coalesce(sum(gross_amount), 0)
  into v_source_count, v_total_gross
  from public.case_income_sources
  where case_id = p_case_id;

  for r in
    select * from public.case_income_sources where case_id = p_case_id
  loop
    declare
      v_raw numeric;
    begin
      if r.calc_mode = 'percent' then
        v_raw := (r.gross_amount * coalesce(r.calc_rate, 0)) / 100.0;
      else
        v_raw := coalesce(r.calc_amount, 0);
      end if;

      if r.expense_cap_group = '40_1_2' then
        v_shared_raw := v_shared_raw + v_raw;
      else
        v_other_capped := v_other_capped + least(v_raw, coalesce(r.calc_cap, v_raw));
      end if;
    end;
  end loop;

  v_total_expense := round(least(v_shared_raw, 100000) + v_other_capped)::integer;

  select coalesce(max(deduction_amount) filter (where slot_order = 2), 0),
         coalesce(max(deduction_amount) filter (where slot_order = 3), 0)
  into v_personal, v_other
  from public.evidences
  where case_id = p_case_id;

  v_net := greatest(0, v_total_gross - v_total_expense - v_personal - v_other);

  update public.cases
  set total_gross_income = v_total_gross,
      total_expense_deduction = v_total_expense,
      personal_allowance = v_personal,
      other_deduction = v_other,
      net_income = v_net,
      is_multi_income = (v_source_count > 1),
      is_taxable = (v_net > v_threshold),
      updated_at = now()
  where id = p_case_id;

  -- Keep Card 1 (expense) deduction_amount aligned with computed total
  update public.evidences
  set deduction_amount = v_total_expense
  where case_id = p_case_id and slot_order = 1;
end;
$$;

-- Start game: draws 1 multi-income + 4 single-income active cases,
-- guaranteeing at least 1 taxable and 1 non-taxable case, shuffled.
-- IMPORTANT: never leaks is_taxable / explanations / tax_form.
create or replace function public.start_game(
  p_player_name text,
  p_avatar_key text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_session_id uuid;
  v_case_ids uuid[];
  v_attempt integer := 0;
  v_taxable_count integer;
  v_non_taxable_count integer;
  v_settings jsonb;
  v_cases jsonb;
begin
  if coalesce(trim(p_player_name), '') = '' then
    raise exception 'Player name is required';
  end if;

  loop
    v_attempt := v_attempt + 1;

    with multi_pick as (
      select id from public.cases
      where is_deleted = false and is_multi_income = true
      order by random()
      limit 1
    ),
    single_pick as (
      select id from public.cases
      where is_deleted = false and is_multi_income = false
      order by random()
      limit 4
    ),
    combined as (
      select id from multi_pick
      union all
      select id from single_pick
    )
    select array_agg(id order by random())
    into v_case_ids
    from combined;

    if coalesce(array_length(v_case_ids, 1), 0) < 5 then
      raise exception 'Not enough active cases (need at least 1 multi-income and 4 single-income cases)';
    end if;

    select count(*) filter (where is_taxable = true),
           count(*) filter (where is_taxable = false)
    into v_taxable_count, v_non_taxable_count
    from public.cases
    where id = any(v_case_ids);

    exit when v_taxable_count >= 1 and v_non_taxable_count >= 1;
    exit when v_attempt >= 30;
  end loop;

  if v_taxable_count < 1 or v_non_taxable_count < 1 then
    raise exception 'Case pool must include both taxable and non-taxable cases';
  end if;

  insert into public.game_sessions (player_name, avatar_key, drawn_case_ids)
  values (trim(p_player_name), p_avatar_key, v_case_ids)
  returning id into v_session_id;

  select jsonb_build_object(
    'cheat_sheet_text', gs.cheat_sheet_text,
    'tax_bracket_image_url', gs.tax_bracket_image_url,
    'nit_policy_text', gs.nit_policy_text,
    'reference_text', gs.reference_text,
    'tax_threshold', gs.tax_threshold
  )
  into v_settings
  from public.game_settings gs
  where gs.id = 1;

  select jsonb_agg(
    jsonb_build_object(
      'id', c.id,
      'case_code', c.case_code,
      'client_name', c.client_name,
      'client_age', c.client_age,
      'client_occupation', c.client_occupation,
      'client_avatar_url', c.client_avatar_url,
      'question', c.question,
      'total_gross_income', c.total_gross_income,
      'tax_threshold', (v_settings->>'tax_threshold')::integer,
      'evidences', (
        select coalesce(jsonb_agg(
          jsonb_build_object(
            'slot_order', e.slot_order,
            'category', e.category,
            'title', e.title,
            'description', e.description,
            'image_url', e.image_url,
            'deduction_amount', e.deduction_amount
          ) order by e.slot_order
        ), '[]'::jsonb)
        from public.evidences e
        where e.case_id = c.id
      )
    ) order by ord.idx
  )
  into v_cases
  from unnest(v_case_ids) with ordinality as ord(case_id, idx)
  join public.cases c on c.id = ord.case_id;

  return jsonb_build_object(
    'session_id', v_session_id,
    'settings', v_settings,
    'cases', v_cases
  );
end;
$$;

-- Submit answer for one case, update credibility/time, snapshot review
create or replace function public.submit_answer(
  p_session_id uuid,
  p_case_id uuid,
  p_submitted_taxable boolean, -- null = timeout
  p_time_spent_sec integer
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_session public.game_sessions%rowtype;
  v_case public.cases%rowtype;
  v_settings public.game_settings%rowtype;
  v_clamped_time integer;
  v_is_correct boolean;
  v_review jsonb;
  v_new_cred integer;
  v_new_correct integer;
  v_new_time integer;
begin
  select * into v_session from public.game_sessions where id = p_session_id;
  if not found then
    raise exception 'Session not found';
  end if;

  if not (p_case_id = any(v_session.drawn_case_ids)) then
    raise exception 'Case does not belong to this session';
  end if;

  select * into v_case from public.cases where id = p_case_id;
  select * into v_settings from public.game_settings where id = 1;

  v_clamped_time := least(40, greatest(0, coalesce(p_time_spent_sec, 40)));
  v_is_correct := (p_submitted_taxable is not null and p_submitted_taxable = v_case.is_taxable);

  select jsonb_build_object(
    'case_id', v_case.id,
    'case_code', v_case.case_code,
    'client_occupation', v_case.client_occupation,
    'client_avatar_url', v_case.client_avatar_url,
    'question', v_case.question,
    'total_gross_income', v_case.total_gross_income,
    'total_expense_deduction', v_case.total_expense_deduction,
    'personal_allowance', v_case.personal_allowance,
    'other_deduction', v_case.other_deduction,
    'net_income', v_case.net_income,
    'tax_threshold', v_settings.tax_threshold,
    'is_taxable', v_case.is_taxable,
    'is_multi_income', v_case.is_multi_income,
    'tax_form', v_case.tax_form,
    'income_sources', (
      select coalesce(jsonb_agg(
        jsonb_build_object(
          'income_type', s.income_type,
          'gross_amount', s.gross_amount
        ) order by s.sort_order
      ), '[]'::jsonb)
      from public.case_income_sources s
      where s.case_id = v_case.id
    ),
    'tax_explanation', v_case.tax_explanation,
    'filing_reason', v_case.filing_reason,
    'nit_policy_text', v_settings.nit_policy_text,
    'reference_text', v_settings.reference_text
  ) into v_review;

  insert into public.session_answers (
    session_id, case_id, submitted_taxable, is_correct, time_spent_sec, case_snapshot
  )
  values (
    p_session_id, p_case_id, p_submitted_taxable, v_is_correct, v_clamped_time, v_review
  )
  on conflict (session_id, case_id) do nothing;

  select greatest(0, 100 - (count(*) filter (where is_correct = false) * 20))::smallint,
         count(*) filter (where is_correct = true)::smallint,
         coalesce(sum(time_spent_sec), 0)::integer
  into v_new_cred, v_new_correct, v_new_time
  from public.session_answers
  where session_id = p_session_id;

  update public.game_sessions
  set credibility = v_new_cred,
      correct_count = v_new_correct,
      total_time_sec = v_new_time
  where id = p_session_id;

  return jsonb_build_object(
    'is_correct', v_is_correct,
    'credibility_after', v_new_cred,
    'review', v_review
  );
end;
$$;

-- Report in (idempotent): completes session and triggers TV Realtime update once
create or replace function public.report_in(p_session_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_session public.game_sessions%rowtype;
  v_dept_key text;
  v_dept_label text;
  v_approved boolean;
  v_reviews jsonb;
  v_checklists jsonb;
begin
  select * into v_session from public.game_sessions where id = p_session_id;
  if not found then
    raise exception 'Session not found';
  end if;

  if v_session.credibility >= 100 then
    v_dept_key := 'special'; v_dept_label := 'แผนกสืบสวนคดีพิเศษ'; v_approved := true;
  elsif v_session.credibility >= 80 then
    v_dept_key := 'field'; v_dept_label := 'แผนกปฏิบัติการภาคสนาม'; v_approved := true;
  elsif v_session.credibility >= 60 then
    v_dept_key := 'evidence'; v_dept_label := 'แผนกรวบรวมหลักฐาน'; v_approved := true;
  else
    v_dept_key := 'intern'; v_dept_label := 'แผนกนักสืบภาษีฝึกงาน'; v_approved := false;
  end if;

  -- Idempotent update so double-tap does not re-trigger welcome overlay
  update public.game_sessions
  set department_key = v_dept_key,
      reported_in_at = coalesce(reported_in_at, now())
  where id = p_session_id
    and reported_in_at is null;

  select * into v_session from public.game_sessions where id = p_session_id;

  select coalesce(jsonb_agg(sa.case_snapshot order by ord.idx), '[]'::jsonb)
  into v_reviews
  from unnest(v_session.drawn_case_ids) with ordinality as ord(case_id, idx)
  join public.session_answers sa
    on sa.session_id = p_session_id and sa.case_id = ord.case_id;

  select coalesce(jsonb_agg(
    jsonb_build_object(
      'case_code', c.case_code,
      'group', jsonb_build_object(
        'id', g.id,
        'name', g.name,
        'items', (
          select coalesce(jsonb_agg(
            jsonb_build_object(
              'id', ci.id,
              'step_number', ci.step_number,
              'content', ci.content,
              'sort_order', ci.sort_order
            ) order by ci.step_number, ci.sort_order
          ), '[]'::jsonb)
          from public.checklist_items ci
          where ci.group_id = g.id
        )
      )
    ) order by ord.idx
  ), '[]'::jsonb)
  into v_checklists
  from unnest(v_session.drawn_case_ids) with ordinality as ord(case_id, idx)
  join public.cases c on c.id = ord.case_id
  join public.checklist_groups g on g.id = c.checklist_group_id;

  return jsonb_build_object(
    'department', jsonb_build_object(
      'key', v_dept_key,
      'label', v_dept_label,
      'approved', v_approved
    ),
    'credibility', v_session.credibility,
    'correct_count', v_session.correct_count,
    'total_time_sec', v_session.total_time_sec,
    'reviews', v_reviews,
    'checklists', v_checklists
  );
end;
$$;

-- Admin soft-delete guardrail preserving valid draw pool
create or replace function public.admin_soft_delete_case(p_case_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_active integer;
  v_multi integer;
  v_taxable integer;
  v_non_taxable integer;
begin
  select count(*),
         count(*) filter (where is_multi_income = true),
         count(*) filter (where is_taxable = true),
         count(*) filter (where is_taxable = false)
  into v_active, v_multi, v_taxable, v_non_taxable
  from public.cases
  where is_deleted = false and id <> p_case_id;

  if v_active < 5 then
    raise exception 'Cannot delete: at least 5 active cases must remain';
  end if;
  if v_multi < 1 then
    raise exception 'Cannot delete: at least 1 multi-income case must remain';
  end if;
  if v_taxable < 1 or v_non_taxable < 1 then
    raise exception 'Cannot delete: pool must keep both taxable and non-taxable cases';
  end if;

  update public.cases set is_deleted = true, updated_at = now() where id = p_case_id;
end;
$$;

-- Public read-only TV Display Board
create or replace function public.get_display_board()
returns jsonb
language sql
security definer
set search_path = public
as $$
  with visible as (
    select id, detective_code, player_name, avatar_key, department_key, total_time_sec, reported_in_at
    from public.game_sessions
    where reported_in_at is not null
      and is_visible_on_tv = true
      and is_deleted = false
  )
  select jsonb_build_object(
    'special', jsonb_build_object(
      'total', (select count(*) from visible where department_key = 'special'),
      'players', (
        select coalesce(jsonb_agg(row_to_json(t)), '[]'::jsonb)
        from (
          select * from visible where department_key = 'special'
          order by total_time_sec asc, reported_in_at asc
        ) t
      )
    ),
    'field', jsonb_build_object(
      'total', (select count(*) from visible where department_key = 'field'),
      'players', (
        select coalesce(jsonb_agg(row_to_json(t)), '[]'::jsonb)
        from (
          select * from visible where department_key = 'field'
          order by reported_in_at desc limit 4
        ) t
      )
    ),
    'evidence', jsonb_build_object(
      'total', (select count(*) from visible where department_key = 'evidence'),
      'players', (
        select coalesce(jsonb_agg(row_to_json(t)), '[]'::jsonb)
        from (
          select * from visible where department_key = 'evidence'
          order by reported_in_at desc limit 4
        ) t
      )
    ),
    'intern', jsonb_build_object(
      'total', (select count(*) from visible where department_key = 'intern'),
      'players', (
        select coalesce(jsonb_agg(row_to_json(t)), '[]'::jsonb)
        from (
          select * from visible where department_key = 'intern'
          order by reported_in_at desc limit 4
        ) t
      )
    )
  );
$$;

grant execute on function public.start_game(text, text) to anon, authenticated;
grant execute on function public.submit_answer(uuid, uuid, boolean, integer) to anon, authenticated;
grant execute on function public.report_in(uuid) to anon, authenticated;
grant execute on function public.get_display_board() to anon, authenticated;
grant execute on function public.admin_soft_delete_case(uuid) to authenticated;
grant execute on function public.recompute_case_totals(uuid) to authenticated;
