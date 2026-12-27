-- التسليم مايبقاش «جاهز للتسليم» لوحده، والطلب النهائي مابيتعدلش.
--
-- ١) `create_order_stage`: تسجيل مرحلة التسليم مايحوّلش الطلب لـ«جاهز
--    للتسليم» إلا لو مراحل التصنيع والتشطيب مسجلة. (منع القفز موجود من
--    20261227050000، وده فحص صريح لنفس الشرط برسالة واضحة.)
-- ٢) `staff_set_stage_schedule`: مفيش تعديل موعد/سبب تأخير لمرحلة على طلب
--    مسلّم أو مقفول أو ملغي أو مرفوض.
--
-- الأثر على البيانات القديمة: مفيش صف بيتعدل. الطلبات القديمة اللي اتعلّمت
-- «جاهز للتسليم» بمرحلة التسليم بس بتفضل زي ما هي (محتاجة قرار قبل التصحيح).
--
-- الرجوع: إعادة تعريف الدالتين بالنسخ السابقة.

CREATE OR REPLACE FUNCTION public.create_order_stage(p_request_id uuid, p_stage_key text, p_happened_on date, p_note_ar text, p_storage_paths text[])
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_stage_id uuid;
  v_path text;
  v_pos int := 0;
  v_requester_uid text := auth.uid()::text;
  v_status public.request_status;
  v_status_before public.request_status;
  v_stage_name text;
  v_photos int;
  v_title text;
  v_body text;
begin
  if not public.has_permission('publish_stage_photos') then
    raise exception 'forbidden';
  end if;
  if p_note_ar is null or btrim(p_note_ar) = '' then
    raise exception 'note_required';
  end if;
  if coalesce(array_length(p_storage_paths, 1), 0) > 6 then
    raise exception 'err_stage_limit';
  end if;
  select d.name_ar into v_stage_name
    from public.production_stage_defs d where d.key = p_stage_key;
  if v_stage_name is null then
    raise exception 'bad_stage';
  end if;
  if not exists (select 1 from public.requests where id = p_request_id) then
    raise exception 'not_found';
  end if;

  foreach v_path in array coalesce(p_storage_paths, '{}') loop
    if v_path is null or position(v_requester_uid in v_path) <> 1 then
      raise exception 'bad_path';
    end if;
  end loop;

  select status into v_status_before from public.requests where id = p_request_id;

  -- مفيش مراحل جديدة على طلب خلص خلاص أو اتلغى: التسجيل بيعدّل سجل العميل
  -- اللي شافه، فبيتقفل بعد النهاية.
  if v_status_before in ('closed', 'cancelled', 'rejected') then
    raise exception
      'request_final: الطلب في «%» — مفيش تسجيل مراحل بعد كده.',
      public._status_ar(v_status_before::text)
      using errcode = '22023';
  end if;

  -- مفيش قفز مراحل: كل مرحلة قبل المرحلة دي لازم تكون مسجلة الأول.
  if exists (
    select 1
      from public.production_stage_defs d
     where d.position < (select position from public.production_stage_defs where key = p_stage_key)
       and not exists (
         select 1 from public.order_stages s
          where s.request_id = p_request_id and s.stage_key = d.key
       )
  ) then
    raise exception
      'stage_out_of_order: فيه مرحلة قبل «%» لسه ماتسجلتش.',
      v_stage_name
      using errcode = '22023';
  end if;

  -- كل الإشعارات اللي جوه الاستدعاء ده بتتكتم: المرحلة بتكتب إشعار واحد بس.
  perform set_config('omran.quiet_notify', 'on', true);

  insert into public.order_stages
    (request_id, stage_key, happened_on, note_ar, created_by)
  values (p_request_id, p_stage_key, p_happened_on, p_note_ar, auth.uid())
  on conflict (request_id, stage_key) do update
    set happened_on = excluded.happened_on,
        note_ar = excluded.note_ar,
        updated_at = now()
  returning id into v_stage_id;

  delete from public.order_stage_photos where stage_id = v_stage_id;
  foreach v_path in array coalesce(p_storage_paths, '{}') loop
    v_pos := v_pos + 1;
    insert into public.order_stage_photos (stage_id, position, storage_path)
      values (v_stage_id, v_pos, v_path);
  end loop;

  select status into v_status from public.requests where id = p_request_id;
  if v_status = 'contracted' then
    -- التصنيع مايبدأش قبل توقيع العقد. العربون لوحده مش توقيع.
    if not exists (
      select 1 from public.order_contracts oc
       where oc.request_id = p_request_id and oc.signed_at is not null
    ) then
      raise exception
        'contract_not_signed: العقد لازم يتوقّع من العميل قبل بدء التصنيع'
        using errcode = '22023';
    end if;
    -- التصنيع مايبدأش قبل ما المقدم (دفعة العقد) يبقى مدفوع.
    if not exists (
      select 1 from public.order_payments
       where request_id = p_request_id and kind = 'deposit' and state = 'paid'
    ) then
      raise exception
        'deposit_unpaid: المقدم لازم يبقى مدفوع قبل بدء التصنيع'
        using errcode = '22023';
    end if;
    perform public._transition_request_status(
      p_request_id, 'in_production', 'بدء مرحلة إنتاج');
    v_status := 'in_production';
  end if;
  if p_stage_key = 'handover' and v_status = 'in_production' then
    -- التسليم مايبقاش «جاهز للتسليم» لمجرد إنه اتسجل. لازم كل مراحل
    -- التصنيع اللي قبله تكون مسجلة فعلًا.
    if exists (
      select 1
        from public.production_stage_defs d
       where d.position < (select position from public.production_stage_defs where key = 'handover')
         and not exists (
           select 1 from public.order_stages s
            where s.request_id = p_request_id and s.stage_key = d.key
         )
    ) then
      raise exception
        'handover_needs_all_stages: التسليم مايتسجلش قبل مراحل التصنيع والتشطيب'
        using errcode = '22023';
    end if;
    -- التسليم مايحصلش قبل ما دفعة التصنيع تبقى مدفوعة.
    if not exists (
      select 1 from public.order_payments
       where request_id = p_request_id and kind = 'making' and state = 'paid'
    ) then
      raise exception
        'making_unpaid: دفعة التصنيع لازم تبقى مدفوعة قبل التسليم'
        using errcode = '22023';
    end if;
    perform public._transition_request_status(
      p_request_id, 'ready_for_delivery', 'الطلب جاهز للتسليم');
  end if;

  perform set_config('omran.quiet_notify', 'off', true);

  -- إشعار واحد: المرحلة + صورها + تغيّر الحالة لو حصل.
  v_photos := coalesce(array_length(p_storage_paths, 1), 0);
  v_title := 'اتسجلت مرحلة ' || v_stage_name;
  v_body := 'تم تسجيل مرحلة ' || v_stage_name || ' في طلبك';
  if v_photos > 0 then
    v_body := v_body || ' مع ' || public._ar_photos(v_photos);
  end if;
  v_body := v_body || '.';
  if v_status_before = 'contracted' and v_status = 'in_production' then
    v_body := v_body || ' وطلبك بدأ التنفيذ.';
  elsif p_stage_key = 'handover' and v_status = 'ready_for_delivery' then
    v_body := v_body || ' وطلبك بقى جاهز للتسليم، تقدر تحجز موعد استلام من صفحة الطلب.';
  end if;

  perform public._notify(
    (select r.customer_id from public.requests r where r.id = p_request_id),
    'stage_published',
    jsonb_build_object(
      'request_id', p_request_id,
      'stage_key', p_stage_key,
      'stage_name_ar', v_stage_name,
      'photo_count', v_photos,
      'title_ar', v_title,
      'body_ar', v_body));

  return json_build_object('stage_id', v_stage_id);
