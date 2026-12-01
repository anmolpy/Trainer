-- Remove inherited broad grants before granting only the row operations the app uses.
revoke all on public.trainer_history from anon, authenticated;
grant select, insert, update, delete on public.trainer_history to authenticated;
