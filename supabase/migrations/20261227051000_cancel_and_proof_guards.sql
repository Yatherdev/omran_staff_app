-- الإلغاء بيلغي التزاماته، ومفيش إثبات دفع على طلب ملغي أو مقفول.
--
-- ١) `cancel_request`: مع تحويل الطلب لـ«ملغي»، كل التزام دفعة لسه ماتحصّلش
--    (due / under_review / rejected) بيتحول لـ«ملغي» في نفس المعاملة.
--    المدفوع (paid) مابيتلمسش خالص — الفلوس المتحصلة بترجع من مسار الاسترداد.
-- ٢) `submit_payment_proof`: طلب ملغي/مقفول/مرفوض مايقبلش إثبات جديد.
-- ٣) `staff_review_payment_proof`: إثبات على طلب ملغي/مقفول مايتعتمدش.
--
-- الأثر على البيانات القديمة: مفيش صف بيتعدل. القواعد بتشتغل من لحظة التطبيق.
-- الطلبات الملغاة القديمة اللي ليها التزامات مفتوحة مابتتصلحش لوحدها.
--
-- الرجوع: إعادة تعريف الدوال التلاتة بالنسخ السابقة.

CREATE OR REPLACE FUNCTION public.cancel_request(p_request_id uuid)
 RETURNS requests
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_req public.requests;
begin
  select * into v_req
  from public.requests
  where id = p_request_id
  for update;

  if not found then
    raise exception 'request_not_found';
  end if;

  if v_req.customer_id <> auth.uid() then
    raise exception 'not_allowed';
  end if;

  if v_req.status in (
    'contracted', 'in_production', 'ready_for_delivery',
    'delivered', 'closed', 'cancelled'
  ) then
    raise exception 'cannot_cancel_at_this_stage';
  end if;

  perform public.allow_status_change('customer_cancel');

  update public.requests
  set status = 'cancelled'
  where id = p_request_id
  returning * into v_req;

  -- الإلغاء بيلغي الالتزامات اللي لسه ماتحصّلتش مع الطلب في نفس المعاملة.
  -- المدفوع مابيتلمسش: الفلوس اللي اتقبضت بترجع من مسار الاسترداد،
  -- وعمرها ما بتتمسح.
  update public.order_payments
     set state = 'cancelled'
   where request_id = p_request_id
     and state in ('due', 'under_review', 'rejected');

  return v_req;
end;
$function$;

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
  -- طلب ملغي أو مقفول: مفيش إثباتات جديدة عليه.
  if v_request.status in ('cancelled', 'closed', 'rejected') then
    raise exception
      'request_not_active: الطلب في «%» — مفيش إثبات دفع جديد عليه.',
      public._status_ar(v_request.status::text)
      using errcode = '22023';
  end if;
  if v_payment.state not in ('due', 'rejected') then
    raise exception 'payment_not_payable';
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

CREATE OR REPLACE FUNCTION public.staff_review_payment_proof(p_proof_id uuid, p_approve boolean, p_reason text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not (public.is_staff() and public.has_permission('record_payment')) then
    raise exception 'forbidden';
  end if;
  if not exists (
    select 1 from public.payment_proofs
     where id = p_proof_id and state = 'under_review'
  ) then
    raise exception 'not_under_review';
  end if;

  -- إثبات على طلب اتلغى أو اتقفل مايتعتمدش: القرار هيدفع فلوس لطلب ميت.
  if exists (
    select 1
      from public.payment_proofs pp
      join public.order_payments op on op.id = pp.payment_id
      join public.requests r on r.id = op.request_id
     where pp.id = p_proof_id
       and r.status in ('cancelled', 'closed', 'rejected')
  ) then
    raise exception
      'request_not_active: الطلب اتلغى أو اتقفل — الإثبات مايتعتمدش.'
      using errcode = '22023';
  end if;

  perform public.verify_payment_proof(p_proof_id, p_approve, p_reason);
end;
$function$;
