-- Enable UUID extension
create extension if not exists "uuid-ossp";

-- 1. Create 'user_stats' table
create table if not exists public.user_stats (
    user_id uuid primary key references auth.users(id) on delete cascade,
    username text,
    total_xp integer default 0,
    total_interviews integer default 0,
    current_streak integer default 0,
    updated_at timestamp with time zone default timezone('utc'::text, now())
);

-- Enable RLS for user_stats
alter table public.user_stats enable row level security;

-- Policies for user_stats
create policy "Users can view their own stats" 
    on public.user_stats for select 
    using (auth.uid() = user_id);

create policy "Users can update their own stats" 
    on public.user_stats for update 
    using (auth.uid() = user_id);

create policy "Users can insert their own stats" 
    on public.user_stats for insert 
    with check (auth.uid() = user_id);
    
-- Allow public read of leaderboard (all stats) - Needed for Global Leaderboard
create policy "Anyone can read leaderboard stats"
    on public.user_stats for select
    using (true);


-- 2. Create 'interviews' table
create table if not exists public.interviews (
    id text primary key, -- Use text to store generated interview IDs
    user_id uuid references auth.users(id) on delete cascade not null,
    date text, -- ISO string
    job_role text,
    overall_score integer,
    result jsonb,
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- Enable RLS for interviews
alter table public.interviews enable row level security;

-- Policies for interviews
create policy "Users can view their own interviews" 
    on public.interviews for select 
    using (auth.uid() = user_id);

create policy "Users can insert their own interviews" 
    on public.interviews for insert 
    with check (auth.uid() = user_id);

-- Optional: Create a function to handle new user signup automatically (Trigger)
-- This ensures 'user_stats' row exists as soon as a user signs up via Supabase Auth
create or replace function public.handle_new_user() 
returns trigger as $$
begin
  insert into public.user_stats (user_id, username, total_xp, total_interviews, current_streak)
  values (new.id, new.email, 0, 0, 0);
  return new;
end;
$$ language plpgsql security definer;

-- Trigger to call the function on new user creation
create or replace trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();
