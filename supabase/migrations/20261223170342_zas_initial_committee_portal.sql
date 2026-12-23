-- Zion Apostolic Swaziland Church of South Africa – eMbalenhle Branch
-- Supabase/PostgreSQL schema. The PowerShell deployment kit applies this as a timestamped Supabase CLI migration.
-- IMPORTANT: keep RLS enabled. Never expose the service-role key in the browser.

create extension if not exists pgcrypto;

create table if not exists public.committee_members (
  id uuid primary key default gen_random_uuid(),
  member_name text not null unique,
  committee_position text not null,
  department text not null,
  phone text,
  access_role text not null default 'member' check (access_role in ('president','secretary','finance','oversight','member')),
  auth_user_id uuid unique references auth.users(id) on delete set null,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

insert into public.committee_members (member_name, committee_position, department, phone, access_role) values
('Demo Member 01','Demo Secretary','Administration, Records & Communications',null,'secretary'),
('Demo Member 02','Demo Finance Officer','Finance & Treasury Management',null,'finance'),
('Demo Member 03','Demo Financial Oversight','Financial Oversight & Budget Control',null,'oversight'),
('Demo Member 04','Demo Department Delegate','Transport, Trips & Logistics',null,'member'),
('Demo Member 05','Demo Department Delegate','Property, Maintenance & Repairs',null,'member'),
('Demo Member 06','Demo Department Delegate','Programmes & Events',null,'member'),
('Demo Member 07','Demo Department Delegate','Church Uniform & Regalia',null,'member'),
('Demo Member 08','Demo Department Delegate','Purchasing, Supplies & Inventory',null,'member'),
('Demo Member 09','Demo President','Leadership, Governance & Church Affairs',null,'president')
on conflict (member_name) do update set
  committee_position=excluded.committee_position,
  department=excluded.department,
  phone=excluded.phone,
  access_role=excluded.access_role;

create or replace function public.current_committee_member_id()
returns uuid language sql stable security definer set search_path=public
as $$ select id from public.committee_members where auth_user_id=auth.uid() and active=true limit 1 $$;

create or replace function public.has_committee_role(allowed_roles text[])
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.committee_members where auth_user_id=auth.uid() and active=true and access_role=any(allowed_roles)) $$;

create or replace function public.is_committee_member()
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.committee_members where auth_user_id=auth.uid() and active=true) $$;

create table if not exists public.resolutions (
  id uuid primary key default gen_random_uuid(),
  resolution_ref text not null unique,
  meeting_date date not null,
  title text not null,
  related_request_ref text,
  outcome text not null check (outcome in ('Approved','Rejected','Deferred','Noted')),
  recorded_by uuid not null references public.committee_members(id),
  attachment_path text,
  created_at timestamptz not null default now()
);

create table if not exists public.expenditure_requests (
  id uuid primary key default gen_random_uuid(),
  request_ref text not null unique,
  department text not null,
  owner_member_id uuid not null references public.committee_members(id),
  amount numeric(14,2) not null check (amount > 0),
  required_date date,
  purpose text not null,
  supplier text,
  quotation_ref text,
  attachment_path text,
  status text not null default 'Pending' check (status in ('Pending','Approved','Rejected','Paid','Cancelled')),
  decision_resolution_ref text references public.resolutions(resolution_ref),
  decision_note text,
  submitted_by uuid not null references public.committee_members(id),
  created_at timestamptz not null default now(),
  decided_at timestamptz
);

create table if not exists public.expenditure_votes (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.expenditure_requests(id) on delete restrict,
  member_id uuid not null references public.committee_members(id),
  vote text not null check (vote in ('Approve','Reject','Abstain')),
  comment text,
  created_at timestamptz not null default now(),
  unique(request_id, member_id)
);

