-- المعاينات بتحترم مواعيد الورشة وسعتها، والتوقيت بقى القاهرة مش توقيت السيرفر.
--
-- المشكلة:
--  * مسارات المعاينة كانت بتحوّل التاريخ والوقت لـtimestamptz بالتحويل
--    المباشر `::timestamptz`، واللي بيستخدم توقيت السيرفر (غالبًا UTC).
--    يعني معاينة ١٠ صباحًا كانت بتتسجل ١٠ UTC = ١٢ ظهرًا بتوقيت القاهرة.
--  * ومكانوش بيبصّوا على `workshop_working_hours` ولا على السعة، فممكن
--    تتحجز معاينتين في نفس اللحظة اللي فيها حجزين، أو في يوم مقفول، أو
--    بعد مواعيد العمل.
--
-- الحل:
--  * `_workshop_slot(date, time, exclude)` بترجع اللحظة بتوقيت Africa/Cairo
--    وبترفض: تاريخ فات، يوم مقفول، وقت بره المواعيد، وقت مش على شبكة
--    المواعيد، أو ميعاد مالان.
--  * `_first_free_slot(date)` بتختار أول ميعاد فاضي في اليوم — بدل ما
--    الوقت الافتراضي يبقى ١٠:٠٠ اللي مش على شبكة الـ٤٥ دقيقة.
--  * الأربع دوال بقت تستخدمهم.
--  * السعة بقت سعة الورشة في الميعاد (زيارة + قياس + معاينة مع بعض) بدل
--    ما كل نوع يعدّ لوحده، في `book_slot` و`get_free_booking_slots` كمان.
--
-- الأثر على البيانات القديمة: مفيش صف بيتعدل. المواعيد المسجلة قبل كده
-- بتفضل زي ما هي (حتى لو كانت بالتوقيت الغلط) — تصحيحها تعديل بيانات
-- ومحتاج قرار.
--
-- الرجوع: إعادة تعريف الدوال بالنسخ السابقة وحذف الدالتين الجداد.


create or replace function public._workshop_hours(p_date date)
returns public.workshop_working_hours
language plpgsql
stable
security definer
set search_path to 'public'
as $function$
declare
  v_h public.workshop_working_hours;
begin
  select * into v_h from public.workshop_working_hours
   where weekday = extract(dow from p_date)::smallint;
  if not found then
    raise exception 'day_closed: الورشة مقفولة اليوم ده.'
      using errcode = '22023';
  end if;
  return v_h;
end
$function$;

create or replace function public._slot_taken(p_starts_at timestamptz)
returns int
language sql
stable
security definer
set search_path to 'public'
as $function$
  select count(*)::int
    from public.bookings b
   where b.kind in ('visit', 'measurement', 'inspection')
     and b.status in ('requested', 'confirmed')
     and b.scheduled_at = p_starts_at;
$function$;

create or replace function public._first_free_slot(p_date date)
returns time
language plpgsql
stable
security definer
set search_path to 'public'
as $function$
declare
  v_h public.workshop_working_hours;
  v_t time;
  v_starts timestamptz;
begin
  v_h := public._workshop_hours(p_date);
  v_t := v_h.opens_at;
  while v_t < v_h.closes_at loop
    v_starts := (p_date + v_t) at time zone 'Africa/Cairo';
    if public._slot_taken(v_starts) < greatest(v_h.capacity_per_slot, 1) then
      return v_t;
    end if;
    v_t := v_t + make_interval(mins => greatest(v_h.slot_minutes, 1));
  end loop;
  raise exception 'slot_full: مفيش ميعاد فاضي في اليوم ده.'
    using errcode = '22023';
end
$function$;

create or replace function public._workshop_slot(
  p_date date,
  p_time time,
  p_exclude uuid default null
) returns timestamptz
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_h public.workshop_working_hours;
  v_t time := coalesce(p_time, time '10:00');
  v_starts timestamptz;
  v_taken int;
begin
  if p_date is null then
    raise exception 'bad_date: التاريخ مطلوب.' using errcode = '22023';
  end if;
  -- «النهارده» بتوقيت الورشة، مش توقيت السيرفر.
  if p_date < (now() at time zone 'Africa/Cairo')::date then
    raise exception 'bad_date: التاريخ فات.' using errcode = '22023';
  end if;

  v_h := public._workshop_hours(p_date);

  if v_t < v_h.opens_at or v_t >= v_h.closes_at then
    raise exception 'outside_hours: الميعاد بره مواعيد الورشة (% – %).',
      to_char(v_h.opens_at, 'HH24:MI'), to_char(v_h.closes_at, 'HH24:MI')
      using errcode = '22023';
  end if;

  if ((extract(epoch from (v_t - v_h.opens_at)) / 60)::int
      % greatest(v_h.slot_minutes, 1)) <> 0 then
    raise exception 'not_a_slot: الميعاد مش على مواعيد الحجز.'
      using errcode = '22023';
  end if;

  v_starts := (p_date + v_t) at time zone 'Africa/Cairo';

  perform pg_advisory_xact_lock(
    hashtext('workshop_slot:' || v_starts::text));

  -- السعة بتاعة الورشة في الميعاد: كل اللي بياخد مكان في نفس الوقت.
  select count(*)::int into v_taken
    from public.bookings b
   where b.kind in ('visit', 'measurement', 'inspection')
     and b.status in ('requested', 'confirmed')
     and b.scheduled_at = v_starts
     and (p_exclude is null or b.id <> p_exclude);

  if v_taken >= greatest(v_h.capacity_per_slot, 1) then
    raise exception 'slot_full: الميعاد ده مكتمل.' using errcode = '22023';
  end if;

  return v_starts;
