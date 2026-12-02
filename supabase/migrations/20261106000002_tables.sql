-- CRpro · 0002_tables.sql
-- Tablas, constraints e índices.
-- Pesos canónicos en kg; fechas en timestamptz (UTC).

-- ============================================================================
-- Usuarios
-- ============================================================================

create table if not exists public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  email varchar(255) not null,
  display_name varchar(100) not null,
  role public.user_role_enum not null default 'client',
  preferred_unit public.weight_unit_enum not null default 'lb',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint users_email_not_blank check (btrim(email) <> ''),
  constraint users_display_name_not_blank check (btrim(display_name) <> '')
);

create unique index if not exists users_email_lower_uidx
  on public.users (lower(email));

-- ============================================================================
-- Vinculación coach–cliente
-- ============================================================================

create table if not exists public.coach_clients (
  id uuid primary key default gen_random_uuid(),
  coach_id uuid not null references public.users(id) on delete cascade,
  client_id uuid not null references public.users(id) on delete cascade,
  assigned_at timestamptz not null default now(),
  constraint unique_coach_client unique (coach_id, client_id),
  constraint chk_different_users check (coach_id <> client_id)
);

-- ============================================================================
-- Catálogo de ejercicios
-- ============================================================================

create table if not exists public.exercises (
  id uuid primary key default gen_random_uuid(),
  created_by uuid references public.users(id) on delete cascade,
  name varchar(100) not null,
  muscle_group varchar(50) not null,
  is_custom boolean not null default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint exercises_name_not_blank check (btrim(name) <> ''),
  constraint exercises_muscle_group_not_blank check (btrim(muscle_group) <> ''),
  constraint exercises_global_or_custom check (
    (created_by is null and is_custom = false)
    or (created_by is not null and is_custom = true)
  )
);

create unique index if not exists exercises_global_name_uidx
  on public.exercises (lower(name))
  where created_by is null;

create unique index if not exists exercises_custom_name_uidx
  on public.exercises (created_by, lower(name))
  where created_by is not null;

-- ============================================================================
-- Plantillas de rutina
-- ============================================================================

create table if not exists public.routine_templates (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  title varchar(100) not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint routine_templates_title_not_blank check (btrim(title) <> '')
);

create table if not exists public.routine_exercises (
  id uuid primary key default gen_random_uuid(),
  routine_id uuid not null references public.routine_templates(id) on delete cascade,
  exercise_id uuid not null references public.exercises(id) on delete restrict,
  sort_order int not null,
  constraint routine_exercises_sort_positive check (sort_order > 0),
  constraint routine_exercises_unique_order unique (routine_id, sort_order),
  constraint routine_exercises_unique_exercise unique (routine_id, exercise_id)
);

create table if not exists public.routine_target_sets (
  id uuid primary key default gen_random_uuid(),
  routine_exercise_id uuid not null references public.routine_exercises(id) on delete cascade,
  set_number int not null,
  target_weight_kg numeric(6,2),
  target_reps int not null,
  target_rir int,
  rest_seconds int not null default 90,
  constraint routine_target_sets_set_positive check (set_number > 0),
  constraint routine_target_sets_reps_positive check (target_reps > 0),
  constraint routine_target_sets_rir_range check (target_rir between 0 and 5),
  constraint routine_target_sets_weight_non_negative check (target_weight_kg is null or target_weight_kg >= 0),
  constraint routine_target_sets_rest_positive check (rest_seconds > 0),
  constraint routine_target_sets_unique_set unique (routine_exercise_id, set_number)
);

-- ============================================================================
-- Sesiones y logs
-- ============================================================================

create table if not exists public.workout_sessions (
  id uuid primary key default gen_random_uuid(),
  client_session_id uuid not null,
  user_id uuid not null references public.users(id) on delete cascade,
  routine_id uuid references public.routine_templates(id) on delete set null,
  session_title varchar(100) not null,
  start_time timestamptz not null,
  end_time timestamptz,
  duration_seconds int,
  created_at timestamptz not null default now(),
  constraint workout_sessions_client_unique unique (user_id, client_session_id),
  constraint workout_sessions_title_not_blank check (btrim(session_title) <> ''),
  constraint workout_sessions_duration_non_negative check (duration_seconds is null or duration_seconds >= 0),
  constraint workout_sessions_time_order check (end_time is null or end_time >= start_time)
);

create table if not exists public.workout_logs (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.workout_sessions(id) on delete cascade,
  exercise_id uuid not null references public.exercises(id) on delete restrict,
  set_number int not null,
  weight_kg numeric(6,2) not null,
  reps_completed int not null,
  rir_actual int,
  rest_seconds_taken int,
  completed_at timestamptz not null default now(),
  constraint workout_logs_set_positive check (set_number > 0),
  constraint workout_logs_weight_non_negative check (weight_kg >= 0),
  constraint workout_logs_reps_positive check (reps_completed > 0),
  constraint workout_logs_rir_range check (rir_actual between 0 and 5),
  constraint workout_logs_rest_non_negative check (rest_seconds_taken is null or rest_seconds_taken >= 0),
  constraint workout_logs_unique_set unique (session_id, exercise_id, set_number)
);

-- ============================================================================
-- Índices
-- ============================================================================

create index if not exists idx_workout_sessions_user_start
  on public.workout_sessions (user_id, start_time desc);

create index if not exists idx_workout_logs_session_exercise
  on public.workout_logs (session_id, exercise_id, set_number);

create index if not exists idx_workout_logs_ghost
  on public.workout_logs (exercise_id, completed_at desc);

create index if not exists idx_coach_clients_coach
  on public.coach_clients (coach_id, client_id);

create index if not exists idx_coach_clients_client
  on public.coach_clients (client_id);

create index if not exists idx_routine_templates_user
  on public.routine_templates (user_id);

create index if not exists idx_routine_exercises_routine
  on public.routine_exercises (routine_id, sort_order);

create index if not exists idx_routine_target_sets_exercise
  on public.routine_target_sets (routine_exercise_id, set_number);

-- ============================================================================
-- RLS: se habilita aquí para evitar exposición accidental.
-- Las políticas y grants se crean en 0004_rls.sql.
-- ============================================================================

alter table public.users enable row level security;
alter table public.coach_clients enable row level security;
alter table public.exercises enable row level security;
alter table public.routine_templates enable row level security;
alter table public.routine_exercises enable row level security;
alter table public.routine_target_sets enable row level security;
alter table public.workout_sessions enable row level security;
alter table public.workout_logs enable row level security;