create table if not exists public.opening_balances (
  id uuid primary key default gen_random_uuid(),
  statement_date date not null,
  amount numeric(14,2) not null check (amount >= 0),
  statement_reference text not null,
  statement_path text,
  recorded_by uuid not null references public.committee_members(id),
  verified_by uuid references public.committee_members(id),
  verified_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.financial_entries (
  id uuid primary key default gen_random_uuid(),
  entry_date date not null,
  entry_type text not null check (entry_type in ('Income','Bank Credit Adjustment','Bank Debit Adjustment')),
  amount numeric(14,2) not null check (amount > 0),
  description text not null,
  reference text not null,
  attachment_path text,
  recorded_by uuid not null references public.committee_members(id),
  verified_by uuid references public.committee_members(id),
  verified_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.expenditure_requests(id) on delete restrict,
  payment_date date not null,
  amount numeric(14,2) not null check (amount > 0),
  payment_reference text not null,
  attachment_path text,
  recorded_by uuid not null references public.committee_members(id),
  verified_by uuid references public.committee_members(id),
  verified_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.departmental_tasks (
  id uuid primary key default gen_random_uuid(),
  task_ref text not null unique,
  department text not null,
  title text not null,
  description text,
  assigned_to uuid not null references public.committee_members(id),
  due_date date,
  priority text not null default 'Normal' check (priority in ('Normal','High','Urgent')),
  approved_budget numeric(14,2) not null default 0 check (approved_budget >= 0),
  resolution_ref text not null references public.resolutions(resolution_ref),
  status text not null default 'Open' check (status in ('Open','In Progress','Completed','On Hold')),
  created_by uuid not null references public.committee_members(id),
  created_at timestamptz not null default now(),
  completed_at timestamptz
);

create table if not exists public.departmental_reports (
  id uuid primary key default gen_random_uuid(),
  report_year integer not null check (report_year between 2020 and 2100),
  report_quarter integer not null check (report_quarter between 1 and 4),
  department text not null,
  completed_work text not null,
  issues_and_risks text,
  next_quarter_plan text,
  attachment_path text,
  submitted_by uuid not null references public.committee_members(id),
  created_at timestamptz not null default now(),
  unique(report_year, report_quarter, department)
);

create table if not exists public.audit_log (
  id bigint generated always as identity primary key,
  table_name text not null,
  record_id text,
  action text not null,
  actor_member_id uuid references public.committee_members(id),
  changed_at timestamptz not null default now(),
  old_data jsonb,
  new_data jsonb
);

-- Immutable audit entries are created by database triggers.
create or replace function public.audit_row_change()
returns trigger language plpgsql security definer set search_path=public
as $$
declare v_id text; v_actor uuid;
begin
  v_actor := public.current_committee_member_id();
  if TG_OP='DELETE' then v_id := coalesce(to_jsonb(OLD)->>'id', to_jsonb(OLD)->>'request_id');
    insert into public.audit_log(table_name,record_id,action,actor_member_id,old_data) values(TG_TABLE_NAME,v_id,TG_OP,v_actor,to_jsonb(OLD)); return OLD;
  elsif TG_OP='UPDATE' then v_id := coalesce(to_jsonb(NEW)->>'id', to_jsonb(NEW)->>'request_id');
    insert into public.audit_log(table_name,record_id,action,actor_member_id,old_data,new_data) values(TG_TABLE_NAME,v_id,TG_OP,v_actor,to_jsonb(OLD),to_jsonb(NEW)); return NEW;
  else v_id := coalesce(to_jsonb(NEW)->>'id', to_jsonb(NEW)->>'request_id');
    insert into public.audit_log(table_name,record_id,action,actor_member_id,new_data) values(TG_TABLE_NAME,v_id,TG_OP,v_actor,to_jsonb(NEW)); return NEW;
  end if;
end $$;

-- Business actions are performed through constrained database functions.
create or replace function public.finalize_expenditure_request(p_request_id uuid, p_decision text, p_resolution_ref text, p_note text default null)
returns void language plpgsql security definer set search_path=public
as $$
declare v_member uuid; v_resolution public.resolutions%rowtype; v_request public.expenditure_requests%rowtype;
begin
  if not public.has_committee_role(array['president','secretary']) then raise exception 'Only the President or Branch Secretary may record the formal committee decision.'; end if;
  if p_decision not in ('Approved','Rejected') then raise exception 'Decision must be Approved or Rejected.'; end if;
  select * into v_request from public.expenditure_requests where id=p_request_id and status='Pending' for update;
  if not found then raise exception 'Request not found or it is no longer pending.'; end if;
  v_member := public.current_committee_member_id();
  if v_request.submitted_by=v_member or v_request.owner_member_id=v_member then raise exception 'A person who submitted or owns the request cannot finalize its decision.'; end if;
  select * into v_resolution from public.resolutions where resolution_ref=p_resolution_ref;
  if not found then raise exception 'A previously recorded committee resolution reference is required.'; end if;
  if v_resolution.outcome <> p_decision then raise exception 'The referenced resolution outcome does not match this decision.'; end if;
  if v_resolution.related_request_ref is distinct from v_request.request_ref then raise exception 'The resolution must be specifically linked to this expenditure request reference.'; end if;
  update public.expenditure_requests set status=p_decision, decision_resolution_ref=p_resolution_ref, decision_note=p_note, decided_at=now() where id=p_request_id;
end $$;

create or replace function public.record_expenditure_payment(p_request_id uuid,p_payment_date date,p_amount numeric,p_payment_reference text,p_attachment_path text default null)
returns uuid language plpgsql security definer set search_path=public
as $$
declare v_member uuid; v_req public.expenditure_requests%rowtype; v_paid numeric; v_id uuid;
begin
  if not public.has_committee_role(array['finance']) then raise exception 'Only the Finance Director may record a bank payment.'; end if;
  if p_amount <= 0 then raise exception 'Payment amount must be positive.'; end if;
  select * into v_req from public.expenditure_requests where id=p_request_id and status='Approved' for update;
  if not found then raise exception 'Only an approved request can be paid.'; end if;
  select coalesce(sum(amount),0) into v_paid from public.payments where request_id=p_request_id;
  if v_paid + p_amount > v_req.amount then raise exception 'Payment total cannot exceed the approved request amount.'; end if;
  v_member := public.current_committee_member_id();
  insert into public.payments(request_id,payment_date,amount,payment_reference,attachment_path,recorded_by)
  values(p_request_id,p_payment_date,p_amount,p_payment_reference,p_attachment_path,v_member) returning id into v_id;
  return v_id;
end $$;

create or replace function public.verify_financial_record(p_table text,p_record_id uuid)
returns void language plpgsql security definer set search_path=public
as $$
declare v_member uuid; v_request_id uuid; v_expected numeric; v_verified_total numeric;
begin
  if not public.has_committee_role(array['oversight','president']) then raise exception 'Only Financial Oversight or the President may verify a financial record.'; end if;
  v_member := public.current_committee_member_id();
  if p_table='opening_balances' then
    update public.opening_balances set verified_by=v_member,verified_at=now() where id=p_record_id and verified_by is null and recorded_by <> v_member;
  elsif p_table='financial_entries' then
    update public.financial_entries set verified_by=v_member,verified_at=now() where id=p_record_id and verified_by is null and recorded_by <> v_member;
  elsif p_table='payments' then
    select request_id into v_request_id from public.payments where id=p_record_id;
    update public.payments set verified_by=v_member,verified_at=now() where id=p_record_id and verified_by is null and recorded_by <> v_member;
    if found then
      select amount into v_expected from public.expenditure_requests where id=v_request_id;
      select coalesce(sum(amount),0) into v_verified_total from public.payments where request_id=v_request_id and verified_by is not null;
      if v_verified_total >= v_expected then update public.expenditure_requests set status='Paid' where id=v_request_id and status='Approved'; end if;
    end if;
  else raise exception 'Unsupported financial record type.';
  end if;
  if not found then raise exception 'Record not found or already verified.'; end if;
end $$;


create or replace function public.update_task_status(p_task_id uuid,p_status text)
returns void language plpgsql security definer set search_path=public
as $$
declare v_task public.departmental_tasks%rowtype; v_member uuid;
begin
  if p_status not in ('Open','In Progress','Completed','On Hold') then raise exception 'Unsupported task status.'; end if;
  v_member := public.current_committee_member_id();
  select * into v_task from public.departmental_tasks where id=p_task_id for update;
  if not found then raise exception 'Task not found.'; end if;
  if v_task.assigned_to <> v_member and not public.has_committee_role(array['secretary','president']) then raise exception 'Only the assigned delegate, Secretary or President may update this task.'; end if;
  update public.departmental_tasks set status=p_status, completed_at=case when p_status='Completed' then now() else null end where id=p_task_id;
end $$;


create or replace function public.validate_task_resolution()
returns trigger language plpgsql security definer set search_path=public
as $$
declare v_outcome text;
begin
  select outcome into v_outcome from public.resolutions where resolution_ref=new.resolution_ref;
  if v_outcome is null then raise exception 'A recorded committee resolution is required before a task can be assigned.'; end if;
  if new.approved_budget > 0 and v_outcome <> 'Approved' then raise exception 'A task with a budget commitment requires an Approved committee resolution.'; end if;
  if new.approved_budget = 0 and v_outcome not in ('Approved','Noted') then raise exception 'Task allocation requires an Approved or Noted committee resolution.'; end if;
  return new;
end $$;

drop trigger if exists trg_validate_task_resolution on public.departmental_tasks;
create trigger trg_validate_task_resolution before insert on public.departmental_tasks for each row execute function public.validate_task_resolution();

-- Row-level security
alter table public.committee_members enable row level security;
alter table public.resolutions enable row level security;
alter table public.expenditure_requests enable row level security;
alter table public.expenditure_votes enable row level security;
alter table public.opening_balances enable row level security;
alter table public.financial_entries enable row level security;
alter table public.payments enable row level security;
alter table public.departmental_tasks enable row level security;
alter table public.departmental_reports enable row level security;
alter table public.audit_log enable row level security;

drop policy if exists "committee members can view active directory" on public.committee_members;
create policy "committee members can view active directory" on public.committee_members for select to authenticated using (public.is_committee_member());
drop policy if exists "committee can view resolutions" on public.resolutions;
create policy "committee can view resolutions" on public.resolutions for select to authenticated using (public.is_committee_member());
drop policy if exists "secretary or president creates resolutions" on public.resolutions;
create policy "secretary or president creates resolutions" on public.resolutions for insert to authenticated with check (public.has_committee_role(array['secretary','president']) and recorded_by=public.current_committee_member_id());
drop policy if exists "committee can view expenditure requests" on public.expenditure_requests;
create policy "committee can view expenditure requests" on public.expenditure_requests for select to authenticated using (public.is_committee_member());
drop policy if exists "committee can submit requests" on public.expenditure_requests;
create policy "committee can submit requests" on public.expenditure_requests for insert to authenticated with check (public.is_committee_member() and submitted_by=public.current_committee_member_id() and status='Pending' and decision_resolution_ref is null);
drop policy if exists "committee can view votes" on public.expenditure_votes;
create policy "committee can view votes" on public.expenditure_votes for select to authenticated using (public.is_committee_member());
drop policy if exists "member can cast own vote once" on public.expenditure_votes;
create policy "member can cast own vote once" on public.expenditure_votes for insert to authenticated with check (public.is_committee_member() and member_id=public.current_committee_member_id());
drop policy if exists "committee can view opening balances" on public.opening_balances;
create policy "committee can view opening balances" on public.opening_balances for select to authenticated using (public.is_committee_member());
drop policy if exists "finance can record opening balance" on public.opening_balances;
create policy "finance can record opening balance" on public.opening_balances for insert to authenticated with check (public.has_committee_role(array['finance']) and recorded_by=public.current_committee_member_id() and verified_by is null);
drop policy if exists "committee can view financial entries" on public.financial_entries;
create policy "committee can view financial entries" on public.financial_entries for select to authenticated using (public.is_committee_member());
drop policy if exists "finance can record income and adjustments" on public.financial_entries;
create policy "finance can record income and adjustments" on public.financial_entries for insert to authenticated with check (public.has_committee_role(array['finance']) and recorded_by=public.current_committee_member_id() and verified_by is null);
drop policy if exists "committee can view payments" on public.payments;
create policy "committee can view payments" on public.payments for select to authenticated using (public.is_committee_member());
drop policy if exists "committee can view departmental tasks" on public.departmental_tasks;
create policy "committee can view departmental tasks" on public.departmental_tasks for select to authenticated using (public.is_committee_member());
drop policy if exists "secretary or president creates approved tasks" on public.departmental_tasks;
create policy "secretary or president creates approved tasks" on public.departmental_tasks for insert to authenticated with check (public.has_committee_role(array['secretary','president']) and created_by=public.current_committee_member_id() and status='Open' and completed_at is null);
-- Task progress can only be changed through the constrained update_task_status function below.

drop policy if exists "committee can view departmental reports" on public.departmental_reports;
create policy "committee can view departmental reports" on public.departmental_reports for select to authenticated using (public.is_committee_member());
drop policy if exists "member submits own department report" on public.departmental_reports;
create policy "member submits own department report" on public.departmental_reports for insert to authenticated
with check (public.is_committee_member() and submitted_by=public.current_committee_member_id() and department=(select department from public.committee_members where id=public.current_committee_member_id()));
drop policy if exists "committee can view audit log" on public.audit_log;
create policy "committee can view audit log" on public.audit_log for select to authenticated using (public.is_committee_member());

-- No direct update or delete policies for ledger, decisions, payments or audit entries.
-- Corrections are expected to use append-only adjustment records and formal resolutions.

drop trigger if exists trg_resolutions_audit on public.resolutions;
create trigger trg_resolutions_audit after insert or update or delete on public.resolutions for each row execute function public.audit_row_change();
drop trigger if exists trg_requests_audit on public.expenditure_requests;
create trigger trg_requests_audit after insert or update or delete on public.expenditure_requests for each row execute function public.audit_row_change();
drop trigger if exists trg_votes_audit on public.expenditure_votes;
create trigger trg_votes_audit after insert or update or delete on public.expenditure_votes for each row execute function public.audit_row_change();
drop trigger if exists trg_opening_audit on public.opening_balances;
create trigger trg_opening_audit after insert or update or delete on public.opening_balances for each row execute function public.audit_row_change();
drop trigger if exists trg_entries_audit on public.financial_entries;
create trigger trg_entries_audit after insert or update or delete on public.financial_entries for each row execute function public.audit_row_change();
drop trigger if exists trg_payments_audit on public.payments;
create trigger trg_payments_audit after insert or update or delete on public.payments for each row execute function public.audit_row_change();
drop trigger if exists trg_tasks_audit on public.departmental_tasks;
create trigger trg_tasks_audit after insert or update or delete on public.departmental_tasks for each row execute function public.audit_row_change();
drop trigger if exists trg_departmental_reports_audit on public.departmental_reports;
create trigger trg_departmental_reports_audit after insert or update or delete on public.departmental_reports for each row execute function public.audit_row_change();

-- Private document repository. Members may read and upload; no one can delete files from the browser.
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('committee-documents','committee-documents',false,10485760,array['application/pdf','image/png','image/jpeg','application/msword','application/vnd.openxmlformats-officedocument.wordprocessingml.document'])
on conflict (id) do nothing;
drop policy if exists "committee reads private committee documents" on storage.objects;
create policy "committee reads private committee documents" on storage.objects for select to authenticated using (bucket_id='committee-documents' and public.is_committee_member());
drop policy if exists "committee uploads committee documents" on storage.objects;
create policy "committee uploads committee documents" on storage.objects for insert to authenticated with check (bucket_id='committee-documents' and public.is_committee_member());

-- Restrict security-definer helper/RPC execution to authenticated committee users.
revoke all on function public.current_committee_member_id() from public, anon;
revoke all on function public.has_committee_role(text[]) from public, anon;
revoke all on function public.is_committee_member() from public, anon;
revoke all on function public.finalize_expenditure_request(uuid,text,text,text) from public, anon;
revoke all on function public.record_expenditure_payment(uuid,date,numeric,text,text) from public, anon;
revoke all on function public.verify_financial_record(text,uuid) from public, anon;
revoke all on function public.update_task_status(uuid,text) from public, anon;

grant execute on function public.current_committee_member_id() to authenticated;
grant execute on function public.has_committee_role(text[]) to authenticated;
grant execute on function public.is_committee_member() to authenticated;

-- Grant RPC execution only to authenticated committee users; functions still check roles.
grant execute on function public.finalize_expenditure_request(uuid,text,text,text) to authenticated;
grant execute on function public.record_expenditure_payment(uuid,date,numeric,text,text) to authenticated;
grant execute on function public.verify_financial_record(text,uuid) to authenticated;
grant execute on function public.update_task_status(uuid,text) to authenticated;

-- Explicit API grants: RLS policies above remain the row-level security boundary.
grant usage on schema public to authenticated;
grant select on public.committee_members, public.resolutions, public.expenditure_requests,
  public.expenditure_votes, public.opening_balances, public.financial_entries,
  public.payments, public.departmental_tasks, public.departmental_reports, public.audit_log to authenticated;
grant insert on public.resolutions, public.expenditure_requests, public.expenditure_votes,
  public.opening_balances, public.financial_entries, public.departmental_tasks, public.departmental_reports to authenticated;
