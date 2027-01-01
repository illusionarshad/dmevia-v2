-- One 30-day, no-card DMEvia trial per account. Trial begins on first authenticated use.
create table if not exists public.dmevia_free_trials (
  user_id uuid primary key references auth.users(id) on delete cascade,
  started_at timestamptz not null default now(),
  ends_at timestamptz not null,
  created_at timestamptz not null default now(),
  constraint dmevia_free_trials_valid_window check (ends_at > started_at)
);

alter table public.dmevia_free_trials enable row level security;
drop policy if exists dmevia_free_trials_select_own on public.dmevia_free_trials;
create policy dmevia_free_trials_select_own
  on public.dmevia_free_trials for select to authenticated
  using (user_id = (select auth.uid()));
revoke insert, update, delete, truncate, references, trigger on public.dmevia_free_trials from anon, authenticated;
grant select on public.dmevia_free_trials to authenticated;

create or replace function public.start_dmevia_free_trial()
returns table(started_at timestamptz, ends_at timestamptz, is_active boolean)
language plpgsql security definer set search_path = pg_catalog, public
as $$
declare v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  if not exists (
    select 1 from public.subscriptions s
    where s.user_id = v_user_id and s.paddle_environment = 'live'
  ) then
    insert into public.dmevia_free_trials(user_id, started_at, ends_at)
    values (v_user_id, now(), now() + interval '30 days')
    on conflict (user_id) do nothing;
  end if;
  return query
    select t.started_at, t.ends_at, (t.ends_at > now())
    from public.dmevia_free_trials t where t.user_id = v_user_id;
end;
$$;
revoke all on function public.start_dmevia_free_trial() from public, anon;
grant execute on function public.start_dmevia_free_trial() to authenticated;

create or replace function public.has_active_dmevia_free_trial()
returns boolean
language sql stable security definer set search_path = pg_catalog, public
as $$
  select exists (
    select 1 from public.dmevia_free_trials t
    where t.user_id = auth.uid() and t.ends_at > now()
  );
$$;
revoke all on function public.has_active_dmevia_free_trial() from public, anon;
grant execute on function public.has_active_dmevia_free_trial() to authenticated;

create or replace function public.has_active_learning_entitlement()
returns boolean
language sql stable security definer set search_path = pg_catalog, public
as $$
  select public.has_active_dmevia_free_trial()
  or exists (
    select 1 from public.subscriptions s
    where s.user_id = auth.uid()
      and s.paddle_environment = 'live'
      and s.plan_name in ('Basic', 'Professional', 'Enterprise')
      and s.subscription_status in ('active', 'trialing', 'past_due')
      and s.current_period_end > now()
  );
$$;

drop policy if exists "Subscribers and admins can view Rule Radar content" on public.rule_radar_content;
create policy "Subscribers and admins can view Rule Radar content"
  on public.rule_radar_content for select to authenticated
  using (
    private.is_dmevia_admin()
    or (
      is_published = true
      and (
        public.has_active_dmevia_free_trial()
        or exists (
          select 1 from public.subscriptions s
          where s.user_id = (select auth.uid())
            and s.paddle_environment = 'live'
            and s.subscription_status = any(array['active','trialing','past_due'])
            and s.current_period_end is not null
            and s.current_period_end > now()
            and case s.plan_name
              when 'Basic' then 1 when 'Professional' then 2 when 'Enterprise' then 3 else 0
            end >= case rule_radar_content.minimum_plan
              when 'Basic' then 1 when 'Professional' then 2 when 'Enterprise' then 3 else 99
            end
        )
      )
    )
  );

comment on table public.dmevia_free_trials is
  'One 30-day, no-card DMEvia platform trial per authenticated account. Trial starts on first authenticated use and cannot be reset by clients.';
