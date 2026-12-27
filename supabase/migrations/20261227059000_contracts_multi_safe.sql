-- تحضير: الدوال بقت تقرا أكتر من عقد للطلب من غير ما تفشل.
--
-- عقد لكل وحدة (قرار المالك) معناه إن الطلب ممكن يبقى فيه أكتر من صف في
-- `order_contracts`. الدوال دي كانت بتاخد صف واحد بـ`select * into` أو
-- scalar subquery، وأول ما يرجع صفين بترمي error.
--
-- اللي بيتغير:
--  * الإجماليات بقت مجموع عقود الطلب: إيصال الدفع، إقفال الطلب، لوحة
--    الموظف، المالية، مدة/موعد التسليم في المراحل.
--  * الضمان: أعلى قيمة بين عقود الطلب.
--  * رحلة الطلب: أول عقد بترتيب ثابت (بدل ما تفشل).
--  * `get_order_contract` و`sign_contract` بيقبلوا `p_contract_id` اختياري،
--    وبيرفضوا التوقيع برسالة `multiple_contracts` لو الطلب فيه أكتر من عقد
--    والعقد ماتحددش.
--
-- الأثر على البيانات القديمة: مفيش صف بيتعدل. الطلبات اللي ليها عقد واحد
-- سلوكها زي ما هو بالحرف.
--
-- الرجوع: إعادة تعريف الدوال بالنسخ السابقة.

-- لازم نعيد الإنشاء عشان نضيف باراميتر اختياري (overload بيبقى ملخبط).
drop function if exists public.get_order_contract(uuid);
drop function if exists public.sign_contract(uuid, text, text);

CREATE OR REPLACE FUNCTION public.get_order_journey(p_request_id uuid)
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v public.requests;
  v_offer public.quote_versions;
  v_contract public.order_contracts;
  v_items jsonb;
  v_deposit numeric;
  v_total numeric;
  v_paid numeric := 0;
  v_last_update timestamptz;
  v_steps jsonb;
begin
  v := public._assert_owns_request(p_request_id);
  v_offer := public._latest_offer(p_request_id);

  if v_offer.id is not null then
    v_total := v_offer.total;
    select coalesce(jsonb_agg(qi.title order by qi.sort), '[]'::jsonb)
      into v_items
    from public.quote_items qi where qi.version_id = v_offer.id;
    select coalesce(sum(amount_egp) filter (where state = 'paid'), 0)
      into v_paid from public.order_payments where request_id = p_request_id;
    select amount_egp into v_deposit from public.order_payments
      where request_id = p_request_id and kind = 'deposit';
  end if;

  -- عقد لكل وحدة: بناخد أول عقد بترتيب ثابت عشان الاستعلام مايفشلش
  -- لما يبقى في أكتر من عقد. الإجماليات بتتجمع في الدوال التانية.
  select * into v_contract from public.order_contracts
    where request_id = p_request_id
    order by issued_at nulls last, id
    limit 1;

  select greatest(
    coalesce((select max(reviewed_at) from public.order_reviews
              where request_id = p_request_id), '-infinity'::timestamptz),
    coalesce((select max(created_at) from public.order_stages
              where request_id = p_request_id), '-infinity'::timestamptz),
    coalesce(v.updated_at, '-infinity'::timestamptz)
  ) into v_last_update;

  -- الخطوات الست بترتيبها، والتاريخ بتاع كل واحدة من حدثها:
  -- received=submitted_at، review=آخر مراجعة، quote=تاريخ العرض الحالي،
  -- contract=signed_at، payment=أول دفعة اتدفعت، production=آخر مرحلة.
  v_steps := jsonb_build_array(
    jsonb_build_object('key', 'received', 'date', v.submitted_at),
    jsonb_build_object('key', 'review', 'date',
      (select max(reviewed_at) from public.order_reviews
       where request_id = p_request_id)),
    jsonb_build_object('key', 'quote', 'date',
      case when v_offer.id is null then null else v_offer.created_at end,
      'offer_id', v_offer.id),
    jsonb_build_object('key', 'contract', 'date',
      case when v_contract.id is null then null else v_contract.signed_at end),
    jsonb_build_object('key', 'payment', 'date',
      (select min(paid_at) from public.order_payments
       where request_id = p_request_id and state = 'paid')),
    jsonb_build_object('key', 'production', 'date',
      (select max(happened_on)::timestamptz from public.order_stages
       where request_id = p_request_id))
  );

  return json_build_object(
    'request_id', v.id,
    'order_number', v.order_number,
    'status', v.status::text,
    'title', coalesce(v.notes, ''),
    'steps', v_steps,
    'has_quote', v_offer.id is not null,
    'offer_id', v_offer.id,
    'items', coalesce(v_items, '[]'::jsonb),
    'cost', json_build_object(
      'total_egp', coalesce(v_total, 0),
      'paid_egp', v_paid,
      'remaining_egp', greatest(0, coalesce(v_total, 0) - v_paid),
      'paid_percent', case when coalesce(v_total, 0) > 0
        then round(v_paid / v_total * 100) else 0 end,
      'offer_no', v_offer.id
    ),
    'delivery', json_build_object(
      'expected_date', case when v_contract.id is null then null
        else v_contract.delivery_date end,
      'lead_days', case when v_contract.id is null then null
        else v_contract.lead_days end,
      'warranty', case when v_contract.id is null then null
        else v_contract.warranty_months || ' شهر' end
    ),
    'contract_signed', v_contract.signed_at is not null,
    'last_update', v_last_update
  );
