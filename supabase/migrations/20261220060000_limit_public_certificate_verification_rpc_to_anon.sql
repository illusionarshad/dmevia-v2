-- Certificate verification is intentionally public for token holders.
-- Authenticated users do not need a separate execution grant; the anon role
-- used by the public verification page is sufficient.
revoke execute on function public.learning_verify_certificate(uuid) from authenticated;
grant execute on function public.learning_verify_certificate(uuid) to anon;
