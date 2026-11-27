-- Enable UUID extension
create extension if not exists "uuid-ossp";

-- Users table is handled by Supabase Auth, but we need a profile/stats table
create table if not exists public.user_stats (
    user_id uuid references auth.users(id) on delete cascade primary key,
    username text,
    total_xp integer default 0,
    total_interviews integer default 0,
    current_streak integer default 0,
    updated_at timestamp with time zone default timezone('utc'::text, now())
);

-- Enable RLS for user_stats
alter table public.user_stats enable row level security;

-- Policies for user_stats
create policy "Users can view all stats"
    on public.user_stats for select
    using (true);

create policy "Users can update own stats"
    on public.user_stats for update
    using (auth.uid() = user_id);

create policy "Users can insert own stats"
    on public.user_stats for insert
    with check (auth.uid() = user_id);

-- Interviews table to store history and results
create table if not exists public.interviews (
    id uuid default uuid_generate_v4() primary key,
    user_id uuid references auth.users(id) on delete cascade not null,
    job_role text not null,
    difficulty text,
    interview_mode text,
    overall_score integer,
    result text, -- 'Pass' or 'Fail' or JSON details
    feedback jsonb, -- Store full detailed feedback
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- Enable RLS for interviews
alter table public.interviews enable row level security;

-- Policies for interviews
create policy "Users can view own interviews"
    on public.interviews for select
    using (auth.uid() = user_id);

create policy "Users can insert own interviews"
    on public.interviews for insert
    with check (auth.uid() = user_id);

-- Daily Challenges (New Feature)
create table if not exists public.daily_challenges (
    id uuid default uuid_generate_v4() primary key,
    date date unique default current_date,
    topic text not null,
    question text not null,
    difficulty text default 'Medium',
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- Policy for daily challenges
create policy "Everyone can view daily challenges"
    on public.daily_challenges for select
    using (true);
