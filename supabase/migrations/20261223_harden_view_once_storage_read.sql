-- Block direct signing of view-once message objects until the recipient
-- has consumed the message through studentlink_consume_view_once.
DROP POLICY IF EXISTS "Conversation participants read message files" ON storage.objects;
CREATE POLICY "Conversation participants read message files" ON storage.objects FOR SELECT TO authenticated
USING(bucket_id='message-files' AND EXISTS(
  SELECT 1
  FROM public.messages m
  JOIN public.conversations c ON c.id=m.conversation_id
  WHERE m.attachment_path=objects.name
    AND c.id::text=(storage.foldername(name))[1]
    AND (c.user_a=(SELECT auth.uid()) OR c.user_b=(SELECT auth.uid()))
    AND (
      m.body NOT LIKE '[[view-once]] %'
      OR (
        m.sender_id <> (SELECT auth.uid())
        AND EXISTS(
          SELECT 1
          FROM public.message_view_once_opens o
          WHERE o.message_id=m.id
            AND o.opened_by=(SELECT auth.uid())
        )
      )
    )
));