end $function$;
CREATE OR REPLACE FUNCTION public.get_order_stages(p_request_id uuid)
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v public.requests;
  v_defs jsonb;
  v_records jsonb;
  v_current text;
  v_idx int;
  v_count int;
  v_done int;
  v_lead int;
  v_delivery date;
  v_engineer text;
  v_hours text;
  v_staff boolean;
  v_hidden text[] := '{}';
begin
  v := public._assert_owns_request(p_request_id);
  v_staff := public.is_staff();
  if not v_staff then
    v_hidden := array['in_workshop', 'assembly'];
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
      'key', d.key, 'position', d.position) order by d.position), '[]'::jsonb)
    into v_defs
    from public.production_stage_defs d
   where d.key <> all (v_hidden);

  select count(*) into v_count
    from public.production_stage_defs d
   where d.key <> all (v_hidden);

  if v_staff then
    select d.position into v_idx
      from public.order_stages s
      join public.production_stage_defs d on d.key = s.stage_key
     where s.request_id = p_request_id
     order by d.position desc limit 1;
    select coalesce(max(d.position), 0) into v_done
      from public.order_stages s
      join public.production_stage_defs d on d.key = s.stage_key
     where s.request_id = p_request_id;
  else
    -- للعميل العدّادات بتتحسب على المراحل الظاهرة بس.
    select count(*) into v_done
      from public.order_stages s
     where s.request_id = p_request_id
       and s.stage_key <> all (v_hidden);
    select count(*) into v_idx
      from public.production_stage_defs d
     where d.key <> all (v_hidden)
       and d.position <= coalesce((
         select max(dd.position)
           from public.order_stages s
           join public.production_stage_defs dd on dd.key = s.stage_key
          where s.request_id = p_request_id
            and s.stage_key <> all (v_hidden)), 0);
  end if;

  v_current := null;
  select s.stage_key into v_current
    from public.order_stages s
   where s.request_id = p_request_id
     and s.stage_key <> all (v_hidden)
   order by (select d.position from public.production_stage_defs d
             where d.key = s.stage_key) desc limit 1;

  select coalesce(jsonb_agg(jsonb_build_object(
      'stage_key', s.stage_key, 'happened_on', s.happened_on,
      'expected_on', s.expected_on, 'delay_reason', s.delay_reason,
      'note', s.note_ar,
      'photos', coalesce((
        select jsonb_agg(jsonb_build_object(
          'id', ph.id, 'path', ph.storage_path, 'position', ph.position
        ) order by ph.position)
        from public.order_stage_photos ph where ph.stage_id = s.id
      ), '[]'::jsonb)
    ) order by (select d.position from public.production_stage_defs d
                where d.key = s.stage_key) desc), '[]'::jsonb)
    into v_records
    from public.order_stages s
   where s.request_id = p_request_id
     and s.stage_key <> all (v_hidden);

  select coalesce(max(c.lead_days), 0), max(c.delivery_date)
    into v_lead, v_delivery
    from public.order_contracts c where c.request_id = p_request_id;

  select coalesce(p.full_name, '') into v_engineer
    from public.profiles p where p.id = v.assigned_staff_id;

  v_hours := public._config_text('quote_turnaround_hours');

  return json_build_object(
    'order_number', v.order_number,
    'defs', v_defs,
    'records', v_records,
    'current_key', v_current,
    'current_index', coalesce(v_idx, 0),
    'stage_count', v_count,
    'progress_percent', case when v_count > 0
      then round(v_done::numeric / v_count * 100) else 0 end,
    'elapsed_days', case when v_delivery is not null
      then greatest(0, (current_date - (v_delivery - v_lead))::int) else 0 end,
    'lead_days', v_lead,
    'delivery_date', v_delivery,
    'next_key', null,
    'next_date', null,
    'engineer_name', v_engineer,
    'engineer_hours', v_hours
  );
