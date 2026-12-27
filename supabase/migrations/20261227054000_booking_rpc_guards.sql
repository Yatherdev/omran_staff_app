-- دوال الحجوزات بقت تفرض مفتاحها جوه القاعدة.
--
-- كانت كلها بتتحقق من `is_staff()` بس، يعني أي موظف يقدر يناديها من غير
-- الزرار. دلوقتي:
--   staff_confirm_booking        → confirm_booking
--   staff_complete_booking       → complete_booking
--   staff_propose_inspection_time → reschedule_booking
-- والمالك بيعدي دايماً (has_role) زي باقي الدوال.
--
-- الأثر على البيانات القديمة: مفيش. الدوال بس.
-- الرجوع: إعادة تعريف الدوال التلاتة بالنسخ السابقة.

CREATE OR REPLACE FUNCTION public.staff_confirm_booking(p_booking_id uuid, p_confirm boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_b public.bookings;
  v_when text;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  -- الصلاحية جوه الدالة، مش على الزرار بس: إخفاء الزرار مش حماية.
  if not (public.has_permission('confirm_booking') or public.has_role('owner')) then
    raise exception 'forbidden: confirm_booking required' using errcode = '42501';
  end if;
  update public.bookings
     set status = case when p_confirm then 'confirmed' else 'cancelled' end
   where id = p_booking_id returning * into v_b;
  if v_b.id is null then raise exception 'not_found'; end if;

  v_when := nullif(btrim(
    coalesce(public._ar_date(v_b.scheduled_date), '') || ' ' ||
    coalesce(public._ar_time(v_b.scheduled_time), '')), '');

  perform public._notify(v_b.customer_id, 'booking_' || v_b.status,
    jsonb_build_object(
      'booking_id', v_b.id, 'request_id', v_b.request_id,
      'title_ar', case when p_confirm then 'تم تأكيد موعدك' else 'تم إلغاء الموعد' end,
      'body_ar', case when v_when is not null
                     then 'الموعد: ' || v_when else '.' end));
end;
$function$;

CREATE OR REPLACE FUNCTION public.staff_complete_booking(p_booking_id uuid, p_notes text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_b public.bookings;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  -- الصلاحية جوه الدالة، مش على الزرار بس: إخفاء الزرار مش حماية.
  if not (public.has_permission('complete_booking') or public.has_role('owner')) then
    raise exception 'forbidden: complete_booking required' using errcode = '42501';
  end if;

  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_b.kind = 'inspection' then
    raise exception 'use_staff_complete_inspection';
  end if;
  if v_b.status not in ('requested', 'confirmed') then
    raise exception 'booking_not_completable';
  end if;

  update public.bookings
     set status = 'done',
         completed_at = now(),
         outcome_note = nullif(btrim(coalesce(p_notes, '')), '')
   where id = p_booking_id;

  perform public._notify(
    v_b.customer_id,
    'booking_done',
    jsonb_build_object(
      'booking_id', v_b.id,
      'request_id', v_b.request_id,
      'title_ar', 'تم تنفيذ الموعد',
      'body_ar', 'تم تنفيذ الموعد المسجل في طلبك.'));
end;
$function$;

CREATE OR REPLACE FUNCTION public.staff_propose_inspection_time(p_booking_id uuid, p_date date, p_time time without time zone DEFAULT NULL::time without time zone)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_b public.bookings;
  v_when text;
begin
  if not public.is_staff() then raise exception 'forbidden'; end if;
  -- الصلاحية جوه الدالة، مش على الزرار بس: إخفاء الزرار مش حماية.
  if not (public.has_permission('reschedule_booking') or public.has_role('owner')) then
    raise exception 'forbidden: reschedule_booking required' using errcode = '42501';
  end if;
  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_b.kind <> 'inspection' then raise exception 'not_inspection'; end if;
  if v_b.status not in ('requested', 'confirmed') then
    raise exception 'inspection_not_open';
  end if;
  if p_date is null or p_date < current_date then raise exception 'bad_date'; end if;

  update public.bookings
     set proposed_date = p_date,
         proposed_time = coalesce(p_time, v_b.scheduled_time, time '10:00'),
         proposed_at = now(),
         proposed_by = 'staff'
   where id = p_booking_id;

  v_when := nullif(btrim(
    coalesce(public._ar_date(p_date), '') || ' ' ||
    coalesce(public._ar_time(coalesce(p_time, v_b.scheduled_time, time '10:00')), '')), '');

  perform public._notify(v_b.customer_id, 'inspection_time_proposed',
    jsonb_build_object(
      'booking_id', v_b.id, 'request_id', v_b.request_id,
      'title_ar', 'الشركة اقترحت ميعاد جديد',
      'body_ar', case when v_when is not null
                     then 'الميعاد المقترح: ' || v_when || '. افتح الطلب ووافق عليه أو اقترح ميعاد تاني.'
                     else 'افتح الطلب ووافق على الميعاد المقترح أو اقترح ميعاد تاني.' end));
end;
$function$;
