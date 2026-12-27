-- عقد لكل وحدة مقبولة، مش عقد لكل طلب.
--
-- قرار المالك: الطلب اللي فيه وحدتين ليهم عرضين مقبولين بيطلع له عقدين،
-- كل واحد بمبلغ وحدته. الإجمالي = مجموع عقود الطلب.
--
-- التغييرات:
--  * عمود `quote_id` في `order_contracts` بيربط العقد بعرض وحدته.
--    التعبئة للصفوف الموجودة من `quote_versions.quote_id` بتاع النسخة
--    المربوطة بالعقد أصلًا — كل عقد بيتنسب لعرضه هو.
--  * `unique(request_id)` بيتشال، وبيتحل محلّه `unique(request_id, quote_id)`.
--  * `issue_order_contract` بقت تصدر/تحدّث عقد لكل عرض مقبول (أو للوحدة
--    المطلوبة لو `p_quote_id` اتحدد)، وبترفض لو مفيش عرض مقبول.
--
-- أثر البيانات: ٧ صفوف موجودة بتاخد قيمة `quote_id` بتاعها؛ مفيش صف
-- بيتحذف ومفيش رقم بيتغيّر.
--
-- الرجوع: حذف القيد الجديد، إرجاع unique(request_id) بعد التأكد إن مفيش
-- طلب فيه أكتر من عقد، حذف العمود، وإعادة تعريف issue_order_contract.

alter table public.order_contracts
  add column if not exists quote_id uuid references public.quotes(id);

update public.order_contracts oc
   set quote_id = qv.quote_id
  from public.quote_versions qv
 where qv.id = oc.quote_version_id
   and oc.quote_id is null;

alter table public.order_contracts alter column quote_id set not null;

alter table public.order_contracts drop constraint if exists order_contracts_request_id_key;

alter table public.order_contracts drop constraint if exists order_contracts_request_quote_key;
alter table public.order_contracts
  add constraint order_contracts_request_quote_key unique (request_id, quote_id);

drop function if exists public.issue_order_contract(uuid);


CREATE OR REPLACE FUNCTION public.issue_order_contract(p_request_id uuid, p_quote_id uuid DEFAULT NULL::uuid)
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
  v_ids jsonb := '[]'::jsonb;
  v_multi int;
  v_room text;
  v_idx int := 0;
begin
  if not public.has_permission('issue_contract') then
    raise exception 'forbidden';
  end if;
  select * into v_req from public.requests where id = p_request_id;
  if not found then raise exception 'not_found'; end if;

  -- عقد لكل وحدة: عدد الوحدات المقبولة في الطلب.
  select count(*) into v_multi
    from public.quote_versions qv
    join public.quotes q on q.id = qv.quote_id
   where q.request_id = p_request_id and qv.status = 'accepted';

  if p_quote_id is not null then
    -- إصدار لوحدة محددة: لازم يكون ليها عرض مقبول.
    if not exists (
      select 1 from public.quote_versions qv
       where qv.quote_id = p_quote_id and qv.status = 'accepted'
    ) then
      raise exception 'quote_not_accepted: الوحدة دي مالهاش عرض مقبول — مفيش عقد يتصدر.'
        using errcode = '22023';
    end if;
  elsif v_multi = 0 then
    raise exception 'no_accepted_offer: مفيش عرض مقبول — مفيش عقد يتصدر.'
      using errcode = '22023';
  end if;

  for v_offer in
    select qv.*
      from public.quote_versions qv
      join public.quotes q on q.id = qv.quote_id
     where q.request_id = p_request_id
       and qv.status = 'accepted'
       and (p_quote_id is null or qv.quote_id = p_quote_id)
     order by q.created_at, qv.version_no
  loop
    v_idx := v_idx + 1;

    select * into v_existing from public.order_contracts
      where request_id = p_request_id and quote_id = v_offer.quote_id;

    -- عقد موقّع = مستند متجمّد، ميتغيرش أبدًا.
    if v_existing.id is not null and v_existing.signed_at is not null then
      v_ids := v_ids || to_jsonb(v_existing.id);
      continue;
    end if;

    -- المقدم بياخده من خطة العرض؛ ولو فيه مقدم مدفوع لنفس نسخة العرض
    -- رقمه هو الأدق.
    select coalesce(sum(amount_egp) filter (where kind = 'deposit'), 0)
      into v_deposit from public.order_payments
      where request_id = p_request_id
        and state = 'paid'
        and quote_version_id = v_offer.id;
    v_deposit := coalesce(nullif(v_offer.deposit_egp, 0), nullif(v_deposit, 0), 0);

    v_total := round(v_offer.total)::int;

    select string_agg(qi.title, ' + ' order by qi.sort)
      into v_product from public.quote_items qi where qi.version_id = v_offer.id;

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

    -- رقم العقد: رقم الطلب لما تبقى وحدة واحدة، وبيتضاف عليه رقم الوحدة
    -- لما يبقى في أكتر من عقد عشان الرقمين مايتلخبطوش.
    v_num := 'CT-' || coalesce(v_req.order_number, upper(substr(
      replace(p_request_id::text, '-', ''), 1, 6)));
    if v_multi > 1 then
      select nullif(btrim(coalesce(q.room_key, '')), '') into v_room
        from public.quotes q where q.id = v_offer.quote_id;
      v_num := v_num || '-' || coalesce(v_room, v_idx::text);
    end if;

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
      v_ids := v_ids || to_jsonb(v_existing.id);
    else
      insert into public.order_contracts (
        request_id, quote_id, quote_version_id, contract_number, total_egp,
        deposit_egp, balance_egp, product_line_ar, lead_days, delivery_date,
        warranty_months, replacement_days, terms_ar)
      values (
        p_request_id, v_offer.quote_id, v_offer.id, v_num, v_total,
        round(v_deposit)::int, greatest(0, v_total - round(v_deposit)::int),
        coalesce(v_product, 'طلب مخصص'),
        v_lead,
        current_date + v_lead,
        v_warranty,
        v_replacement,
        coalesce(nullif(v_offer.terms_accepted_text, ''),
                 public._config_text('quote_terms_ar'))
      ) returning id into v_existing.id;
      v_ids := v_ids || to_jsonb(v_existing.id);
    end if;
  end loop;

  update public.requests
     set warranty_months = (
       select max(oc.warranty_months) from public.order_contracts oc
        where oc.request_id = p_request_id)
   where id = p_request_id
     and coalesce(warranty_months, 0) <> coalesce((
       select max(oc.warranty_months) from public.order_contracts oc
        where oc.request_id = p_request_id), 0);

  return json_build_object(
    'contracts', v_ids,
    'count', jsonb_array_length(v_ids),
    'id', v_ids->>0);
end $function$;

grant execute on function public.issue_order_contract(uuid, uuid) to authenticated, service_role;
