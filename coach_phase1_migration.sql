-- 1. Create 'coaching_sessions' table
create table if not exists public.coaching_sessions (
    id uuid default uuid_generate_v4() primary key,
    user_id uuid references auth.users(id) on delete cascade not null,
    date text not null, -- ISO string
    duration_seconds integer default 0,
    communication_score integer default 0,
    discipline_score integer default 0,
    growth_percent integer default 0,
    transcript text,
    feedback_json jsonb,
    personality text,
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- Enable RLS for coaching_sessions
alter table public.coaching_sessions enable row level security;

-- Policies for coaching_sessions
create policy "Users can view their own coaching sessions" 
    on public.coaching_sessions for select 
    using (auth.uid() = user_id);

create policy "Users can insert their own coaching sessions" 
    on public.coaching_sessions for insert 
    with check (auth.uid() = user_id);

-- 2. Create 'homework' table
create table if not exists public.homework (
    id uuid default uuid_generate_v4() primary key,
    user_id uuid references auth.users(id) on delete cascade not null,
    session_id uuid references public.coaching_sessions(id) on delete cascade not null,
    task_type text,
    task_description text,
    status text default 'pending',
    assigned_at timestamp with time zone default timezone('utc'::text, now()),
    completed_at timestamp with time zone
);

-- Enable RLS for homework
alter table public.homework enable row level security;

-- Policies for homework
create policy "Users can view their own homework" 
    on public.homework for select 
    using (auth.uid() = user_id);

create policy "Users can update their own homework" 
    on public.homework for update 
    using (auth.uid() = user_id);

create policy "Users can insert their own homework" 
    on public.homework for insert 
    with check (auth.uid() = user_id);

-- 3. Modify 'user_stats' table
alter table public.user_stats add column if not exists communication_score integer default 0;
alter table public.user_stats add column if not exists discipline_score integer default 0;
alter table public.user_stats add column if not exists growth_percent integer default 0;
alter table public.user_stats add column if not exists interview_readiness_level text default 'Beginner';
alter table public.user_stats add column if not exists coach_sessions_today integer default 0;
alter table public.user_stats add column if not exists interviews_this_week integer default 0;