end $function$;
CREATE OR REPLACE FUNCTION public.get_payment_receipt(p_payment_id uuid)
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_pay public.order_payments;
  v_rec public.payment_receipts;
  v_req public.requests;
  v_prof public.profiles;
  v_total numeric := 0;
  v_paid numeric := 0;
  v_cutoff timestamptz;
begin
  if v_uid is null then raise exception 'not_signed_in'; end if;

  select * into v_pay from public.order_payments where id = p_payment_id;
  if not found then raise exception 'not_found'; end if;

  select * into v_req from public.requests where id = v_pay.request_id;
  if v_req.customer_id <> v_uid and not public.is_staff() then
    raise exception 'not_owner';
  end if;

  select * into v_rec from public.payment_receipts where payment_id = p_payment_id;
  if not found then raise exception 'receipt_not_issued'; end if;

  select * into v_prof from public.profiles where id = v_req.customer_id;

  select coalesce(sum(c.total_egp), 0) into v_total
    from public.order_contracts c where c.request_id = v_req.id;
  if v_total = 0 then
    select coalesce(sum(v.total), 0) into v_total
      from public.quotes q
      join public.quote_versions v on v.id = q.current_version_id
     where q.request_id = v_req.id;
  end if;

  v_cutoff := coalesce(v_rec.paid_at, v_rec.issued_at, now());

  select coalesce(sum(amount_egp) filter (
           where state = 'paid'
             and coalesce(paid_at, created_at) <= v_cutoff), 0)
    into v_paid
    from public.order_payments where request_id = v_req.id;

  return jsonb_build_object(
    'receipt_no', v_rec.receipt_no,
    'issued_at', v_rec.issued_at,
    'paid_at', v_rec.paid_at,
    'amount_egp', v_rec.amount_egp,
    'method', v_rec.method,
    'kind', v_pay.kind,
    'order_number', coalesce(v_req.order_number, ''),
    'customer_name', coalesce(v_prof.full_name, ''),
    'customer_phone', coalesce(v_prof.phone, ''),
    'order_total_egp', v_total,
    'order_paid_egp', v_paid,
    'order_remaining_egp', greatest(v_total - v_paid, 0),
    'company', jsonb_build_object(
      'name', coalesce(nullif(public._config_text('workshop_name_ar'), ''),
                      'عمران للأثاث والتصنيع'),
      'address', coalesce(public._config_text('payment_workshop_address_ar'), ''),
      'phone', coalesce(public._config_text('payment_support_whatsapp'), '')
    )
  );
