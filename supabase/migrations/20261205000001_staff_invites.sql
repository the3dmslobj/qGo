-- Invite codes managed in the app.
--
-- Staff list, create and turn off invite codes for their OWN stall from the
-- Capacity screen. The staff_invites table stays locked (no policies, no
-- grants): these functions are the only way in, and each one checks the
-- caller is staff and only touches that staff member's stall.
--
-- create_stall_invite_as_admin() is for the dashboard's SQL Editor, to give
-- the very first staff member of a new stall a code. App users can't run it.

-- Codes: 10 characters, A-Z and 2-9 without the look-alikes I, O, 0 and 1
-- (the staff_invites check constraint). Spaces and dashes are ignored and
-- letters are upper-cased, so "ndlb-ar24 68" becomes "NDLBAR2468".
create or replace function public.normalize_invite_code(p_code text)
returns text language sql immutable set search_path = '' as $$
  select upper(regexp_replace(coalesce(p_code, ''), '[[:space:]-]', '', 'g'))
$$;

-- join_stall used upper(trim()); use the same normalising so a code typed
-- with a space or dash in the middle still works.
create or replace function public.join_stall(p_code text)
returns public.profiles
language plpgsql security definer set search_path = '' as $$
declare
  v_uid uuid := auth.uid();
  v_stall uuid;
  v_profile public.profiles;
begin
  if v_uid is null then
    raise exception 'not_authenticated';
  end if;

  select stall_id into v_stall
  from public.staff_invites
  where code = public.normalize_invite_code(p_code) and not revoked;

  if v_stall is null then
    raise exception 'invalid_invite';
  end if;

  update public.profiles
     set role = 'staff', stall_id = v_stall
   where id = v_uid
  returning * into v_profile;

  return v_profile;
end $$;

-- Shared by the staff and admin functions: validates (or generates) a code
-- and stores it for p_stall.
create or replace function public._add_stall_invite(p_stall uuid, p_code text)
returns text
language plpgsql security definer set search_path = '' as $$
declare
  v_code text;
begin
  if (select count(*) from public.staff_invites
       where stall_id = p_stall and not revoked) >= 20 then
    raise exception 'too_many_invites';
  end if;

  if nullif(public.normalize_invite_code(p_code), '') is null then
    loop
      v_code := public.generate_invite_code();
      exit when not exists (select 1 from public.staff_invites where code = v_code);
    end loop;
  else
    v_code := public.normalize_invite_code(p_code);
    if v_code !~ '^[A-HJ-NP-Z2-9]{10}$' then
      raise exception 'invalid_invite_format';
    end if;
    -- Codes are global: a code used by any stall, even turned off, can't be
    -- reused, so an old code never starts working for a different stall.
    if exists (select 1 from public.staff_invites where code = v_code) then
      raise exception 'invite_taken';
    end if;
  end if;

  insert into public.staff_invites (code, stall_id) values (v_code, p_stall);
  return v_code;
exception
  when unique_violation then
    raise exception 'invite_taken';
end $$;

-- Active codes for the caller's stall, newest first.
create or replace function public.list_stall_invites()
returns table (code text, created_at timestamptz)
language plpgsql stable security definer set search_path = '' as $$
declare
  v_stall uuid := public.my_stall_id();
begin
  if v_stall is null then
    raise exception 'not_staff';
  end if;
  return query
    select i.code, i.created_at
      from public.staff_invites i
     where i.stall_id = v_stall and not i.revoked
     order by i.created_at desc, i.code;
end $$;

-- A new code for the caller's stall: p_code if given (checked), otherwise a
-- random one. Returns the stored code.
create or replace function public.create_stall_invite(p_code text default null)
returns text
language plpgsql security definer set search_path = '' as $$
declare
  v_stall uuid := public.my_stall_id();
begin
  if auth.uid() is null then
    raise exception 'not_authenticated';
  end if;
  if v_stall is null then
    raise exception 'not_staff';
  end if;
  return public._add_stall_invite(v_stall, p_code);
end $$;

-- Turns off one of the caller's stall's codes. People who already joined
-- with it stay staff.
create or replace function public.revoke_stall_invite(p_code text)
returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_stall uuid := public.my_stall_id();
begin
  if v_stall is null then
    raise exception 'not_staff';
  end if;
  update public.staff_invites
     set revoked = true
   where code = public.normalize_invite_code(p_code)
     and stall_id = v_stall
     and not revoked;
  if not found then
    raise exception 'invite_not_found';
  end if;
end $$;

-- Dashboard only: a code for any stall by name, e.g.
--   select create_stall_invite_as_admin('Noodle Bar');
--   select create_stall_invite_as_admin('Noodle Bar', 'NDLBAR2468');
create or replace function public.create_stall_invite_as_admin(
  p_stall_name text,
  p_code text default null
) returns text
language plpgsql security definer set search_path = '' as $$
declare
  v_stall uuid;
begin
  select id into v_stall from public.stalls
   where lower(name) = lower(trim(p_stall_name));
  if v_stall is null then
    raise exception 'stall_not_found';
  end if;
  return public._add_stall_invite(v_stall, p_code);
end $$;

revoke all on function public.normalize_invite_code(text) from public, anon;
revoke all on function public._add_stall_invite(uuid, text) from public, anon, authenticated;
revoke all on function public.list_stall_invites() from public, anon;
revoke all on function public.create_stall_invite(text) from public, anon;
revoke all on function public.revoke_stall_invite(text) from public, anon;
revoke all on function public.create_stall_invite_as_admin(text, text) from public, anon, authenticated;
grant execute on function public.list_stall_invites() to authenticated;
grant execute on function public.create_stall_invite(text) to authenticated;
grant execute on function public.revoke_stall_invite(text) to authenticated;
grant execute on function public.normalize_invite_code(text) to authenticated;
