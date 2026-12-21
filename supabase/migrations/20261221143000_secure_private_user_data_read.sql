CREATE POLICY "users can read their own private data"
ON private.user_private_data
FOR SELECT
TO authenticated
USING (user_id = (SELECT auth.uid()));