end
$function$;

CREATE OR REPLACE FUNCTION public.customer_request_inspection(p_request_id uuid, p_date date, p_address text, p_note text DEFAULT NULL::text, p_time time without time zone DEFAULT NULL::time without time zone)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_req public.requests;
  v_id uuid;
  v_time time;
  v_starts timestamptz;
  v_has_quote boolean;
begin
  select * into v_req from public.requests where id = p_request_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_req.customer_id <> auth.uid() then raise exception 'not_owner'; end if;
  -- المواعيد والسعة والتوقيت: دالة واحدة، والتوقيت بتوقيت الورشة.
  -- من غير وقت محدد، بناخد أول ميعاد فاضي في اليوم.
  v_time := coalesce(p_time, public._first_free_slot(p_date));
  v_starts := public._workshop_slot(p_date, v_time, null);
  if coalesce(btrim(p_address), '') = '' then raise exception 'address_required'; end if;
  if exists (
    select 1 from public.bookings
     where request_id = p_request_id
       and kind = 'inspection'
       and status in ('requested', 'confirmed')
  ) then
    raise exception 'inspection_exists';
  end if;

  insert into public.bookings
    (request_id, customer_id, kind, scheduled_at, scheduled_date, scheduled_time,
     note, status, address_ar, requested_by)
  values (
    p_request_id, auth.uid(), 'inspection',
    v_starts, p_date,
    v_time,
    p_note, 'requested', btrim(p_address), 'customer'
  )
  returning id into v_id;

  select exists (
    select 1
      from public.quotes q
      join public.quote_versions v on v.id = q.current_version_id
     where q.request_id = p_request_id
       and v.status in ('sent', 'accepted')
  ) into v_has_quote;

  if not v_has_quote then
    perform public.allow_status_change('customer requested inspection');
    update public.requests
       set status = 'verification_requested', updated_at = now()
     where id = p_request_id
       and status in ('submitted', 'in_review', 'awaiting_customer');
  end if;

  perform public._staff_task('inspection_requested',
    'العميل طلب معاينة', p_request_id, 'high', 24);

  perform public._notify(v_req.customer_id, 'inspection_requested',
    jsonb_build_object('request_id', p_request_id, 'date', p_date));

  return v_id;
end;
$function$;

CREATE OR REPLACE FUNCTION public.customer_reschedule_inspection(p_booking_id uuid, p_date date, p_time time without time zone DEFAULT NULL::time without time zone)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_b public.bookings;
  v_time time;
  v_starts timestamptz;
begin
  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_b.customer_id <> auth.uid() then raise exception 'not_owner'; end if;
  if v_b.kind <> 'inspection' then raise exception 'not_inspection'; end if;
  if v_b.status not in ('requested', 'confirmed') then
    raise exception 'inspection_not_cancellable';
  end if;
  -- القفل على المواعيد الجاية بس؛ الميعاد اللي عدّى بيتقفل عادي عشان
  -- العميل يطلب ميعاد جديد.
  if v_b.scheduled_at is not null
     and v_b.scheduled_at > now()
     and v_b.scheduled_at - now() < interval '24 hours'
     and not public.is_staff() then
    raise exception 'inspection_locked';
  end if;
  -- نفس قواعد المواعيد، مع استثناء الحجز نفسه من عدّ السعة.
  v_time := coalesce(p_time, v_b.scheduled_time, public._first_free_slot(p_date));
  v_starts := public._workshop_slot(p_date, v_time, p_booking_id);

  update public.bookings
     set scheduled_date = p_date,
         scheduled_time = v_time,
         scheduled_at = v_starts,
         status = 'requested'
   where id = p_booking_id;

  perform public._staff_task('inspection_rescheduled',
    'العميل غيّر ميعاد المعاينة', v_b.request_id, 'high', 24);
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
  v_time time;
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
  -- الاقتراح بيتحقق من المواعيد والسعة زي الحجز بالظبط.
  v_time := coalesce(p_time, v_b.scheduled_time, public._first_free_slot(p_date));
  perform public._workshop_slot(p_date, v_time, p_booking_id);

  update public.bookings
     set proposed_date = p_date,
         proposed_time = v_time,
         proposed_at = now(),
         proposed_by = 'staff'
   where id = p_booking_id;

  v_when := nullif(btrim(
    coalesce(public._ar_date(p_date), '') || ' ' ||
    coalesce(public._ar_time(v_time), '')), '');

  perform public._notify(v_b.customer_id, 'inspection_time_proposed',
    jsonb_build_object(
      'booking_id', v_b.id, 'request_id', v_b.request_id,
      'title_ar', 'الشركة اقترحت ميعاد جديد',
      'body_ar', case when v_when is not null
                     then 'الميعاد المقترح: ' || v_when || '. افتح الطلب ووافق عليه أو اقترح ميعاد تاني.'
                     else 'افتح الطلب ووافق على الميعاد المقترح أو اقترح ميعاد تاني.' end));
