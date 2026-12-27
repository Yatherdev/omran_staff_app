-- طريقة الدفع بتتسجل مع إثبات التحويل.
--
-- المشكلة: `submit_payment_proof` كانت مابتاخدش طريقة، فدفعة التحويل
-- (إنستاباي / فودافون كاش) كانت بتتسجل `method = NULL`، والموظف اللي
-- بيراجع الإثبات مابيشوفش العميل دفع بإيه — مع إن العمود موجود والطرق
-- التلاتة معرّفة.
--
-- الحل: باراميتر اختياري `p_method` بيتأكد إنه واحد من
-- ('vodafone_cash','instapay','cash_at_workshop')، وبيتكتب على الدفعة
-- مع الإثبات. من غير ما يتبعت، القيمة القديمة تفضل زي ما هي.
--
-- الأثر على البيانات القديمة: مفيش صف بيتعدل. النداءات القديمة (٣
-- باراميتر) شغالة زي ما هي.
--
-- الرجوع: إعادة تعريف الدالة بالنسخة السابقة (٣ باراميتر).

-- لازم نعيد الإنشاء عشان نضيف باراميتر اختياري (overload بيبقى ملخبط).
drop function if exists public.submit_payment_proof(uuid, text, text);

CREATE OR REPLACE FUNCTION public.submit_payment_proof(p_payment_id uuid, p_storage_path text, p_reference text, p_method text DEFAULT NULL::text)
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_payment public.order_payments;
  v_request public.requests;
  v_proof public.payment_proofs;
begin
  select * into v_payment from public.order_payments where id = p_payment_id;
  if not found then
    raise exception 'not_found';
  end if;
  select * into v_request from public.requests where id = v_payment.request_id;
  if v_request.customer_id <> auth.uid() then
    raise exception 'not_owner';
  end if;
  if v_request.status in ('cancelled', 'closed', 'rejected') then
    raise exception
      'request_not_active: الطلب في «%» — مفيش إثبات دفع جديد عليه.',
      public._status_ar(v_request.status::text)
      using errcode = '22023';
  end if;
  if v_payment.state not in ('due', 'rejected') then
    raise exception 'payment_not_payable';
  end if;
  -- الدفعة اللي لسه ماحانش وقتها مايترفعلهاش إثبات: الترتيب هو اللي
  -- بيحدد الاستحقاق، مش إخفاء الزرار في الواجهة.
  if not public.payment_stage_reached(v_payment.kind, v_request.status::text) then
    raise exception
      'payment_not_due: الدفعة دي لسه ماحانش وقتها — الطلب في «%».',
      public._status_ar(v_request.status::text)
      using errcode = '22023';
  end if;
  -- Path convention: {auth_uid}/{request_id}/{file}
  if p_storage_path is null
     or split_part(p_storage_path, '/', 1) <> auth.uid()::text then
    raise exception 'bad_storage_path';
  end if;

  -- الطريقة اللي العميل دفع بيها. اختيارية: لو ماجتش، القيمة المخزّنة
  -- بتفضل زي ما هي (مفيش صف قديم بيتغير).
  if p_method is not null
     and p_method not in ('vodafone_cash', 'instapay', 'cash_at_workshop') then
    raise exception 'invalid method' using errcode = '22023';
  end if;

  insert into public.payment_proofs (payment_id, storage_path, reference, state)
  values (p_payment_id, p_storage_path, p_reference, 'under_review')
  returning * into v_proof;

  update public.order_payments
  set state = 'under_review', reject_reason = null,
      method = coalesce(p_method, method)
  where id = p_payment_id;

  return jsonb_build_object('proof_id', v_proof.id, 'state', 'under_review');
end;
$function$;

grant execute on function public.submit_payment_proof(uuid, text, text, text)
  to authenticated, service_role;
