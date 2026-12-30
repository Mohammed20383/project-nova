-- NOVA publishing: run this once in Supabase SQL Editor after the initial schema.
-- Safe for repeat runs: policies are dropped before being recreated.

-- Creators can view their own pending/rejected/approved submissions.
drop policy if exists "Creators can view their own games" on public.games;
create policy "Creators can view their own games"
on public.games for select
to authenticated
using (auth.uid() = owner_id);

-- Creators may delete only their own pending submissions.
drop policy if exists "Creators can delete pending games" on public.games;
create policy "Creators can delete pending games"
on public.games for delete
to authenticated
using (auth.uid() = owner_id and status = 'pending');

-- Allow creators to clean up files inside their own folder.
drop policy if exists "Creators delete own NOVA uploads" on storage.objects;
create policy "Creators delete own NOVA uploads"
on storage.objects for delete
to authenticated
using (
  bucket_id = 'nova-games'
  and (storage.foldername(name))[1] = auth.uid()::text
);

-- Keep the bucket private. Public game reads are authorized by the
-- storage policy that checks for an approved row in public.games.
update storage.buckets
set public = false,
    file_size_limit = 5242880,
    allowed_mime_types = array['text/html']
where id = 'nova-games';

-- REVIEW PROCESS (guardian/moderator only):
-- 1. Inspect a pending game in Table Editor -> public.games.
-- 2. Review the submitted HTML before approval.
-- 3. To approve one specific game, replace the UUID below and run:
-- update public.games set status = 'approved', updated_at = now()
-- where id = 'PASTE-GAME-UUID-HERE'::uuid and status = 'pending';
--
-- To reject:
-- update public.games set status = 'rejected', updated_at = now()
-- where id = 'PASTE-GAME-UUID-HERE'::uuid and status = 'pending';
--
-- Never add an approval policy to the public browser client.
-- Do not put a service-role/secret key in website code.
