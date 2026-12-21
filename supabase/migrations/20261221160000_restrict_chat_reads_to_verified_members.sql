drop policy if exists "members can read own profile or verified active profiles" on public.profiles;
create policy "members can read visible verified profiles and their chat partners"
on public.profiles for select to authenticated
using (
  id=(select auth.uid())
  or (select is_admin())
  or (
    is_active and verification_status='verified'
    and not exists(
      select 1 from public.blocks b
      where (b.blocker_id=(select auth.uid()) and b.blocked_id=profiles.id)
         or (b.blocker_id=profiles.id and b.blocked_id=(select auth.uid()))
    )
    and (
      visibility='members'
      or exists(
        select 1 from public.conversation_members cm
        where cm.user_id=profiles.id
          and private.is_kisora_conversation_member(cm.conversation_id,(select auth.uid()))
      )
    )
  )
);

drop policy if exists "members can read participants in their conversations" on public.conversation_members;
create policy "verified members can read participants in their conversations"
on public.conversation_members for select to authenticated
using (
  (private.is_kisora_conversation_member(conversation_id,(select auth.uid()))
   and exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.is_active and p.verification_status='verified'))
  or (select is_admin())
);

drop policy if exists "members can read their conversations" on public.conversations;
create policy "verified members can read their conversations"
on public.conversations for select to authenticated
using (
  (private.is_kisora_conversation_member(id,(select auth.uid()))
   and exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.is_active and p.verification_status='verified'))
  or (select is_admin())
);

drop policy if exists "conversation members can read messages" on public.messages;
create policy "verified members can read messages"
on public.messages for select to authenticated
using (
  (
    private.is_kisora_conversation_member(conversation_id,(select auth.uid()))
    and exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.is_active and p.verification_status='verified')
    and not exists(
      select 1 from public.conversation_members cm join public.profiles p on p.id=cm.user_id
      where cm.conversation_id=messages.conversation_id and cm.user_id<>(select auth.uid())
        and (not p.is_active or p.verification_status<>'verified')
    )
  )
  or (select is_admin())
);

drop policy if exists "media grant participants can read grants" on public.media_grants;
create policy "verified media participants can read grants"
on public.media_grants for select to authenticated
using (
  (select is_admin())
  or (
    (granted_by=(select auth.uid()) or granted_to=(select auth.uid()))
    and (expires_at is null or expires_at>now())
    and exists(select 1 from public.profiles p where p.id=granted_by and p.is_active and p.verification_status='verified')
    and exists(select 1 from public.profiles p where p.id=granted_to and p.is_active and p.verification_status='verified')
  )
);