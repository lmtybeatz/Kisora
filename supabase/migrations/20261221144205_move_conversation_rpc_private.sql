create or replace function private.create_direct_conversation(p_other_user uuid)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_me uuid := auth.uid(); v_conversation uuid; v_pair_key text;
begin
  if v_me is null then raise exception 'Authentication required'; end if;
  if p_other_user is null or p_other_user = v_me then raise exception 'Invalid recipient'; end if;
  if not exists(select 1 from public.profiles p where p.id=v_me and p.is_active and p.verification_status='verified') then
    raise exception 'Your account must be active and verified to message';
  end if;
  if not exists(select 1 from public.profiles p where p.id=p_other_user and p.is_active and p.verification_status='verified' and p.visibility='members') then
    raise exception 'This member is not available for new conversations';
  end if;
  if exists(select 1 from public.blocks b where (b.blocker_id=v_me and b.blocked_id=p_other_user) or (b.blocker_id=p_other_user and b.blocked_id=v_me)) then
    raise exception 'Conversation unavailable';
  end if;
  v_pair_key:=least(v_me::text,p_other_user::text)||':'||greatest(v_me::text,p_other_user::text);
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
grant usage on schema private to authenticated;
revoke all on function private.create_direct_conversation(uuid) from public,anon;
grant execute on function private.create_direct_conversation(uuid) to authenticated;

create or replace function public.create_direct_conversation(p_other_user uuid)
returns uuid language sql security invoker set search_path = ''
as $$ select private.create_direct_conversation(p_other_user); $$;
revoke all on function public.create_direct_conversation(uuid) from public,anon;
grant execute on function public.create_direct_conversation(uuid) to authenticated;