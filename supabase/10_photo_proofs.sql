-- One optional proof photograph per completed assignment, stored privately.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('equify-proofs','equify-proofs',false,2097152,array['image/jpeg'])
on conflict (id) do nothing;

-- Membership is independently enforced by the assignments SELECT policy.
-- The exact path must be <assignment UUID>/proof.jpg; no user-provided folder
-- or household ID is taken on trust. The assignment remains the source of truth.
-- Prevent expensive casts of arbitrary paths; lookup by primary key.
create function equify_private.proof_assignment_id(p text) returns uuid
language sql immutable strict security invoker set search_path='' as $$
 select case when p ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/proof[.]jpg$'
 then split_part(p,'/',1)::uuid else null end;
$$;
revoke all on function equify_private.proof_assignment_id(text) from public,anon,authenticated;
grant execute on function equify_private.proof_assignment_id(text) to authenticated;

create policy equify_proof_read on storage.objects for select to authenticated
using (bucket_id='equify-proofs' and exists (
 select 1 from public.assignments a where a.id=equify_private.proof_assignment_id(name)
 and a.completed_at is not null and equify_private.is_member(a.household_id)
));
create policy equify_proof_insert on storage.objects for insert to authenticated
with check (bucket_id='equify-proofs' and exists (
 select 1 from public.assignments a where a.id=equify_private.proof_assignment_id(name)
 and a.completed_at is not null and a.user_id=(select auth.uid()) and equify_private.is_member(a.household_id)
));
create policy equify_proof_update on storage.objects for update to authenticated
using (bucket_id='equify-proofs' and exists (
 select 1 from public.assignments a where a.id=equify_private.proof_assignment_id(name)
 and a.completed_at is not null and a.user_id=(select auth.uid()) and equify_private.is_member(a.household_id)
))
with check (bucket_id='equify-proofs' and exists (
 select 1 from public.assignments a where a.id=equify_private.proof_assignment_id(name)
 and a.completed_at is not null and a.user_id=(select auth.uid()) and equify_private.is_member(a.household_id)
));
create policy equify_proof_delete on storage.objects for delete to authenticated
using (bucket_id='equify-proofs' and exists (
 select 1 from public.assignments a where a.id=equify_private.proof_assignment_id(name)
 and a.completed_at is not null and a.user_id=(select auth.uid()) and equify_private.is_member(a.household_id)
));
