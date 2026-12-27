-- مفيش إثبات دفع لقسط لسه ماحانش وقته.
--
-- الاستحقاق بيتحسب من حالة الطلب (`payment_stage_reached`)، مش من الزرار
-- اللي في الواجهة: العربون دايماً متاح، التصنيع بعد بدء التنفيذ، والتسليم
-- بعد الجاهزية للتسليم.
--
-- الدالة معادة التعريف كاملة، وفيها كمان حارس الإلغاء اللي اتضاف في
-- الترحيلة اللي قبلها.
--
-- الأثر على البيانات القديمة: مفيش. مفيش صف بيتعدل.
-- الرجوع: إعادة تعريف `submit_payment_proof` بالنسخة السابقة.

CREATE OR REPLACE FUNCTION public.submit_payment_proof(p_payment_id uuid, p_storage_path text, p_reference text)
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

  insert into public.payment_proofs (payment_id, storage_path, reference, state)
  values (p_payment_id, p_storage_path, p_reference, 'under_review')
  returning * into v_proof;

  update public.order_payments
  set state = 'under_review', reject_reason = null
  where id = p_payment_id;

  return jsonb_build_object('proof_id', v_proof.id, 'state', 'under_review');
end;
$function$;
