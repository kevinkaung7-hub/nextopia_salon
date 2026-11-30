-- First create this account through the app or Authentication > Users.
-- Replace the email with YOUR admin account email, then run in SQL Editor.
update public.profiles set role='admin' where email='admin@nextopia.com';
select id,email,role from public.profiles where email='admin@nextopia.com';
