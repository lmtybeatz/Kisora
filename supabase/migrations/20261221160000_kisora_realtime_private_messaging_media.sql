alter table public.messages add column if not exists media_object_name text;
alter table public.messages alter column body set default '';
alter table public.messages drop constraint if exists messages_body_check;
alter table public.messages add constraint messages_body_check
  check (char_length(body) between 0 and 5000 and (char_length(btrim(body)) > 0 or media_object_name is not null));

create or replace function public.create_direct_conversation(p_other_user uuid)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_me uuid := auth.uid(); v_conversation uuid; v_pair_key text;
begin
  if v_me is null then raise exception 'Authentication required'; end if;
  if p_other_user is null or p_other_user = v_me then raise exception 'Invalid recipient'; end if;
  if not exists (select 1 from public.profiles p where p.id=v_me and p.is_active and p.verification_status='verified') then
    raise exception 'Your account must be active and verified to message';
  end if;
  if not exists (select 1 from public.profiles p where p.id=p_other_user and p.is_active and p.verification_status='verified' and p.visibility='members') then
    raise exception 'This member is not available for new conversations';
  end if;
  if exists (select 1 from public.blocks b where (b.blocker_id=v_me and b.blocked_id=p_other_user) or (b.blocker_id=p_other_user and b.blocked_id=v_me)) then
    raise exception 'Conversation unavailable';
  end if;
  v_pair_key := least(v_me::text,p_other_user::text)||':'||greatest(v_me::text,p_other_user::text);
  perform pg_advisory_xact_lock(hashtextextended(v_pair_key,0));
  select c.id into v_conversation from public.conversations c
  where exists(select 1 from public.conversation_members a where a.conversation_id=c.id and a.user_id=v_me)
    and exists(select 1 from public.conversation_members b where b.conversation_id=c.id and b.user_id=p_other_user)
    and (select count(*) from public.conversation_members m where m.conversation_id=c.id)=2 limit 1;
  if v_conversation is null then
    insert into public.conversations(created_by) values(v_me) returning id into v_conversation;
    insert into public.conversation_members(conversation_id,user_id) values(v_conversation,v_me),(v_conversation,p_other_user);
  end if;
  return v_conversation;
end; $$;
revoke all on function public.create_direct_conversation(uuid) from public,anon;
grant execute on function public.create_direct_conversation(uuid) to authenticated;

drop policy if exists "conversation members can send messages" on public.messages;
create policy "verified conversation members can send messages" on public.messages for insert to authenticated
with check (
 sender_id=(select auth.uid())
 and exists(select 1 from public.conversation_members cm where cm.conversation_id=messages.conversation_id and cm.user_id=(select auth.uid()))
 and exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.is_active and p.verification_status='verified')
 and not exists(
   select 1 from public.conversation_members cm join public.blocks b
    on (b.blocker_id=(select auth.uid()) and b.blocked_id=cm.user_id)
    or (b.blocker_id=cm.user_id and b.blocked_id=(select auth.uid()))
   where cm.conversation_id=messages.conversation_id and cm.user_id<>(select auth.uid())
 )
 and not exists(
   select 1 from public.conversation_members cm join public.profiles p on p.id=cm.user_id
   where cm.conversation_id=messages.conversation_id and cm.user_id<>(select auth.uid())
     and (not p.is_active or p.verification_status<>'verified')
 )
 and (media_object_name is null or exists(
   select 1 from public.media_grants mg
   where mg.object_name=messages.media_object_name and mg.granted_by=(select auth.uid())
     and mg.granted_to in(select cm.user_id from public.conversation_members cm
       where cm.conversation_id=messages.conversation_id and cm.user_id<>(select auth.uid()))
     and (mg.expires_at is null or mg.expires_at>now())
 ))
);

create or replace function private.bump_kisora_conversation_timestamp()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
 update public.conversations set last_message_at=new.created_at where id=new.conversation_id;
 return new;
end; $$;
drop trigger if exists kisora_message_bump_conversation on public.messages;
create trigger kisora_message_bump_conversation after insert on public.messages
for each row execute function private.bump_kisora_conversation_timestamp();

do $$
begin
 if exists(select 1 from pg_publication where pubname='supabase_realtime')
 and not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='messages') then
  alter publication supabase_realtime add table public.messages;
 end if;
end $$;