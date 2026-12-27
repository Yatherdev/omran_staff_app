-- Expert owns the order the moment he quotes it; unassigned open orders are a
-- shared pool that every expert can see.
--
-- Effect on existing data: none at migration time. No row is changed here.
-- From now on, when an expert inserts the first quote (or quote version) on an
-- order that has no expert yet, the trigger sets requests.assigned_expert_id to
-- that expert. That is the claim.
--
-- Rollback: supabase/rollbacks/20261227065000_expert_pool_and_claim_rollback.sql

create or replace function public.staff_owns_request(p_request_id uuid)
returns boolean
language sql
stable
security definer
set search_path = 'public'
as $fn$
  select exists (
    select 1
      from public.requests r
     where r.id = p_request_id
       and (
         -- مسند لي أنا
         r.assigned_expert_id = auth.uid()
         or r.assigned_staff_id = auth.uid()
         -- أنا اللي اشتغلت عليه
         or exists (select 1 from public.quotes q
                     where q.request_id = r.id and q.created_by = auth.uid())
         or exists (select 1 from public.quote_versions v
                     join public.quotes q2 on q2.id = v.quote_id
                    where q2.request_id = r.id and v.created_by = auth.uid())
         or exists (select 1 from public.order_stages s
                     where s.request_id = r.id and s.created_by = auth.uid())
         or exists (select 1 from public.production_stages ps
                     where ps.request_id = r.id and ps.created_by = auth.uid())
         -- الطلبات الجديدة المشتركة: مفيش خبير عليها، ومحدش من الخبراء عمل عليها عرض، ولسه شغالة
         or (public.has_role('expert')
             and r.assigned_expert_id is null
             and r.status not in ('delivered', 'cancelled')
             and not exists (
                   select 1
                     from public.quotes q3
                     join public.staff_roles sr on sr.staff_id = q3.created_by
                    where q3.request_id = r.id and sr.role = 'expert'))
       )
  );
$fn$;

-- أول عرض بيتعمل على طلب من غير خبير = الخبير ده بقى صاحبه.
-- ومحاولة عرض تاني على طلب بقى لخبير تاني بتترفض برسالة واضحة، مش بتعدّي بالسكوت.
create or replace function public._claim_request_on_quote()
returns trigger
language plpgsql
security definer
set search_path = 'public'
as $fn$
declare
  v_request uuid;
  v_owner   uuid;
  v_actor   uuid := coalesce(new.created_by, auth.uid());
begin
  if tg_table_name = 'quotes' then
    v_request := new.request_id;
  else
    select q.request_id into v_request from public.quotes q where q.id = new.quote_id;
  end if;
  if v_request is null then return new; end if;

  select r.assigned_expert_id into v_owner
    from public.requests r where r.id = v_request for update;

  if v_owner is not null and v_owner <> v_actor then
    if public.has_role('expert') and not public.staff_sees_all_orders() then
      raise exception 'الطلب ده بقى لخبير تاني — مش هينفع تعمل عليه عرض'
        using errcode = 'P0001';
    end if;
    return new;
  end if;

  -- طلب عمل عليه خبير تاني عرض قبل كده (من غير ما يتسجّل عليه خبير) — برضه مش بتاعك.
  if v_owner is null and v_actor is not null
     and public.has_role('expert') and not public.staff_sees_all_orders()
     and exists (
           select 1
             from public.quotes q
             join public.staff_roles sr on sr.staff_id = q.created_by
            where q.request_id = v_request
              and sr.role = 'expert'
              and q.created_by <> v_actor) then
    raise exception 'الطلب ده بقى لخبير تاني — مش هينفع تعمل عليه عرض'
      using errcode = 'P0001';
  end if;

  if v_owner is null and v_actor is not null and public.has_role('expert') then
    update public.requests
       set assigned_expert_id = v_actor,
           updated_at = now()
     where id = v_request and assigned_expert_id is null;
  end if;

  return new;
end;
$fn$;

drop trigger if exists claim_quote_owner on public.quotes;
create trigger claim_quote_owner
  before insert on public.quotes
  for each row execute function public._claim_request_on_quote();

drop trigger if exists claim_quote_version_owner on public.quote_versions;
create trigger claim_quote_version_owner
  before insert on public.quote_versions
  for each row execute function public._claim_request_on_quote();
