-- التقارير: تجميع الدفعات في القاعدة بدل ما التطبيق يقرا ٥٠٠ صف ويجمعها.
--
-- قبل كده managerReportPaymentsProvider كانت بتقرا أول ٥٠٠ دفعة بس وبتجمع
-- في التطبيق — أول ما الدفعات تعدّي ٥٠٠ الرقم بيبقى ناقص من غير ما حد
-- ياخد باله. الدالة دي بترجّع نفس الأرقام محسوبة على كل الصفوف:
--   rows_total  عدد الدفعات
--   paid_total  مجموع اللي اتحصّل (state = 'paid')
--   due_total   مجموع المستحق (state = 'due')
--   by_method   المحصّل لكل طريقة دفع
--   by_month    المحصّل لكل شهر (paid_at وإلا created_at)
--   recent      آخر ٢٠ دفعة (نفس الأعمدة اللي الشاشة كانت بتقراها)
--
-- الصلاحية: is_staff() زي سياسة قراءة order_payments بالظبط — مفيش دور
-- كان بيشوف التقارير واتقفل عليه.

create or replace function public.staff_report_payments()
returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v jsonb;
begin
  if auth.uid() is null then raise exception 'not_signed_in'; end if;
  if not public.is_staff() then raise exception 'forbidden'; end if;

  select jsonb_build_object(
    'rows_total', (select count(*) from public.order_payments),
    'paid_total', (
      select coalesce(sum(amount_egp), 0)
        from public.order_payments where state = 'paid'),
    'due_total', (
      select coalesce(sum(amount_egp), 0)
        from public.order_payments where state = 'due'),
    'by_method', (
      select coalesce(jsonb_object_agg(t.method, t.total), '{}'::jsonb)
        from (
          select coalesce(nullif(btrim(method), ''), '—') as method,
                 sum(amount_egp) as total
            from public.order_payments
           where state = 'paid'
           group by 1
        ) t),
    'by_month', (
      select coalesce(jsonb_object_agg(t.month, t.total), '{}'::jsonb)
        from (
          select to_char(coalesce(paid_at, created_at), 'YYYY-MM') as month,
                 sum(amount_egp) as total
            from public.order_payments
           where state = 'paid'
           group by 1
        ) t),
    'recent', (
      select coalesce(jsonb_agg(to_jsonb(p)), '[]'::jsonb)
        from (
          select amount_egp, state, method, paid_at, created_at
            from public.order_payments
           order by created_at desc
           limit 20
        ) p)
  ) into v;

  return v;
end;
$function$;

revoke all on function public.staff_report_payments() from public;
revoke all on function public.staff_report_payments() from anon;
grant execute on function public.staff_report_payments() to authenticated;
