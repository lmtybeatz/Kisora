create or replace function private.is_kisora_conversation_member(p_conversation_id uuid,p_user_id uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists(
    select 1 from public.conversation_members cm
    where cm.conversation_id=p_conversation_id and cm.user_id=p_user_id
  );
$$;
revoke all on function private.is_kisora_conversation_member(uuid,uuid) from public,anon;
grant execute on function private.is_kisora_conversation_member(uuid,uuid) to authenticated;

drop policy if exists "members can read their own membership rows" on public.conversation_members;
create policy "members can read participants in their conversations"
on public.conversation_members for select to authenticated
using (private.is_kisora_conversation_member(conversation_id,(select auth.uid())) or (select is_admin()));