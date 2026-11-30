-- Run once in a NEW Supabase project. Do not run against the old website database.
begin;
create table public.profiles (
 id bigint generated always as identity primary key,
 auth_id uuid unique not null references auth.users(id) on delete cascade,
 fname text not null default '', lname text not null default '', email text not null,
 phone text not null default '', role text not null default 'customer' check(role in ('customer','admin'))
);
create table public.stylists (
 id bigint generated always as identity primary key, name text not null, specialty text not null,
 bio text not null default '', avatar text not null default '', rating numeric not null default 5 check(rating between 0 and 5),
 experience_years integer not null default 0 check(experience_years >= 0)
);
create table public.services (
 id bigint generated always as identity primary key, name text not null, description text not null default '',
 price numeric(10,2) not null check(price >= 0), duration_minutes integer not null check(duration_minutes > 0)
);
create table public.bookings (
 id bigint generated always as identity primary key,
 user_id bigint not null references public.profiles(id) on delete cascade,
 stylist_id bigint not null references public.stylists(id), service_id bigint not null references public.services(id),
 date date not null, time time not null, note text not null default '',
 status text not null default 'pending' check(status in ('pending','confirmed','completed','cancelled')),
 price numeric(10,2) not null, duration_minutes integer not null, created_at timestamptz not null default now()
);
create function public.handle_new_user() returns trigger language plpgsql security definer set search_path = '' as $$
begin
 insert into public.profiles(auth_id,fname,lname,email,phone)
 values(new.id,coalesce(new.raw_user_meta_data->>'fname',''),coalesce(new.raw_user_meta_data->>'lname',''),new.email,coalesce(new.raw_user_meta_data->>'phone',''));
 return new;
end; $$;
create trigger nextopia_new_user after insert on auth.users for each row execute function public.handle_new_user();
create function public.my_profile_id() returns bigint language sql stable security definer set search_path = '' as $$ select id from public.profiles where auth_id = auth.uid() $$;
create function public.is_admin() returns boolean language sql stable security definer set search_path = '' as $$ select exists(select 1 from public.profiles where auth_id = auth.uid() and role='admin') $$;
revoke all on function public.my_profile_id(), public.is_admin() from public;
grant execute on function public.my_profile_id(), public.is_admin() to authenticated;
-- Prevent overlapping bookings even for different start times.
-- GiST exclusion constraint enforces this atomically.
create extension if not exists btree_gist with schema extensions;
set local search_path = public, extensions;
alter table public.bookings add constraint no_overlapping_appointments exclude using gist
 (stylist_id with =, tsrange(date + time, date + time + duration_minutes * interval '1 minute','[)') with &&)
 where (status in ('pending','confirmed'));
create function public.guard_booking() returns trigger language plpgsql security definer set search_path = '' as $$
begin
 if TG_OP = 'INSERT' then
   if not public.is_admin() then new.user_id := public.my_profile_id(); new.status := 'pending'; end if;
 elsif TG_OP = 'UPDATE' then
   if new.user_id <> old.user_id then raise exception 'Cannot change booking owner'; end if;
   if not public.is_admin() then
     if old.status not in ('pending','confirmed') then raise exception 'This booking cannot be changed'; end if;
     if new.status not in (old.status,'cancelled') then raise exception 'Only admin can change status'; end if;
     if new.status <> 'cancelled' and (new.date,new.time,new.stylist_id,new.service_id) is distinct from (old.date,old.time,old.stylist_id,old.service_id) then new.status := 'pending'; end if;
   end if;
   new.price := old.price; new.duration_minutes := old.duration_minutes;
 end if;
 if TG_OP = 'INSERT' then
   select s.price,s.duration_minutes into new.price,new.duration_minutes from public.services s where s.id=new.service_id;
 elsif new.service_id <> old.service_id then
   select s.price,s.duration_minutes into new.price,new.duration_minutes from public.services s where s.id=new.service_id;
 end if;
 if new.status in ('pending','confirmed') then
   if TG_OP='INSERT' or (new.date,new.time,new.stylist_id,new.service_id,new.status) is distinct from (old.date,old.time,old.stylist_id,old.service_id,old.status) then
     if new.date + new.time <= timezone('Asia/Bangkok',now()) then raise exception 'Choose a future appointment'; end if;
     if new.time < time '10:00' or new.time > time '18:00' then raise exception 'Choose a slot between 10:00 and 18:00'; end if;
   end if;
 end if;
 return new;
