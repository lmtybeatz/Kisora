REVOKE UPDATE ON TABLE public.profiles FROM anon, authenticated;
GRANT UPDATE (display_name, country, city, bio, interests, avatar_path, visibility) ON TABLE public.profiles TO authenticated;
COMMENT ON TABLE public.profiles IS 'KISORA member profiles. Verification and account-state fields are server/admin controlled.';
