-- ChiChat core schema. Run in Supabase SQL Editor.
create extension if not exists pgcrypto;

create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end;
$$;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique,
  display_name text not null default 'New member',
  bio text not null default '',
  avatar_url text,
  cover_url text,
  website text,
  is_private boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint username_format check (username is null or username ~ '^[a-zA-Z0-9_]{3,24}$')
);

create table if not exists public.posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles(id) on delete cascade,
  body text not null default '',
  media_urls text[] not null default '{}',
  visibility text not null default 'public' check (visibility in ('public','followers','private')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint post_has_content check (length(trim(body)) > 0 or cardinality(media_urls) > 0)
);

create table if not exists public.follows (
  follower_id uuid not null references public.profiles(id) on delete cascade,
  following_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (follower_id, following_id),
  constraint no_self_follow check (follower_id <> following_id)
);

create table if not exists public.post_likes (
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

create table if not exists public.comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts(id) on delete cascade,
  author_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (length(trim(body)) between 1 and 4000),
  created_at timestamptz not null default now()
);

create table if not exists public.communities (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  name text not null check (length(trim(name)) between 2 and 80),
  slug text not null unique,
  description text not null default '',
  avatar_url text,
  is_private boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.community_members (
  community_id uuid not null references public.communities(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null default 'member' check (role in ('owner','moderator','member')),
  joined_at timestamptz not null default now(),
  primary key (community_id, user_id)
);

create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  is_group boolean not null default false,
  title text,
  created_by uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.conversation_members (
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  joined_at timestamptz not null default now(),
  last_read_at timestamptz,
  primary key (conversation_id, user_id)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (length(trim(body)) between 1 and 10000),
  attachment_url text,
  created_at timestamptz not null default now(),
  edited_at timestamptz
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.profiles(id) on delete cascade,
  actor_id uuid references public.profiles(id) on delete set null,
  type text not null check (type in ('follow','like','comment','message','community_invite','system')),
  entity_id uuid,
  message text not null default '',
  read_at timestamptz,
  created_at timestamptz not null default now()
);

-- Ledger tables are deliberately not writable by ordinary client sessions.
-- A regulated payment provider and trusted server-side webhook are required for real money.
create table if not exists public.wallets (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  currency char(3) not null default 'NGN',
  balance_minor bigint not null default 0 check (balance_minor >= 0),
  updated_at timestamptz not null default now()
);

create table if not exists public.wallet_transactions (
  id uuid primary key default gen_random_uuid(),
  wallet_user_id uuid not null references public.wallets(user_id) on delete cascade,
  type text not null check (type in ('deposit','withdrawal','transfer_in','transfer_out','refund')),
  amount_minor bigint not null check (amount_minor > 0),
  currency char(3) not null,
  status text not null default 'pending' check (status in ('pending','succeeded','failed','reversed')),
  provider_reference text unique,
  description text not null default '',
  created_at timestamptz not null default now()
);

create index if not exists posts_created_at_idx on public.posts(created_at desc);
create index if not exists posts_author_idx on public.posts(author_id, created_at desc);
create index if not exists comments_post_idx on public.comments(post_id, created_at);
create index if not exists messages_conversation_idx on public.messages(conversation_id, created_at);
create index if not exists notifications_recipient_idx on public.notifications(recipient_id, created_at desc);
create index if not exists communities_slug_idx on public.communities(slug);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, username, display_name)
  values (
    new.id,
    nullif(new.raw_user_meta_data->>'username',''),
    coalesce(nullif(new.raw_user_meta_data->>'display_name',''), split_part(new.email,'@',1), 'New member')
  )
  on conflict (id) do nothing;
  insert into public.wallets (user_id) values (new.id) on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

create or replace function public.is_conversation_member(conversation uuid, member uuid default auth.uid())
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.conversation_members cm
    where cm.conversation_id = conversation and cm.user_id = member
  );
$$;

alter table public.profiles enable row level security;
alter table public.posts enable row level security;
alter table public.follows enable row level security;
alter table public.post_likes enable row level security;
alter table public.comments enable row level security;
alter table public.communities enable row level security;
alter table public.community_members enable row level security;
alter table public.conversations enable row level security;
alter table public.conversation_members enable row level security;
alter table public.messages enable row level security;
alter table public.notifications enable row level security;
alter table public.wallets enable row level security;
alter table public.wallet_transactions enable row level security;

