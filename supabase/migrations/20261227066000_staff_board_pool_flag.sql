-- Adds one additive field per request row in staff_board(): is_pool.
-- is_pool = true when the row is the shared new-orders pool for experts:
-- no expert assigned, order still open, and no expert has quoted it yet.
-- The app needs it to draw «طابوري» and «طلبات جديدة مشتركة» as two cards.
--
-- Effect on existing data: none. No row is changed, no policy is touched.
-- Rollback: supabase/rollbacks/20261227066000_staff_board_pool_flag_rollback.sql

create or replace function public.staff_pool_request(p_request_id uuid)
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
       and r.assigned_expert_id is null
       and r.status not in ('delivered', 'cancelled')
       and not exists (
             select 1
               from public.quotes q
               join public.staff_roles sr on sr.staff_id = q.created_by
              where q.request_id = r.id and sr.role = 'expert')
  );
$fn$;

revoke all on function public.staff_pool_request(uuid) from public;
grant execute on function public.staff_pool_request(uuid) to authenticated;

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
           r.staff_first_action_at, r.created_at, r.submitted_at,
           public.staff_pool_request(r.id) as is_pool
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