end $function$;
CREATE OR REPLACE FUNCTION public.staff_close_order(p_request_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_req public.requests;
  v_total numeric := 0;
  v_paid numeric := 0;
  v_balance numeric := 0;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  if not public.has_permission('close_order') then
    raise exception 'forbidden_permission';
  end if;

  select * into v_req from public.requests where id = p_request_id;
  if not found then raise exception 'not_found'; end if;
  if v_req.status = 'closed' then raise exception 'already_closed'; end if;
  if v_req.status <> 'delivered' then raise exception 'not_delivered'; end if;

  -- الإجمالي: العقد لو موجود (هو الملزم)، وإلا العرض المعتمد.
  select coalesce(
           (select sum(oc.total_egp)::numeric from public.order_contracts oc
             where oc.request_id = p_request_id),
           (select qv.total
              from public.quotes q
              join public.quote_versions qv on qv.id = q.current_version_id
             where q.request_id = p_request_id),
           0
         )
    into v_total;

  -- المدفوع من الدفعات الحقيقية (order_payments)، مش من جدول اتشال.
  select coalesce(sum(op.amount_egp), 0)
    into v_paid
    from public.order_payments op
   where op.request_id = p_request_id
     and op.state = 'paid';

  v_balance := v_total - v_paid;
  if v_balance > 0.5 then raise exception 'balance_open'; end if;

  if exists (
    select 1 from public.complaints c
     where c.customer_id = v_req.customer_id
       and c.status in ('open', 'in_progress')
       and (
         -- الشكوى بقت مربوطة بالطلب نفسه. الفحص القديم كان على رقم الطلب
         -- بس، فشكوى متسجلة بـrequest_id من غير رقم طلب كانت بتفلت.
         c.request_id = v_req.id
         or c.order_number = v_req.order_number
         or (v_req.order_number is null and c.order_number is null)
       )
  ) then
    raise exception 'complaint_open';
  end if;

  perform public._transition_request_status(
    p_request_id, 'closed', 'إغلاق الطلب بعد التسليم');
end;
$function$;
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
CREATE OR REPLACE FUNCTION public._warranty_months_for(p_request_id uuid)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select coalesce(
    (select nullif(r.warranty_months, 0) from public.requests r
      where r.id = p_request_id),
    (select max(nullif(oc.warranty_months, 0)) from public.order_contracts oc
      where oc.request_id = p_request_id),
    nullif(public._config_text('contract_warranty_months'), '')::int,
    12
  );
$function$;
CREATE OR REPLACE FUNCTION public.guard_order_warranty()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_months integer;
begin
  v_months := coalesce(
    new.months,
    (select r.warranty_months from public.requests r where r.id = new.request_id),
    (select max(oc.warranty_months) from public.order_contracts oc
      where oc.request_id = new.request_id)
  );
  if v_months is null then
    raise exception 'warranty_months_required' using errcode = '22023';
  end if;
  if v_months < 6 or v_months > 60 then
    raise exception 'warranty_months_out_of_range' using errcode = '22023';
  end if;

  new.months := v_months;
  new.starts_on := coalesce(new.starts_on, current_date);
  -- ends_on محسوب دايمًا من starts_on + months: مفيش صف بيتخزّن بتاريخ نهاية
  -- مش مطابق لمدته.
  new.ends_on := (new.starts_on + make_interval(months => v_months))::date;

  new.title_ar := coalesce(
    nullif(btrim(coalesce(new.title_ar, '')), ''),
    (select nullif(btrim(c.name_ar), '')
       from public.request_rooms rr
       join public.categories c on c.id = rr.category_id
      where rr.id = new.room_id),
    'وحدة'
  );

  new.customer_id := coalesce(
    new.customer_id,
    (select r.customer_id from public.requests r where r.id = new.request_id)
  );

  return new;
end;
$function$;
CREATE OR REPLACE FUNCTION public.get_my_finance()
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_rows jsonb;
  v_payments jsonb;
  v_contracted numeric := 0;
  v_paid numeric := 0;
  v_due numeric := 0;
  v_due_count int := 0;
begin
  if v_uid is null then
    raise exception 'not_signed_in';
  end if;

  select coalesce(jsonb_agg(row_json order by sort_key desc), '[]'::jsonb)
    into v_rows
    from (
      select jsonb_build_object(
               'request_id', r.id,
               'order_number', coalesce(r.order_number, ''),
               'status', r.status::text,
               'title_ar', coalesce(cat.name_ar, 'طلب'),
               'rooms_count', coalesce(rm.n, 0),
               'total_egp', coalesce(t.total_egp, 0),
               'paid_egp', coalesce(pay.paid_egp, 0),
               'remaining_egp',
                 greatest(coalesce(t.total_egp, 0) - coalesce(pay.paid_egp, 0), 0),
               'due_now_egp', coalesce(pay.due_egp, 0),
               'due_now_count', coalesce(pay.due_n, 0),
               'next_due_kind', pay.next_kind
             ) as row_json,
             r.updated_at as sort_key
        from public.requests r
        left join public.categories cat on cat.id = r.category_id
        left join (
          select rr2.id as request_id,
                 coalesce(ct.total_egp, qt.total_egp, 0) as total_egp
            from public.requests rr2
            left join (select request_id, sum(total_egp) as total_egp
                         from public.order_contracts group by request_id) ct
              on ct.request_id = rr2.id
            left join (
              select qq.request_id, sum(coalesce(v.total, 0)) as total_egp
                from public.quotes qq
                join public.quote_versions v on v.id = qq.current_version_id
               where v.status in ('sent', 'accepted')
               group by qq.request_id
            ) qt on qt.request_id = rr2.id
        ) t on t.request_id = r.id
        left join (
          select rr2.request_id, count(*) as n
            from public.request_rooms rr2 group by rr2.request_id
        ) rm on rm.request_id = r.id
        left join (
          select op.request_id,
                 coalesce(sum(op.amount_egp) filter (where op.state = 'paid'), 0)
                   as paid_egp,
                 coalesce(sum(op.amount_egp) filter (
                   where op.state = 'due'
                     and public.payment_stage_reached(
                           op.kind, rr.status::text)), 0) as due_egp,
                 count(*) filter (
                   where op.state = 'due'
                     and public.payment_stage_reached(
                           op.kind, rr.status::text)) as due_n,
                 (array_agg(op.kind order by case op.kind
                    when 'deposit' then 1 when 'making' then 2
                    when 'delivery' then 3 else 4 end)
                  filter (where op.state = 'due'
                    and public.payment_stage_reached(
                          op.kind, rr.status::text)))[1] as next_kind
            from public.order_payments op
            join public.requests rr on rr.id = op.request_id
           where rr.customer_id = v_uid
           group by op.request_id
        ) pay on pay.request_id = r.id
       where r.customer_id = v_uid
         and r.draft = false
         and r.status not in ('cancelled', 'rejected')
    ) s;

  -- آخر ٢٠ دفعة مدفوعة، للقايمة تحت. receipt_no بييجي من payment_receipts.
  select coalesce(jsonb_agg(jsonb_build_object(
           'payment_id', op.id,
           'request_id', op.request_id,
           'order_number', coalesce(r.order_number, ''),
           'kind', op.kind,
           'amount_egp', op.amount_egp,
           'paid_at', op.paid_at,
           'has_receipt', pr.id is not null,
           'receipt_no', pr.receipt_no
         ) order by op.paid_at desc), '[]'::jsonb)
    into v_payments
    from public.order_payments op
    join public.requests r on r.id = op.request_id
    left join public.payment_receipts pr on pr.payment_id = op.id
   where r.customer_id = v_uid
     and op.state = 'paid'
   limit 200;

  select coalesce(sum((e ->> 'total_egp')::numeric), 0),
         coalesce(sum((e ->> 'paid_egp')::numeric), 0),
         coalesce(sum((e ->> 'due_now_egp')::numeric), 0),
         coalesce(sum((e ->> 'due_now_count')::int), 0)
    into v_contracted, v_paid, v_due, v_due_count
    from jsonb_array_elements(v_rows) e;

  return jsonb_build_object(
    'totals', jsonb_build_object(
      'contracted_egp', v_contracted,
      'paid_egp', v_paid,
      'remaining_egp', greatest(v_contracted - v_paid, 0),
      'due_now_egp', v_due,
      'due_now_count', v_due_count,
      'payments_count', (
        select count(*) from public.order_payments op
          join public.requests r2 on r2.id = op.request_id
         where r2.customer_id = v_uid and op.state = 'paid'),
      'receipts_count', (
        select count(*) from public.order_payments op
          join public.requests r2 on r2.id = op.request_id
          join public.payment_receipts pr on pr.payment_id = op.id
         where r2.customer_id = v_uid and op.state = 'paid')
    ),
    'requests', v_rows,
    'recent_payments', v_payments
  );
end $function$;
CREATE OR REPLACE FUNCTION public.sign_contract(p_request_id uuid, p_name_ar text, p_device text, p_contract_id uuid DEFAULT NULL::uuid)
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_req public.requests;
  v_c public.order_contracts;
  v_hash text;
  v_n int;
begin
  v_req := public._assert_owns_request(p_request_id);
  -- عقد لكل وحدة: لو الطلب فيه أكتر من عقد، لازم يتحدد العقد المطلوب توقيعه.
  if p_contract_id is not null then
    select * into v_c from public.order_contracts
      where id = p_contract_id and request_id = p_request_id for update;
    if not found then raise exception 'err_no_contract'; end if;
  else
    select count(*) into v_n from public.order_contracts where request_id = p_request_id;
    if v_n = 0 then raise exception 'err_no_contract'; end if;
    if v_n > 1 then
      raise exception 'multiple_contracts: الطلب فيه أكتر من عقد — لازم يتحدد العقد المطلوب توقيعه.'
        using errcode = '22023';
    end if;
    select * into v_c from public.order_contracts
      where request_id = p_request_id for update;
  end if;
  if v_c.signed_at is not null then
    return json_build_object('signed_at', v_c.signed_at, 'already', true);
  end if;

  -- التزامات الدفع مصدرها قبول العرض. مفيش عرض مقبول = مفيش عقد يتوقّع.
  if not exists (
    select 1
      from public.quotes q
      join public.quote_versions v on v.quote_id = q.id
     where q.request_id = p_request_id
       and v.status = 'accepted'
  ) then
    raise exception 'err_quote_not_accepted';
  end if;

  -- ولو العرض مقبول والدفعات مش موجودة، العقد برضه مايتوقّعش: ده طلب قديم
  -- محتاج تصليح، مش توقيع.
  if not exists (
    select 1 from public.order_payments where request_id = p_request_id
  ) then
    raise exception 'err_payments_missing';
  end if;

  v_hash := md5(v_c.id::text || '|' || p_name_ar || '|' || now()::text);
  update public.order_contracts
    set signed_at = now(), signed_by = auth.uid(),
        signature_name_ar = p_name_ar,
        signature_device = p_device,
        signature_hash = v_hash
    where id = v_c.id;

  -- التوقيع حدث حقيقي: الحالة بتتحرك في الماكينة (اللي بتكتب
  -- request_status_history وتبعت إشعار) بدل سطر from = to.
  if v_req.status = 'awaiting_contract' then
    perform public._transition_request_status(
      v_req.id, 'contracted', 'تم توقيع العقد إلكترونيًا');
  end if;

  return json_build_object('signed_at', now(), 'already', false);
end $function$;
CREATE OR REPLACE FUNCTION public.get_order_contract(p_request_id uuid, p_contract_id uuid DEFAULT NULL::uuid)
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v public.requests;
  v_c public.order_contracts;
  v_n int;
  v_prof public.profiles;
  v_offer public.quote_versions;
  v_payments jsonb;
  v_lead int;
  v_warranty int;
  v_replacement int;
begin
  v := public._assert_owns_request(p_request_id);
  -- عقد لكل وحدة: العقد المطلوب بيتحدد بالمعرّف، أو لوحده لو الطلب فيه عقد واحد.
  if p_contract_id is not null then
    select * into v_c from public.order_contracts
     where id = p_contract_id and request_id = p_request_id;
  else
    select count(*) into v_n from public.order_contracts where request_id = p_request_id;
    if v_n = 1 then
      select * into v_c from public.order_contracts where request_id = p_request_id;
    end if;
  end if;
  select * into v_prof from public.profiles where id = v.customer_id;

  -- طلب فيه أكتر من عقد: مفيش «عقد الطلب» واحد يتعرض. بنرجّع القايمة،
  -- والتطبيق بيطلب العقد المطلوب بـp_contract_id.
  if v_c.id is null and v_n > 1 then
    return json_build_object(
      'contract', null,
      'multiple', true,
    'contracts', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'id', c.id,
        'number', c.contract_number,
        'room_name', coalesce(nullif(btrim(qq.room_name), ''),
                              nullif(btrim(c.product_line_ar), '')),
        'total_egp', c.total_egp,
        'signed_at', c.signed_at) order by c.issued_at nulls last, c.id), '[]'::jsonb)
      from public.order_contracts c
      left join public.quotes qq on qq.id = c.quote_id
      where c.request_id = p_request_id
    ),
      'order_number', v.order_number,
      'customer_name', coalesce(v_prof.full_name, ''),
      'customer_phone', coalesce(v_prof.phone, ''),
      'expected_hours', public._config_text('quote_turnaround_hours')
    );
  end if;

  if v_c.request_id is null then
    -- مفيش عقد موقّع: بنقرا العرض الأخير.
    select qv.* into v_offer
    from public.quote_versions qv
    join public.quotes q on q.id = qv.quote_id
    where q.request_id = p_request_id
      and qv.status not in ('cancelled', 'rejected')
    order by qv.created_at desc
    limit 1;

    if v_offer.id is null then
      return json_build_object(
        'contract', null,
    'contracts', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'id', c.id,
        'number', c.contract_number,
        'room_name', coalesce(nullif(btrim(qq.room_name), ''),
                              nullif(btrim(c.product_line_ar), '')),
        'total_egp', c.total_egp,
        'signed_at', c.signed_at) order by c.issued_at nulls last, c.id), '[]'::jsonb)
      from public.order_contracts c
      left join public.quotes qq on qq.id = c.quote_id
      where c.request_id = p_request_id
    ),
        'order_number', v.order_number,
        'customer_name', coalesce(v_prof.full_name, ''),
        'customer_phone', coalesce(v_prof.phone, ''),
        'expected_hours', public._config_text('quote_turnaround_hours')
      );
    end if;

    -- مدة التنفيذ مكتوبة بأرقام عربي في العرض — بنحوّلها لرقم.
    v_lead := coalesce(
      v_offer.lead_days,
      nullif(regexp_replace(
        translate(coalesce(v_offer.execution_period, ''),
                  '٠١٢٣٤٥٦٧٨٩', '0123456789'),
        '[^0-9]', '', 'g'), '')::int,
      nullif(public._config_text('contract_lead_days'), '')::int,
      25);

    v_warranty := coalesce(
      v_offer.warranty_months,
      public._warranty_months_from_text(v_offer.warranty_terms),
      public._warranty_months_for(p_request_id));

    v_replacement := coalesce(
      v_offer.replacement_days,
      nullif(public._config_text('contract_replacement_days'), '')::int,
      14);

    return json_build_object(
      'contract', jsonb_build_object(
        'id', v_offer.id,
        'issued', false,
        'number', v.order_number,
        'issued_at', v_offer.issued_at,
        'total_egp', v_offer.total,
        'deposit_egp', v_offer.deposit_egp,
        'balance_egp', v_offer.balance_egp,
        'product_line', (
          select qi.title from public.quote_items qi
          where qi.version_id = v_offer.id
          order by qi.sort limit 1
        ),
        'lead_days', v_lead,
        'delivery_date', current_date + v_lead,
        'warranty_months', v_warranty,
        'warranty_text', v_offer.warranty_terms,
        'replacement_days', v_replacement,
        'terms', v_offer.terms_accepted_text,
        'signed_at', null,
        'signature_name', null,
        'signature_device', null,
        'offer_number', v_offer.offer_number,
        'lines', (
          select coalesce(jsonb_agg(jsonb_build_object(
            'title', qi.title,
            'qty', qi.qty,
            'amount', qi.line_total
          ) order by qi.sort), '[]'::jsonb)
          from public.quote_items qi where qi.version_id = v_offer.id
        ),
        -- بنود الدفع: المبالغ من النسب اللي الموظف كتبها، ومفيش حالة دفع
        -- لسه (الحالة بتيجي من order_payments لما العقد يتعمل).
        'payments', (
          select coalesce(jsonb_agg(jsonb_build_object(
            'kind', t.kind,
            'amount_egp', round(v_offer.total * t.pct / 100.0),
            'percent', t.pct,
            'state', null,
            'due_now', false
          ) order by t.ord), '[]'::jsonb)
          from (values
            ('deposit', 1, coalesce(v_offer.pay_first_percent, v_offer.deposit_percent)),
            ('making', 2, v_offer.pay_making_percent),
            ('delivery', 3, v_offer.pay_delivery_percent)
          ) as t(kind, ord, pct)
          where t.pct is not null and t.pct > 0
        )
      ),
      'order_number', v.order_number,
      'customer_name', coalesce(v_prof.full_name, ''),
      'customer_phone', coalesce(v_prof.phone, ''),
      'expected_hours', public._config_text('quote_turnaround_hours')
    );
  end if;

  if v_c.quote_version_id is not null then
    select * into v_offer from public.quote_versions where id = v_c.quote_version_id;
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', p.id,
           'kind', p.kind,
           'amount_egp', p.amount_egp,
           'percent', p.deposit_percent,
           'state', p.state,
           'reject_reason', p.reject_reason,
           'due_at', p.due_at,
           'paid_at', p.paid_at,
           'state_changed_at', p.state_changed_at,
           'due_now',
             p.state = 'due'
             and public.payment_stage_reached(p.kind, v.status::text)
         ) order by case p.kind
                      when 'deposit' then 1
                      when 'making' then 2
                      when 'delivery' then 3
                      else 4
                    end), '[]'::jsonb)
    into v_payments
  from public.order_payments p
  where p.request_id = p_request_id
    and (v_c.quote_version_id is null
         or p.quote_version_id = v_c.quote_version_id);

  return json_build_object(
    'contract', jsonb_build_object(
      'id', v_c.id,
      'issued', true,
      'number', coalesce(v_c.contract_number, v.order_number),
      'issued_at', v_c.issued_at,
      'total_egp', coalesce(v_c.total_egp, v_offer.total),
      'deposit_egp', v_offer.deposit_egp,
      'balance_egp', v_offer.balance_egp,
      'product_line', v_c.product_line_ar,
      'lead_days', v_c.lead_days,
      'delivery_date', v_c.delivery_date,
      'warranty_months', v_c.warranty_months,
      'warranty_text', v_offer.warranty_terms,
      'replacement_days', v_c.replacement_days,
      'terms', v_c.terms_ar,
      'signed_at', v_c.signed_at,
      'signature_name', v_c.signature_name_ar,
      'signature_device', v_c.signature_device,
      'payments', v_payments,
      'lines', (
        select coalesce(jsonb_agg(jsonb_build_object(
          'title', qi.title,
          'qty', qi.qty,
          'amount', qi.line_total
        ) order by qi.sort), '[]'::jsonb)
        from public.quote_items qi
        where qi.version_id = coalesce(v_c.quote_version_id, v_offer.id)
      )
    ),
    'contracts', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'id', c.id,
        'number', c.contract_number,
        'room_name', coalesce(nullif(btrim(qq.room_name), ''),
                              nullif(btrim(c.product_line_ar), '')),
        'total_egp', c.total_egp,
        'signed_at', c.signed_at) order by c.issued_at nulls last, c.id), '[]'::jsonb)
      from public.order_contracts c
      left join public.quotes qq on qq.id = c.quote_id
      where c.request_id = p_request_id
    ),
    'order_number', v.order_number,
    'customer_name', coalesce(v_prof.full_name, ''),
    'customer_phone', coalesce(v_prof.phone, ''),
    'expected_hours', public._config_text('quote_turnaround_hours')
  );
end $function$;

grant execute on function public.get_order_contract(uuid, uuid) to authenticated, service_role;
grant execute on function public.sign_contract(uuid, text, text, uuid) to authenticated, service_role;
