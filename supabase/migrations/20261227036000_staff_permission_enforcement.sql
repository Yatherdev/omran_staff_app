-- إلزام الصلاحيات جوه الدوال: تسجيل التسليم وإغلاق المهمة على manage_production،
-- وتأكيد الرد على review_order — والمالك بيعدي دايمًا.
--
-- قبل كده الدوال التلاتة كانت بتتحقق من is_staff() بس، يعني أي موظف
-- يقدر يناديها من غير الزرار. الجسم نفسه مااتغيرش، اتضاف فحص الصلاحية بس.

CREATE OR REPLACE FUNCTION public.staff_ack_review_reply(p_note_id uuid)
 RETURNS order_review_note_replies
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_row public.order_review_note_replies;
  v_reviewer uuid;
begin
  if v_uid is null then raise exception 'not_signed_in'; end if;
  if not public.is_staff() then raise exception 'forbidden'; end if;

  -- الصلاحية: تأكيد الرد للنجار والخبير والمالك بس. المالك بيعدي دايمًا.
  if not (public.has_permission('review_order') or public.has_role('owner')) then
    raise exception 'forbidden: تأكيد الرد للنجار والخبير والمالك بس' using errcode = '42501';
  end if;

  select * into v_row from public.order_review_note_replies where id = p_note_id;
  if not found then raise exception 'not_found'; end if;

  -- الفني المسؤول هو اللي كتب المراجعة الأصلية اللي الرد عليها.
  select rv.reviewer_id into v_reviewer
    from public.order_review_notes n
    join public.order_reviews rv on rv.id = n.review_id
   where n.id = v_row.note_id;
  if v_reviewer is null then raise exception 'not_found'; end if;
  if v_reviewer <> v_uid then raise exception 'forbidden'; end if;

  update public.order_review_note_replies
     set staff_seen_at = now()
   where id = p_note_id
     and staff_seen_at is null
  returning * into v_row;

  if v_row.id is null then
    select * into v_row from public.order_review_note_replies where id = p_note_id;
  end if;
  return v_row;
end;
$function$;

CREATE OR REPLACE FUNCTION public.staff_close_task(p_task_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;

  -- الصلاحية: إغلاق المهمة للنجار والمالك بس. المالك بيعدي دايمًا.
  if not (public.has_permission('manage_production') or public.has_role('owner')) then
    raise exception 'forbidden: إغلاق المهمة للنجار والمالك بس' using errcode = '42501';
  end if;
  update public.tasks set status = 'done', updated_at = now()
   where id = p_task_id and status = 'open';
end;
$function$;

CREATE OR REPLACE FUNCTION public.staff_record_delivery(p_request_id uuid, p_signature_path text DEFAULT NULL::text, p_warranty_months integer DEFAULT NULL::integer)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_req public.requests;
  v_id uuid;
  v_status public.request_status;
  v_product text;
  v_months int;
  v_start date := current_date;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;

  -- الصلاحية: تسجيل التسليم للنجار والمالك بس. المالك بيعدي دايمًا.
  if not (public.has_permission('manage_production') or public.has_role('owner')) then
    raise exception 'forbidden: تسجيل التسليم للنجار والمالك بس' using errcode = '42501';
  end if;
  select * into v_req from public.requests where id = p_request_id;
  if not found then raise exception 'not_found'; end if;
  if exists (select 1 from public.deliveries where request_id = p_request_id) then
    raise exception 'already_recorded';
  end if;

  -- التسليم بعد «جاهز للتسليم» بس. الطلب في الورشة = مفيش تسليم.
  select status into v_status from public.requests
   where id = p_request_id for update;
  if v_status <> 'ready_for_delivery' then
    raise exception
      'not_ready_for_delivery: الطلب دلوقتي في «%» — التسليم بيتسجل من «جاهز للتسليم» بس.',
      public._status_ar(v_status::text)
      using errcode = '22023';
  end if;

  -- تسليم من غير دليل مصوّر مرفوض: لازم صورة واحدة على الأقل على مرحلة
  -- التسليم (handover) نفسها.
  if not exists (
    select 1
      from public.order_stages s
      join public.order_stage_photos p on p.stage_id = s.id
     where s.request_id = p_request_id
       and s.stage_key = 'handover'
  ) then
    raise exception 'delivery_photos_required';
  end if;

  v_months := coalesce(
    p_warranty_months,
    (select warranty_months from public.order_contracts
      where request_id = p_request_id),
    nullif(public._config_text('contract_warranty_months'), '')::int,
    12
  );

  if v_months is null or v_months < 6 or v_months > 60 then
    raise exception 'warranty_months_out_of_range';
  end if;

  perform public._sync_warranty_choice(p_request_id, v_months);

  insert into public.deliveries
    (request_id, customer_id, signature_path, warranty_months,
     warranty_start, warranty_end)
  values (
    p_request_id, v_req.customer_id, p_signature_path, v_months,
    v_start, (v_start + make_interval(months => v_months))::date
  )
  returning id into v_id;

  insert into public.order_warranties
    (request_id, customer_id, room_id, title_ar, months, starts_on, ends_on, source)
  select p_request_id,
         v_req.customer_id,
         rr.id,
         coalesce(nullif(btrim(c.name_ar), ''), 'قسم'),
         v_months,
         v_start,
         (v_start + make_interval(months => v_months))::date,
         'delivery'
    from public.request_rooms rr
    left join public.categories c on c.id = rr.category_id
   where rr.request_id = p_request_id
     and not exists (
       select 1 from public.order_warranties w
        where w.request_id = p_request_id
          and coalesce(w.room_id, '00000000-0000-0000-0000-000000000000'::uuid)
              = coalesce(rr.id, '00000000-0000-0000-0000-000000000000'::uuid)
     );

  -- طلب قديم من غير أوض: صف واحد باسم الطلب.
  if not exists (select 1 from public.order_warranties where request_id = p_request_id) then
    select string_agg(qi.title, ' + ' order by qi.sort) into v_product
      from public.quotes q
      join public.quote_versions v on v.id = q.current_version_id
      join public.quote_items qi on qi.version_id = v.id
     where q.request_id = p_request_id;
    insert into public.order_warranties
      (request_id, customer_id, room_id, title_ar, months, starts_on, ends_on, source)
    values (
      p_request_id, v_req.customer_id, null,
      coalesce(v_product, 'طلب مخصص'), v_months, v_start,
      (v_start + make_interval(months => v_months))::date, 'delivery'
    );
  end if;

  insert into public.warranties
    (customer_id, product_name, order_ref, purchased_at, expires_at)
  values (
    v_req.customer_id,
    coalesce((select string_agg(title_ar, ' + ') from public.order_warranties
               where request_id = p_request_id), 'طلب مخصص'),
    v_req.order_number,
    v_start,
    (v_start + make_interval(months => v_months))::date
  );

  -- الحالة بقت ready_for_delivery قبل السطر ده بحكم الشرط فوق.
  perform public.transition_request_status(p_request_id, 'delivered', 'تسليم');

  return v_id;
end;
$function$;