drop policy if exists "Profiles are visible" on public.profiles;
create policy "Profiles are visible" on public.profiles for select to authenticated using (not is_private or id = auth.uid() or exists (select 1 from public.follows f where f.follower_id = auth.uid() and f.following_id = id));
drop policy if exists "Users update own profile" on public.profiles;
create policy "Users update own profile" on public.profiles for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

drop policy if exists "Read public or followed posts" on public.posts;
create policy "Read public or followed posts" on public.posts for select to authenticated using (
  visibility = 'public' or author_id = auth.uid() or
  (visibility = 'followers' and exists (select 1 from public.follows f where f.follower_id = auth.uid() and f.following_id = author_id))
);
drop policy if exists "Create own posts" on public.posts;
create policy "Create own posts" on public.posts for insert to authenticated with check (author_id = auth.uid());
drop policy if exists "Edit own posts" on public.posts;
create policy "Edit own posts" on public.posts for update to authenticated using (author_id = auth.uid()) with check (author_id = auth.uid());
drop policy if exists "Delete own posts" on public.posts;
create policy "Delete own posts" on public.posts for delete to authenticated using (author_id = auth.uid());

drop policy if exists "Read follows" on public.follows;
create policy "Read follows" on public.follows for select to authenticated using (follower_id = auth.uid() or following_id = auth.uid());
drop policy if exists "Follow as self" on public.follows;
create policy "Follow as self" on public.follows for insert to authenticated with check (follower_id = auth.uid() and follower_id <> following_id);
drop policy if exists "Unfollow as self" on public.follows;
create policy "Unfollow as self" on public.follows for delete to authenticated using (follower_id = auth.uid());

drop policy if exists "Read likes" on public.post_likes;
create policy "Read likes" on public.post_likes for select to authenticated using (true);
drop policy if exists "Like as self" on public.post_likes;
create policy "Like as self" on public.post_likes for insert to authenticated with check (user_id = auth.uid());
drop policy if exists "Unlike as self" on public.post_likes;
create policy "Unlike as self" on public.post_likes for delete to authenticated using (user_id = auth.uid());

drop policy if exists "Read comments" on public.comments;
create policy "Read comments" on public.comments for select to authenticated using (true);
drop policy if exists "Create own comments" on public.comments;
create policy "Create own comments" on public.comments for insert to authenticated with check (author_id = auth.uid());
drop policy if exists "Delete own comments" on public.comments;
create policy "Delete own comments" on public.comments for delete to authenticated using (author_id = auth.uid());

create or replace function public.is_community_member(target_community uuid, member uuid default auth.uid())
returns boolean language sql stable security definer set search_path = public as $
  select exists (select 1 from public.community_members cm
    where cm.community_id = target_community and cm.user_id = member);
$;

drop policy if exists "Read public communities" on public.communities;
create policy "Read public communities" on public.communities for select to authenticated using (not is_private or owner_id = auth.uid() or public.is_community_member(id));
drop policy if exists "Create communities" on public.communities;
create policy "Create communities" on public.communities for insert to authenticated with check (owner_id = auth.uid());
drop policy if exists "Update owned communities" on public.communities;
create policy "Update owned communities" on public.communities for update to authenticated using (owner_id = auth.uid()) with check (owner_id = auth.uid());

drop policy if exists "Read community membership" on public.community_members;
create policy "Read community membership" on public.community_members for select to authenticated using (user_id = auth.uid() or exists (select 1 from public.communities c where c.id = community_id and (not c.is_private or c.owner_id = auth.uid())));
drop policy if exists "Join community as self" on public.community_members;
create policy "Join community as self" on public.community_members for insert to authenticated with check (user_id = auth.uid() and role = 'member');
drop policy if exists "Leave community as self" on public.community_members;
create policy "Leave community as self" on public.community_members for delete to authenticated using (user_id = auth.uid() and role = 'member');

