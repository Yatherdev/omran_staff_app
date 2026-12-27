-- الوحدات مستقلة، والمراجعة المتزامنة لنفس الإثبات بتقفل.
--
-- ١) `_accept_quote_and_cancel_siblings`: قبول عرض وحدة بقى بيلغي النسخ
--    القديمة من **نفس العرض** بس. عروض الوحدات التانية مابتتلمسش.
--    (قرار المالك: كل وحدة مستقلة.)
-- ٢) `staff_review_payment_proof`: الصف بيتقفل بـ`for update` قبل الفحص،
--    فلو اتنين ضغطوا «اعتمد» في نفس اللحظة، واحد بس بيكمل.
--
-- الأثر على البيانات القديمة: مفيش صف بيتعدل.
-- الرجوع: إعادة تعريف الدالتين بالنسخ السابقة.

CREATE OR REPLACE FUNCTION public._accept_quote_and_cancel_siblings(p_version_id uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_request uuid;
  v_customer uuid;
  v_sib uuid;
  v_count int := 0;
begin
  select q.request_id, r.customer_id
    into v_request, v_customer
  from public.quote_versions v
  join public.quotes q on q.id = v.quote_id
  join public.requests r on r.id = q.request_id
  where v.id = p_version_id;

  if v_request is null then
    raise exception 'version_not_found';
  end if;

  update public.quote_versions
     set status = 'accepted',
         customer_response = 'accepted',
         responded_at = now()
   where id = p_version_id
     and status <> 'accepted';

  -- الوحدات مستقلة: قبول عرض وحدة مايلغيش عروض الوحدات التانية.
  -- اللي بيتلغي هو النسخ القديمة من نفس العرض بس.
  for v_sib in
    select v.id
    from public.quote_versions v
    join public.quotes q on q.id = v.quote_id
    where q.request_id = v_request
      and v.quote_id = (select quote_id from public.quote_versions where id = p_version_id)
      and v.id <> p_version_id
      and v.status = 'sent'
  loop
    update public.quote_versions
       set status = 'cancelled',
           cancelled_reason = 'sibling_accepted',
           superseded_by = p_version_id,
           responded_at = now()
     where id = v_sib;
    v_count := v_count + 1;
  end loop;

  if v_count > 0 then
    perform public._notify_request_staff(
      v_request,
      'quotes_siblings_cancelled',
      'العميل اعتمد عرض واحد',
      'اتلغى ' || v_count::text || ' عرض تاني في نفس الطلب. سجل العروض فيه كل حاجة.');
  end if;

  return v_count;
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
  -- قفل الصف: اتنين موظفين بيراجعوا نفس الإثبات في نفس اللحظة — واحد بس
  -- بيكمل، والتاني بياخد not_under_review.
  perform 1 from public.payment_proofs
   where id = p_proof_id and state = 'under_review'
   for update;
  if not found then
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
