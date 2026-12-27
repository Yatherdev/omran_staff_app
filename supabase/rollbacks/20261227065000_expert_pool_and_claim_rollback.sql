-- Rollback of 20261227065000_expert_pool_and_claim.sql
-- Drops the two claim triggers, drops the trigger function, and restores
-- staff_owns_request() without the shared-pool branch.
-- Orders already claimed keep their assigned_expert_id; set it back to null by
-- hand if that is what you want.

drop trigger if exists claim_quote_owner on public.quotes;
drop trigger if exists claim_quote_version_owner on public.quote_versions;
drop function if exists public._claim_request_on_quote();

create or replace function public.staff_owns_request(p_request_id uuid)
returns boolean
language sql
stable
security definer
set search_path = 'public'
as $fn$
  select exists (
    select 1
      from public.requests r
     where r.id = p_request_id
       and (
         r.assigned_expert_id = auth.uid()
         or r.assigned_staff_id = auth.uid()
         or exists (select 1 from public.quotes q
                     where q.request_id = r.id and q.created_by = auth.uid())
         or exists (select 1 from public.quote_versions v
                     join public.quotes q2 on q2.id = v.quote_id
                    where q2.request_id = r.id and v.created_by = auth.uid())
         or exists (select 1 from public.order_stages s
                     where s.request_id = r.id and s.created_by = auth.uid())
         or exists (select 1 from public.production_stages ps
                     where ps.request_id = r.id and ps.created_by = auth.uid())
       )
  );
$fn$;
