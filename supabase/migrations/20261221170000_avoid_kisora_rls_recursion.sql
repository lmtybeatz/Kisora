create or replace function private.is_kisora_verified_active_user(p_user_id uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists(select 1 from public.profiles p where p.id=p_user_id and p.is_active and p.verification_status='verified');
$$;
revoke all on function private.is_kisora_verified_active_user(uuid) from public,anon;
grant execute on function private.is_kisora_verified_active_user(uuid) to authenticated;

drop policy if exists "verified members can read participants in their conversations" on public.conversation_members;
create policy "verified members can read participants in their conversations"
on public.conversation_members for select to authenticated
using (
  (private.is_kisora_conversation_member(conversation_id,(select auth.uid()))
   and private.is_kisora_verified_active_user((select auth.uid())))
  or (select is_admin())
);