-- Role scoping: each role sees only its own orders; owner and management see all.
--
-- Effect on existing data: none. No row is inserted, updated or deleted.
-- This migration only adds two helper functions, re-creates staff_board() with a
-- scope filter, and narrows three staff read policies.
--
-- After this: owner and management keep every order. Every other staff role sees
-- only orders that are assigned to it (assigned_expert_id / assigned_staff_id) or
-- that it has already worked on (it created a quote, a quote version, an order
-- stage or a production stage on it). Roles with none of those see an empty queue.
--
-- Rollback: supabase/rollbacks/20261227064000_staff_role_scoping_rollback.sql

create or replace function public.staff_sees_all_orders()
returns boolean
language sql
stable
security definer
set search_path = 'public'
as $fn$
  select public.has_role('owner') or public.has_role('management');
$fn$;

revoke all on function public.staff_sees_all_orders() from public;
grant execute on function public.staff_sees_all_orders() to authenticated;

-- «شغلي أنا» = الطلب مسند لي، أو أنا اللي اشتغلت عليه (عرض/مرحلة إنتاج/مرحلة طلب).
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
         r.assigned_expert_id = auth.uid()
         or r.assigned_staff_id = auth.uid()
         or exists (select 1 from public.quotes q
                     where q.request_id = r.id and q.created_by = auth.uid())
         or exists (select 1 from public.quote_versions v
                     join public.quotes q2 on q2.id = v.quote_id
                    where q2.request_id = r.id and v.created_by = auth.uid())
         or exists (select 1 from public.order_stages s
                     where s.request_id = r.id and s.created_by = auth.uid())
         or exists (select 1 from public.production_stages ps
                     where ps.request_id = r.id and ps.created_by = auth.uid())
       )
  );
$fn$;

revoke all on function public.staff_owns_request(uuid) from public;
grant execute on function public.staff_owns_request(uuid) to authenticated;
CREATE OR REPLACE FUNCTION public.staff_board()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_out jsonb;
begin
  if not public.staff_reads_orders() then raise exception 'forbidden'; end if;

  with base as (
    select r.id, r.order_number, r.status, r.category_id, r.customer_id,
           r.size_mode, r.width_cm, r.depth_cm, r.height_cm, r.area_text,
           r.staff_first_action_at, r.created_at, r.submitted_at
      from public.requests r
     where not r.draft
       and (public.staff_sees_all_orders() or public.staff_owns_request(r.id))
     order by r.created_at desc
     limit 300
  ),
  qte as (
    select q.id, q.request_id, q.current_version_id
      from public.quotes q
     where q.request_id in (select id from base)
  ),
  qver as (
    select v.id, v.quote_id, v.status, v.total
      from public.quote_versions v
     where v.quote_id in (select id from qte)
  ),
  prof as (
    select p.id, p.full_name, p.area
      from public.profiles p
     where p.id in (select customer_id from base where customer_id is not null)
  ),
  cat as (
    select c.id, c.name_ar
      from public.categories c
  ),
  pay as (
    select op.request_id, op.amount_egp, op.state
      from public.order_payments op
     where op.request_id in (select id from base)
  ),
  con as (
    select oc.request_id, max(oc.delivery_date) as delivery_date,
           sum(oc.total_egp) as total_egp, sum(oc.deposit_egp) as deposit_egp
      from public.order_contracts oc
     where oc.request_id in (select id from base)
     group by oc.request_id
  ),
  conv as (
    select cv.id, cv.request_id
      from public.conversations cv
     where cv.type = 'request'
       and cv.request_id in (select id from base)
  ),
  stg as (
    select os.request_id, os.stage_key, os.created_at
      from public.order_stages os
     where os.request_id in (select id from base)
  ),
  sdef as (
    select psd.key, psd.name_ar, psd.position
      from public.production_stage_defs psd
  ),
  msg as (
    select m.conversation_id, m.body, m.created_at
      from public.messages m
     where public.staff_can_chat()
       and m.conversation_id in (select id from conv)
     order by m.created_at desc
     limit 600
  )
  select jsonb_build_object(
    'requests', (select coalesce(jsonb_agg(to_jsonb(b) order by b.created_at desc), '[]'::jsonb) from base b),
    'quotes', (select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) from qte x),
    'quote_versions', (select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) from qver x),
    'profiles', (select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) from prof x),
    'categories', (select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) from cat x),
    'payments', (select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) from pay x),
    'contracts', (select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) from con x),
    'conversations', (select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) from conv x),
    'stages', (select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc), '[]'::jsonb) from stg x),
    'stage_defs', (select coalesce(jsonb_agg(to_jsonb(x) order by x.position), '[]'::jsonb) from sdef x),
    'messages', (select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc), '[]'::jsonb) from msg x)
  )
  into v_out;

  return v_out;
end;
$function$;

-- المعاينات وإثباتات الدفع والمدفوعات: نفس القاعدة على مستوى RLS.
drop policy if exists bookings_staff on public.bookings;
create policy bookings_staff on public.bookings
  for all to authenticated
  using (
    public.is_staff()
    and (public.staff_sees_all_orders()
         or bookings.request_id is null
         or public.staff_owns_request(bookings.request_id))
  )
  with check (
    public.is_staff()
    and (public.staff_sees_all_orders()
         or bookings.request_id is null
         or public.staff_owns_request(bookings.request_id))
  );

drop policy if exists order_payments_select_staff on public.order_payments;
create policy order_payments_select_staff on public.order_payments
  for select to authenticated
  using (
    public.is_staff()
    and (public.staff_sees_all_orders()
         or public.staff_owns_request(order_payments.request_id))
  );

drop policy if exists payment_proofs_select_staff on public.payment_proofs;
create policy payment_proofs_select_staff on public.payment_proofs
  for select to authenticated
  using (
    public.is_staff()
    and (
      public.staff_sees_all_orders()
      or exists (
        select 1 from public.order_payments p
         where p.id = payment_proofs.payment_id
           and public.staff_owns_request(p.request_id)
      )
    )
  );
