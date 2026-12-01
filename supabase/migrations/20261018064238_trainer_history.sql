-- Apply through the Supabase SQL editor or migrations CLI.
create table if not exists public.trainer_history (
    user_id uuid primary key references auth.users(id) on delete cascade,
    payload jsonb not null check (jsonb_typeof(payload) = 'object'),
    updated_at timestamptz not null default now()
);
alter table public.trainer_history enable row level security;
revoke all on public.trainer_history from anon;
grant select, insert, update, delete on public.trainer_history to authenticated;
create policy "Read own history" on public.trainer_history for select to authenticated using ((select auth.uid()) = user_id);
create policy "Insert own history" on public.trainer_history for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "Update own history" on public.trainer_history for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "Delete own history" on public.trainer_history for delete to authenticated using ((select auth.uid()) = user_id);
