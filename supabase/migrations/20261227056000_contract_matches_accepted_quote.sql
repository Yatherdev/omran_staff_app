-- العقد بيطابق النسخة المقبولة فعلًا.
--
-- المشكلة: `_latest_offer` كانت بتاخد أعلى `version_no` من بين المرسل والمقبول
-- في الطلب كله، فممكن تاخد نسخة أحدث اترسلت بعد القبول، أو نسخة وحدة تانية
-- (لأن الوحدات مستقلة بقت). العقد كان بيطلع بأرقام غير اللي العميل قبله.
--
-- الإصلاح:
--  * `_latest_offer` بتفضّل النسخة المقبولة (`status='accepted'`).
--  * `issue_order_contract` بترفض الإصدار لو فيه أكتر من نسخة مقبولة في نفس
--    الطلب (وحدتين) — عقد واحد للطلب كله ماينفعش يجمعهم.
--
-- الأثر على البيانات القديمة: مفيش صف بيتعدل. العقود المتوقّعة قبل كده
-- بتفضل زي ما هي؛ العقد اللي لسه مش متوقّع بيتحدّث بالنسخة المقبولة عند
-- أول إصدار/تحديث.
--
-- الرجوع: إعادة تعريف `_latest_offer` و`issue_order_contract` بالنسخ السابقة.

CREATE OR REPLACE FUNCTION public._latest_offer(p_request_id uuid)
 RETURNS quote_versions
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  -- النسخة المقبولة هي المرجع: العقد لازم يطابق اللي العميل قبله،
  -- مش أي نسخة أحدث اترسلت بعده ولا نسخة وحدة تانية.
  select qv.* from public.quote_versions qv
  join public.quotes q on q.id = qv.quote_id
  where q.request_id = p_request_id
    and qv.status in ('sent', 'accepted')
  order by (qv.status = 'accepted') desc,
           case when qv.status = 'accepted' then qv.responded_at end desc nulls last,
           qv.version_no desc
  limit 1;
$function$;

CREATE OR REPLACE FUNCTION public.issue_order_contract(p_request_id uuid)
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_req public.requests;
  v_offer public.quote_versions;
  v_existing public.order_contracts;
  v_deposit numeric;
  v_total int;
  v_product text;
  v_num text;
  v_warranty int;
  v_lead int;
  v_replacement int;
  v_paid numeric;
begin
  if not public.has_permission('issue_contract') then
    raise exception 'forbidden';
  end if;
  select * into v_req from public.requests where id = p_request_id;
  if not found then raise exception 'not_found'; end if;

  select * into v_existing from public.order_contracts
    where request_id = p_request_id;

  -- عقد موقّع = مستند متجمّد، ميتغيرش أبدًا.
  if found and v_existing.signed_at is not null then
    return json_build_object('id', v_existing.id, 'existing', true);
  end if;

  v_offer := public._latest_offer(p_request_id);
  if v_offer.id is null then raise exception 'no_offer'; end if;

  -- عرضين مقبولين في نفس الطلب = وحدتين. العقد صف واحد للطلب كله، فمبلغه
  -- مش هيبقى صح لأي وحدة. بنقف بدل ماندّي عقد برقم غلط.
  if (select count(*) from public.quote_versions qv
        join public.quotes q on q.id = qv.quote_id
       where q.request_id = p_request_id and qv.status = 'accepted') > 1 then
    raise exception 'multiple_accepted_rooms';
  end if;

  -- مبلغ المقدم بياخده من خطة العرض مش من المدفوع: العقد بقى بيصدر
  -- أول ما العميل يقبل العرض، قبل دفع المقدم (قرار المالك ٢٧ ديسمبر ٢٠٢٦).
  -- لو فيه مقدم مدفوع فعلًا، رقمه هو الأدق.
  select coalesce(sum(amount_egp) filter (where kind = 'deposit'), 0)
    into v_deposit from public.order_payments
    where request_id = p_request_id and state = 'paid';
  v_deposit := coalesce(
    nullif(v_offer.deposit_egp, 0),
    nullif(v_deposit, 0),
    (select coalesce(sum(amount_egp) filter (where kind = 'deposit'), 0)
       from public.order_payments where request_id = p_request_id),
    0);

  select coalesce(sum(amount_egp) filter (where state = 'paid'), 0)
    into v_paid from public.order_payments
    where request_id = p_request_id;

  v_total := round(v_offer.total)::int;

  select string_agg(qi.title, ' + ' order by qi.sort)
    into v_product from public.quote_items qi where qi.version_id = v_offer.id;

  v_num := 'CT-' || coalesce(v_req.order_number, upper(substr(
    replace(p_request_id::text, '-', ''), 1, 6)));

  v_lead := coalesce(
    v_offer.lead_days,
    public._ar_int(v_offer.execution_period),
    nullif(public._config_text('contract_lead_days'), '')::int,
    25);

  v_warranty := coalesce(
    v_offer.warranty_months,
    public._warranty_months_from_text(v_offer.warranty_terms),
    public._warranty_months_for(p_request_id));

  v_replacement := coalesce(
    v_offer.replacement_days,
    nullif(public._config_text('contract_replacement_days'), '')::int,
    14);

  -- عقد مش متوقّع: بيتحدّث بأرقام النسخة الحالية من العرض.
  if v_existing.id is not null then
    update public.order_contracts set
      quote_version_id = v_offer.id,
      contract_number = v_num,
      total_egp = v_total,
      deposit_egp = round(v_deposit)::int,
      balance_egp = greatest(0, v_total - round(v_deposit)::int),
      product_line_ar = coalesce(v_product, 'طلب مخصص'),
      lead_days = v_lead,
      delivery_date = current_date + v_lead,
      warranty_months = v_warranty,
      replacement_days = v_replacement,
      terms_ar = coalesce(nullif(v_offer.terms_accepted_text, ''),
                          public._config_text('quote_terms_ar'))
    where id = v_existing.id;

    return json_build_object('id', v_existing.id, 'existing', true, 'updated', true);
  end if;

  insert into public.order_contracts (
    request_id, quote_version_id, contract_number, total_egp,
    deposit_egp, balance_egp, product_line_ar, lead_days, delivery_date,
    warranty_months, replacement_days, terms_ar)
  values (
    p_request_id, v_offer.id, v_num, v_total,
    round(v_deposit)::int, greatest(0, v_total - round(v_deposit)::int),
    coalesce(v_product, 'طلب مخصص'),
    v_lead,
    current_date + v_lead,
    v_warranty,
    v_replacement,
    coalesce(nullif(v_offer.terms_accepted_text, ''),
             public._config_text('quote_terms_ar'))
  ) returning id into v_existing.id;

  update public.requests
     set warranty_months = v_warranty
   where id = p_request_id
     and coalesce(warranty_months, 0) <> v_warranty;

  return json_build_object('id', v_existing.id, 'existing', false);
end $function$