end;
$function$;

CREATE OR REPLACE FUNCTION public.customer_answer_inspection_proposal(p_booking_id uuid, p_accept boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_b public.bookings;
  v_time time;
  v_starts timestamptz;
begin
  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_b.customer_id <> auth.uid() then raise exception 'not_owner'; end if;
  if v_b.kind <> 'inspection' then raise exception 'not_inspection'; end if;
  if v_b.proposed_date is null then raise exception 'no_proposal'; end if;

  if p_accept then
    -- القبول هو اللحظة اللي الميعاد بيبقى ملزم فيها: بنعيد الفحص
    -- (المواعيد + السعة + التوقيت) قبل ما نثبّته.
    v_time := coalesce(v_b.proposed_time,
                       public._first_free_slot(v_b.proposed_date));
    v_starts := public._workshop_slot(v_b.proposed_date, v_time, p_booking_id);

    update public.bookings
       set scheduled_date = proposed_date,
           scheduled_time = v_time,
           scheduled_at = v_starts,
           status = 'requested',
           proposed_date = null, proposed_time = null,
           proposed_at = null, proposed_by = null
     where id = p_booking_id;

    perform public._staff_task('inspection_rescheduled',
      'العميل وافق على الميعاد المقترح', v_b.request_id, 'high', 24);
  else
    update public.bookings
       set status = 'cancelled',
           proposed_date = null, proposed_time = null,
           proposed_at = null, proposed_by = null
     where id = p_booking_id;

    perform public._staff_task('inspection_cancelled',
      'العميل رفض الميعاد المقترح', v_b.request_id, 'normal', 24);
  end if;
end;
$function$;

CREATE OR REPLACE FUNCTION public.book_slot(p_request_id uuid, p_kind text, p_starts_at timestamp with time zone)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_req public.requests;
  v_slot record;
  v_taken int;
  v_id uuid;
  v_local timestamp := p_starts_at at time zone 'Africa/Cairo';
begin
  select * into v_req from public.requests where id = p_request_id;
  if not found then raise exception 'not_found'; end if;
  if v_req.customer_id <> auth.uid() then raise exception 'not_owner'; end if;
  if p_kind not in ('visit', 'measurement') then raise exception 'bad_kind'; end if;

  -- the start must be one of the day's generated slots
  select * into v_slot
    from public.get_free_booking_slots(v_local::date, p_kind) s
   where s.starts_at = p_starts_at;
  if not found then raise exception 'slot_not_free'; end if;

  perform pg_advisory_xact_lock(
    hashtext('book_slot:' || p_kind || ':' || p_starts_at::text));

  -- السعة بتاعة الورشة في الميعاد: الزيارة والقياس والمعاينة بياخدوا من
  -- نفس السعة، مش كل نوع لوحده.
  select public._slot_taken(p_starts_at) into v_taken;
  if v_taken >= v_slot.capacity then raise exception 'slot_full'; end if;

  if exists (
    select 1 from public.bookings
    where request_id = p_request_id and kind = p_kind
      and status in ('requested', 'confirmed')
  ) then
    raise exception 'booking_exists';
  end if;

  insert into public.bookings
    (request_id, customer_id, kind, scheduled_at, scheduled_date,
     scheduled_time, status)
  values (
    p_request_id, auth.uid(), p_kind, p_starts_at, v_local::date,
    v_local::time, 'requested'
  )
  returning id into v_id;
  return v_id;
end;
$function$;

CREATE OR REPLACE FUNCTION public.get_free_booking_slots(p_date date, p_kind text DEFAULT 'visit'::text)
 RETURNS TABLE(starts_at timestamp with time zone, booked integer, capacity integer)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_hours public.workshop_working_hours;
  v_open time;
  v_close time;
  v_slot int;
  v_cap int;
  v_t time;
begin
  if p_kind not in ('visit', 'measurement') then
    raise exception 'bad_kind';
  end if;

  select * into v_hours from public.workshop_working_hours
    where weekday = extract(dow from p_date)::smallint;
  if not found then return; end if;
  v_open := v_hours.opens_at;
  v_close := v_hours.closes_at;
  v_slot := v_hours.slot_minutes;
  v_cap := v_hours.capacity_per_slot;

  v_t := v_open;
  while v_t + make_interval(mins => v_slot) <= v_close loop
    return query
    select ((p_date + v_t) at time zone 'Africa/Cairo'),
           public._slot_taken(((p_date + v_t) at time zone 'Africa/Cairo')),
           v_cap;
    v_t := v_t + make_interval(mins => v_slot);
  end loop;
end;
$function$;