end $function$;

CREATE OR REPLACE FUNCTION public.staff_set_stage_schedule(p_stage_id uuid, p_expected_on date, p_delay_reason text)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_updated int;
begin
  if auth.uid() is null then raise exception 'not_signed_in'; end if;
  if not public.is_staff() then raise exception 'forbidden'; end if;

  -- نفس الأدوار اللي بتوصل لشاشة التأخير في التطبيق: مسؤول الورشة
  -- (manage_production)، ومن معاه view_all_orders (بيفتح أمر الإنتاج)،
  -- والمالك دايمًا. مفيش دور كان بيقدر يوصل للشاشة وبيتأثر.
  if not (public.has_permission('manage_production')
          or public.has_permission('view_all_orders')
          or public.has_role('owner')) then
    raise exception 'forbidden: تعديل موعد المرحلة مش متاح لدورك'
      using errcode = '42501';
  end if;

  if p_expected_on is null then
    raise exception 'expected_on_required' using errcode = '22023';
  end if;

  -- طلب خلص أو اتلغى: سجله مقفول، مفيش تعديل مواعيد بعد كده.
  if exists (
    select 1 from public.order_stages s
      join public.requests r on r.id = s.request_id
     where s.id = p_stage_id
       and r.status in ('closed', 'cancelled', 'rejected', 'delivered')
  ) then
    raise exception 'request_final: الطلب في حالة نهائية — مفيش تعديل مراحل بعد كده.'
      using errcode = '22023';
  end if;

  update public.order_stages
     set expected_on = p_expected_on,
         delay_reason = p_delay_reason,
         updated_at = now()
   where id = p_stage_id;
  get diagnostics v_updated = row_count;
  return v_updated > 0;
end;
$function$;
