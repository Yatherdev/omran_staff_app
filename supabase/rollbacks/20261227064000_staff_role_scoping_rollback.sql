-- Rollback of 20261227064000_staff_role_scoping.sql
-- Restores staff_board() without the role filter, restores the three staff read
-- policies to is_staff() only, and drops the two helper functions.
-- Effect on existing data: none.

drop policy if exists bookings_staff on public.bookings;
create policy bookings_staff on public.bookings
  for all to authenticated using (public.is_staff()) with check (public.is_staff());

drop policy if exists order_payments_select_staff on public.order_payments;
create policy order_payments_select_staff on public.order_payments
  for select to authenticated using (public.is_staff());

drop policy if exists payment_proofs_select_staff on public.payment_proofs;
create policy payment_proofs_select_staff on public.payment_proofs
  for select to authenticated using (public.is_staff());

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

drop function if exists public.staff_owns_request(uuid);
drop function if exists public.staff_sees_all_orders();