end; $$;
create trigger nextopia_guard_booking before insert or update on public.bookings for each row execute function public.guard_booking();
alter table public.profiles enable row level security;
alter table public.stylists enable row level security;
alter table public.services enable row level security;
alter table public.bookings enable row level security;
revoke all on public.profiles,public.stylists,public.services,public.bookings from anon,authenticated;
grant select on public.stylists,public.services to anon,authenticated;
grant insert,update,delete on public.stylists,public.services to authenticated;
grant select on public.profiles to authenticated;
grant update(fname,lname,phone) on public.profiles to authenticated;
grant select,delete on public.bookings to authenticated;
grant insert(user_id,stylist_id,service_id,date,time,note,status), update(stylist_id,service_id,date,time,note,status) on public.bookings to authenticated;
grant usage,select on all sequences in schema public to authenticated;
create policy profile_read on public.profiles for select to authenticated using(auth_id=auth.uid() or public.is_admin());
create policy profile_edit on public.profiles for update to authenticated using(auth_id=auth.uid()) with check(auth_id=auth.uid());
create policy stylist_read on public.stylists for select to anon,authenticated using(true);
create policy stylist_admin on public.stylists for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy service_read on public.services for select to anon,authenticated using(true);
create policy service_admin on public.services for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy booking_read on public.bookings for select to authenticated using(user_id=public.my_profile_id() or public.is_admin());
create policy booking_create on public.bookings for insert to authenticated with check(user_id=public.my_profile_id() and status='pending');
create policy booking_edit on public.bookings for update to authenticated using(user_id=public.my_profile_id() or public.is_admin()) with check(user_id=public.my_profile_id() or public.is_admin());
create policy booking_delete on public.bookings for delete to authenticated using(public.is_admin() or (user_id=public.my_profile_id() and status in ('cancelled','completed')));
create view public.booking_details with (security_invoker=true) as
 select b.*, st.name as stylist_name, s.name as service_name, concat_ws(' ',p.fname,p.lname) as customer_name
 from public.bookings b join public.stylists st on st.id=b.stylist_id join public.services s on s.id=b.service_id join public.profiles p on p.id=b.user_id;
revoke all on public.booking_details from anon,authenticated;
grant select on public.booking_details to authenticated;
insert into public.stylists (name,specialty,bio,avatar,rating,experience_years) values ('Ploy Chaiyaporn','Color & Balayage','Ploy turns inspiration photos into soft, lived-in color. Known for seamless balayage and gentle blondes.','https://i.pravatar.cc/400?img=47',4.9,8);
insert into public.stylists (name,specialty,bio,avatar,rating,experience_years) values ('Nat Thanakorn','Men''s Cuts & Fades','Precise fades, classic scissor cuts and beard shaping. Nat keeps it sharp and low-maintenance.','https://i.pravatar.cc/400?img=12',4.8,6);
insert into public.stylists (name,specialty,bio,avatar,rating,experience_years) values ('June Rattana','Keratin & Treatments','June specialises in smoothing treatments and repairing damaged hair so it feels healthy again.','https://i.pravatar.cc/400?img=45',4.7,10);
insert into public.stylists (name,specialty,bio,avatar,rating,experience_years) values ('Ton Phuwadol','Styling & Bridal','Updos, waves and event styling. Ton has styled hundreds of weddings and graduation days.','https://i.pravatar.cc/400?img=33',4.9,12);
insert into public.stylists (name,specialty,bio,avatar,rating,experience_years) values ('Fah Kanokwan','Cuts & Layers','Face-framing layers, bobs and curtain bangs. Fah designs cuts that are easy to style at home.','https://i.pravatar.cc/400?img=44',4.6,4);
insert into public.services (name,description,price,duration_minutes) values ('Haircut & Style','Consultation, wash, precision cut and blow-dry.',450,60);
insert into public.services (name,description,price,duration_minutes) values ('Men''s Cut','Clipper or scissor cut with a hot-towel finish.',300,45);
insert into public.services (name,description,price,duration_minutes) values ('Hair Coloring','Single-process color from roots to ends, includes toner.',1800,120);
insert into public.services (name,description,price,duration_minutes) values ('Balayage','Hand-painted highlights for a natural sun-kissed look.',3500,180);
insert into public.services (name,description,price,duration_minutes) values ('Keratin Treatment','Smoothing treatment that reduces frizz for up to 3 months.',2500,150);
insert into public.services (name,description,price,duration_minutes) values ('Event Styling','Updo or waves for weddings, parties and graduation.',1200,75);
commit;
