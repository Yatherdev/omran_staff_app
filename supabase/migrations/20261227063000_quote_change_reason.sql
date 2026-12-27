-- سبب طلب تعديل العرض بيتخزن مع العرض نفسه.
--
-- المشكلة: `quote_respond('ask_change')` كان بيسجل إن العميل طلب تعديل،
-- والسبب كان بيتبعت كرسالة شات منفصلة بعد كده من التطبيق. لو الرسالة
-- فشلت، الطلب بيفضل «تعديل مطلوب» من غير سبب، والموظف مش عارف يعدّل إيه.
--
-- الحل:
--  * عمود جديد `quote_versions.change_reason` (نص، بيقبل NULL).
--  * `quote_respond` بقت تاخد `p_reason` اختياري، وبتطلبه لما الحركة
--    «ask_change» — وبترفض بدون سبب (`reason_required`).
--  * السبب بيتكتب في نفس العملية اللي بتغيّر الحالة، فمفيش عملية تنجح
--    والتانية تفشل.
--
-- الأثر على البيانات القديمة: عمود جديد بس. كل الصفوف الموجودة بتاخد
-- NULL، ومفيش قيمة قديمة بتتغير.
--
-- الرجوع: إعادة تعريف الدالة بالنسخة السابقة وحذف العمود.

alter table public.quote_versions
  add column if not exists change_reason text;

-- لازم نعيد الإنشاء عشان نضيف باراميتر اختياري (overload بيبقى ملخبط).
drop function if exists public.quote_respond(uuid, text);

CREATE OR REPLACE FUNCTION public.quote_respond(p_version_id uuid, p_action text, p_reason text DEFAULT NULL::text)
 RETURNS quote_versions
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_v public.quote_versions;
  v_req public.requests;
  v_reason text;
begin
  select * into v_v
  from public.quote_versions
  where id = p_version_id
  for update;
  if not found then
    raise exception 'version_not_found';
  end if;

  select r.* into v_req
  from public.quotes q
  join public.requests r on r.id = q.request_id
  where q.id = v_v.quote_id;

  if v_req.customer_id is distinct from auth.uid() then
    raise exception 'not_request_owner';
  end if;
  if v_v.status <> 'sent' then
    raise exception 'version_not_open';
  end if;
  if p_action not in ('accept', 'reject', 'ask_change') then
    raise exception 'bad_action';
  end if;

  if p_action = 'accept' then
    if v_v.valid_until is not null and v_v.valid_until < current_date then
      raise exception 'offer_expired';
    end if;
    perform public._accept_quote_and_cancel_siblings(p_version_id);
  elsif p_action = 'reject' then
    update public.quote_versions
       set status = 'rejected',
           customer_response = 'rejected',
           responded_at = now()
     where id = p_version_id;
  else
    -- سبب طلب التعديل بيتخزن مع الطلب نفسه في نفس العملية. قبل كده كان
    -- بيتبعت كرسالة شات منفصلة بعد النداء، ولو الشات فشل السبب بيضيع.
    -- عرض منتهي: العميل بيطلب عرض جديد من غير ما يكتب سبب، والسبب الحقيقي
    -- هو انتهاء الصلاحية نفسها — بنسجله بدل ما نرفض الطلب.
    if p_reason is null or length(btrim(p_reason)) = 0 then
      if v_v.valid_until is not null and v_v.valid_until < current_date then
        v_reason := 'انتهت صلاحية العرض';
      else
        raise exception 'reason_required: اكتب سبب طلب التعديل.'
          using errcode = '22023';
      end if;
    else
      v_reason := btrim(p_reason);
    end if;
    update public.quote_versions
       set customer_response = 'change_requested',
           change_reason = v_reason,
           responded_at = now()
     where id = p_version_id;
    perform public.allow_status_change('customer asked for a change');
    update public.requests set status = 'negotiating' where id = v_req.id;
  end if;

  select * into v_v from public.quote_versions where id = p_version_id;
  return v_v;
end;
$function$;

grant execute on function public.quote_respond(uuid, text, text)
  to authenticated, service_role;
