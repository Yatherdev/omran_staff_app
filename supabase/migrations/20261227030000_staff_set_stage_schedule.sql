-- التأخير: تعديل موعد/سبب تأخير المرحلة بقى من دالة في القاعدة.
--
-- قبل كده التطبيق كان بيكتب على order_stages مباشرة، وسياسة الجدول
-- (stages_staff) كانت بتسمح لأي موظف يعدّل أي مرحلة، والنداء كان بيرجع
-- ساكت لو مفيش صف اتحدّث. الدالة دي بتتحقق من الصلاحية ومن وجود المرحلة،
-- وبترجّع false لو المرحلة مش موجودة، فالشاشة بتقول الحقيقة.

create or replace function public.staff_set_stage_schedule(
  p_stage_id uuid,
  p_expected_on date,
  p_delay_reason text
) returns boolean
language plpgsql
security definer
set search_path to 'public'
as $function$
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

  update public.order_stages
     set expected_on = p_expected_on,
         delay_reason = p_delay_reason,
         updated_at = now()
   where id = p_stage_id;
  get diagnostics v_updated = row_count;
  return v_updated > 0;
end;
$function$;

revoke all on function public.staff_set_stage_schedule(uuid, date, text) from public;
revoke all on function public.staff_set_stage_schedule(uuid, date, text) from anon;
grant execute on function public.staff_set_stage_schedule(uuid, date, text) to authenticated;

-- قفل الكتابة المباشرة على المراحل: التعديل بقى من الدالة بس.
-- (الدالة security definer، فالسياسة دي مابتأثرش عليها.)
drop policy if exists stages_no_direct_update on public.order_stages;
create policy stages_no_direct_update on public.order_stages
  as restrictive for update using (false) with check (false);
