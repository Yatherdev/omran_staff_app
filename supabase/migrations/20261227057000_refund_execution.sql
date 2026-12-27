-- الاسترداد: مطلوب → معتمد → منفّذ، والتنفيذ في جدول منفصل.
--
-- المشكلة: `order_refunds` كان مجرد سجل مبلغ وسبب. مفيش حالة، ومفيش مكان
-- للطريقة والمرجع والإثبات وتاريخ التنفيذ. يعني الاسترداد كان بيظهر «تم»
-- بمجرد ما حد يكتب صف، من غير أي دليل على إن الفلوس رجعت فعلًا.
--
-- الحل (كله إضافي):
--  * أعمدة حالة على `order_refunds`: requested/approved/rejected/executed
--    + approved_at/approved_by/reject_reason/executed_at.
--  * جدول جديد `order_refund_executions`: طريقة الاسترداد، المرجع، إثبات،
--    تاريخ التنفيذ، اللي نفّذه. صف واحد لكل استرداد.
--  * تريجر: مينفعش يتكتب تنفيذ لاسترداد مش معتمد، ومينفعش الاسترداد يتعلّم
--    «منفّذ» من غير صف تنفيذ.
--  * دالتين: `staff_approve_refund` و`staff_execute_refund`.
--
-- الأثر على البيانات القديمة: `order_refunds` فاضي (٠ صف وقت التطبيق)،
-- فإضافة الأعمدة مابتلمسش أي صف. لو ظهرت صفوف قديمة بعدين بتاخد
-- status='requested' تلقائيًا.
--
-- الرجوع: حذف الجدول والدالتين والتريجرات، وحذف الأعمدة المضافة.

alter table public.order_refunds
  add column if not exists status text not null default 'requested',
  add column if not exists approved_at timestamptz,
  add column if not exists approved_by uuid references public.profiles(id),
  add column if not exists reject_reason text,
  add column if not exists executed_at timestamptz;

alter table public.order_refunds
  drop constraint if exists order_refunds_status_check;
alter table public.order_refunds
  add constraint order_refunds_status_check
  check (status in ('requested','approved','rejected','executed'));

create table if not exists public.order_refund_executions (
  id uuid primary key default gen_random_uuid(),
  refund_id uuid not null unique references public.order_refunds(id) on delete restrict,
  method text not null,
  reference text not null,
  proof_path text,
  executed_on date not null,
  executed_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  constraint order_refund_exec_method_check check (length(btrim(method)) > 0),
  constraint order_refund_exec_reference_check check (length(btrim(reference)) > 0)
);

alter table public.order_refund_executions enable row level security;

drop policy if exists order_refund_exec_staff_read on public.order_refund_executions;
create policy order_refund_exec_staff_read on public.order_refund_executions
  for select using (public.is_staff());

-- تنفيذ لاسترداد مش معتمد = مرفوض.
create or replace function public.guard_refund_execution()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_refund public.order_refunds;
begin
  select * into v_refund from public.order_refunds where id = new.refund_id for update;
  if not found then
    raise exception 'refund_not_found' using errcode = 'P0002';
  end if;
  if v_refund.status <> 'approved' then
    raise exception 'refund_not_approved' using errcode = '22023';
  end if;
  if new.executed_on > current_date then
    raise exception 'refund_date_in_future' using errcode = '22023';
  end if;
  return new;
end
$function$;

drop trigger if exists trg_guard_refund_execution on public.order_refund_executions;
create trigger trg_guard_refund_execution
  before insert on public.order_refund_executions
  for each row execute function public.guard_refund_execution();

-- الاسترداد بيتعلّم «منفّذ» من صف التنفيذ بس.
create or replace function public.mark_refund_executed()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $function$
begin
  update public.order_refunds
     set status = 'executed', executed_at = now()
   where id = new.refund_id;
  return new;
end
$function$;

drop trigger if exists trg_mark_refund_executed on public.order_refund_executions;
create trigger trg_mark_refund_executed
  after insert on public.order_refund_executions
  for each row execute function public.mark_refund_executed();

-- مينفعش حد يقلب الحالة لـ«منفّذ» بإيده.
create or replace function public.guard_refund_status()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $function$
begin
  if new.status = 'executed' and old.status is distinct from 'executed' then
    if not exists (select 1 from public.order_refund_executions where refund_id = new.id) then
      raise exception 'refund_execution_required' using errcode = '22023';
    end if;
  end if;
  return new;
end
$function$;

drop trigger if exists trg_guard_refund_status on public.order_refunds;
create trigger trg_guard_refund_status
  before update on public.order_refunds
  for each row execute function public.guard_refund_status();

-- اعتماد أو رفض الاسترداد.
create or replace function public.staff_approve_refund(
  p_refund_id uuid,
  p_approve boolean,
  p_reason text default null
) returns json
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_refund public.order_refunds;
begin
  -- الفلوس اللي بترجع: مالك أو إدارة بس. الموظف العادي مايعتمدش استرداد.
  if not (public.has_role('owner') or public.has_role('management')) then
    raise exception 'forbidden';
  end if;

  select * into v_refund from public.order_refunds where id = p_refund_id for update;
  if not found then raise exception 'refund_not_found'; end if;
  if v_refund.status <> 'requested' then
    raise exception 'refund_not_pending';
  end if;

  if p_approve then
    update public.order_refunds
       set status = 'approved', approved_at = now(), approved_by = auth.uid()
     where id = p_refund_id;
  else
    if p_reason is null or length(btrim(p_reason)) = 0 then
      raise exception 'reason_required';
    end if;
    update public.order_refunds
       set status = 'rejected', reject_reason = btrim(p_reason), approved_by = auth.uid(),
           approved_at = now()
     where id = p_refund_id;
  end if;

  return json_build_object('id', p_refund_id, 'status',
    case when p_approve then 'approved' else 'rejected' end);
end
$function$;

-- تنفيذ الاسترداد: الطريقة والمرجع والتاريخ مطلوبين، والإثبات مستحسن.
create or replace function public.staff_execute_refund(
  p_refund_id uuid,
  p_method text,
  p_reference text,
  p_proof_path text,
  p_executed_on date
) returns json
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_refund public.order_refunds;
  v_id uuid;
begin
  -- الفلوس اللي بترجع: مالك أو إدارة بس. الموظف العادي مايعتمدش استرداد.
  if not (public.has_role('owner') or public.has_role('management')) then
    raise exception 'forbidden';
  end if;
  if p_method is null or length(btrim(p_method)) = 0 then
    raise exception 'refund_method_required';
  end if;
  if p_reference is null or length(btrim(p_reference)) = 0 then
    raise exception 'refund_reference_required';
  end if;
  if p_executed_on is null then
    raise exception 'refund_date_required';
  end if;

  select * into v_refund from public.order_refunds where id = p_refund_id for update;
  if not found then raise exception 'refund_not_found'; end if;
  if v_refund.status = 'executed' then
    raise exception 'refund_already_executed';
  end if;
  if v_refund.status <> 'approved' then
    raise exception 'refund_not_approved';
  end if;

  insert into public.order_refund_executions(
    refund_id, method, reference, proof_path, executed_on, executed_by)
  values (p_refund_id, btrim(p_method), btrim(p_reference), p_proof_path,
          p_executed_on, auth.uid())
  returning id into v_id;

  return json_build_object('id', v_id, 'refund_id', p_refund_id, 'status', 'executed');
end
$function$;
