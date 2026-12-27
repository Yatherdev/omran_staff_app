-- رجوع: التأخير يرجع كتابة مباشرة على order_stages زي الأول.
drop policy if exists stages_no_direct_update on public.order_stages;
drop function if exists public.staff_set_stage_schedule(uuid, date, text);