drop policy if exists "Members read conversations" on public.conversations;
create policy "Members read conversations" on public.conversations for select to authenticated using (public.is_conversation_member(id));
drop policy if exists "Authenticated create conversations" on public.conversations;
create policy "Authenticated create conversations" on public.conversations for insert to authenticated with check (created_by = auth.uid());
drop policy if exists "Members read participants" on public.conversation_members;
create policy "Members read participants" on public.conversation_members for select to authenticated using (public.is_conversation_member(conversation_id));
drop policy if exists "Users add themselves as participant" on public.conversation_members;
create policy "Users add themselves as participant" on public.conversation_members for insert to authenticated with check (user_id = auth.uid());
drop policy if exists "Users leave conversations" on public.conversation_members;
create policy "Users leave conversations" on public.conversation_members for delete to authenticated using (user_id = auth.uid());
drop policy if exists "Members read messages" on public.messages;
create policy "Members read messages" on public.messages for select to authenticated using (public.is_conversation_member(conversation_id));
drop policy if exists "Members send messages as self" on public.messages;
create policy "Members send messages as self" on public.messages for insert to authenticated with check (sender_id = auth.uid() and public.is_conversation_member(conversation_id));

drop policy if exists "Read own notifications" on public.notifications;
create policy "Read own notifications" on public.notifications for select to authenticated using (recipient_id = auth.uid());
drop policy if exists "Mark own notifications read" on public.notifications;
create policy "Mark own notifications read" on public.notifications for update to authenticated using (recipient_id = auth.uid()) with check (recipient_id = auth.uid());

drop policy if exists "Read own wallet" on public.wallets;
create policy "Read own wallet" on public.wallets for select to authenticated using (user_id = auth.uid());
drop policy if exists "Read own wallet transactions" on public.wallet_transactions;
create policy "Read own wallet transactions" on public.wallet_transactions for select to authenticated using (wallet_user_id = auth.uid());

-- Public profile/post media and private chat attachments. Tighten these rules before launch.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('profile-media','profile-media',true,5242880,array['image/jpeg','image/png','image/webp']),
  ('post-media','post-media',true,20971520,array['image/jpeg','image/png','image/webp','video/mp4']),
  ('chat-attachments','chat-attachments',false,20971520,array['image/jpeg','image/png','image/webp','application/pdf'])
on conflict (id) do nothing;

drop policy if exists "Authenticated upload profile media" on storage.objects;
create policy "Authenticated upload profile media" on storage.objects for insert to authenticated with check (bucket_id = 'profile-media' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "Public read profile media" on storage.objects;
create policy "Public read profile media" on storage.objects for select to public using (bucket_id = 'profile-media');
drop policy if exists "Authenticated upload post media" on storage.objects;
create policy "Authenticated upload post media" on storage.objects for insert to authenticated with check (bucket_id = 'post-media' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "Public read post media" on storage.objects;
create policy "Public read post media" on storage.objects for select to public using (bucket_id = 'post-media');
drop policy if exists "Upload own chat attachments" on storage.objects;
create policy "Upload own chat attachments" on storage.objects for insert to authenticated with check (bucket_id = 'chat-attachments' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "Read chat attachments" on storage.objects;
create policy "Read chat attachments" on storage.objects for select to authenticated using (bucket_id = 'chat-attachments' and exists (
  select 1 from public.conversation_members cm
  where cm.user_id = auth.uid() and cm.conversation_id::text = (storage.foldername(name))[2]
));

-- Automatically make the creator the first community owner-member.
create or replace function public.add_community_owner()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.community_members (community_id, user_id, role)
  values (new.id, new.owner_id, 'owner')
  on conflict (community_id, user_id) do nothing;
  return new;
end;
$$;
drop trigger if exists community_owner_membership on public.communities;
create trigger community_owner_membership after insert on public.communities
for each row execute procedure public.add_community_owner();

-- Secure conversation creation: a user can only create a conversation including themselves.
create or replace function public.create_conversation(participant_ids uuid[], group_title text default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  new_id uuid;
  all_participants uuid[];
  participant_count integer;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select array_agg(distinct participant) into all_participants
  from unnest(coalesce(participant_ids, '{}'::uuid[]) || array[auth.uid()]) as participant;
  participant_count := coalesce(cardinality(all_participants), 0);
  if participant_count < 2 or participant_count > 100 then
    raise exception 'A conversation must have between 2 and 100 participants';
  end if;
  if exists (select 1 from unnest(all_participants) p left join public.profiles pr on pr.id = p where pr.id is null) then
    raise exception 'One or more participants do not exist';
  end if;
  insert into public.conversations (is_group, title, created_by)
  values (participant_count > 2, nullif(trim(group_title), ''), auth.uid())
  returning id into new_id;
  insert into public.conversation_members (conversation_id, user_id)
  select new_id, unnest(all_participants);
  return new_id;
end;
$$;
revoke all on function public.create_conversation(uuid[], text) from public;
grant execute on function public.create_conversation(uuid[], text) to authenticated;
