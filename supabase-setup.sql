create table if not exists public.multimedia_tasks (
  id uuid primary key default gen_random_uuid(),
  title text not null check (length(btrim(title)) > 0),
  description text not null default '',
  area text not null check (
    area in ('Material multimedia', 'Actividades', 'Organización', 'Enfoque')
  ),
  assigned_to text check (
    assigned_to is null or assigned_to in (
      'Kevin Carrillo',
      'Abigail Bautista',
      'Michael Multimedia',
      'Equipo'
    )
  ),
  is_done boolean not null default false,
  due_date date,
  created_by uuid references auth.users(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint multimedia_tasks_area_title_key unique (area, title)
);

create table if not exists public.multimedia_allowed_users (
  email text primary key check (email = lower(btrim(email)) and position('@' in email) > 1),
  created_at timestamptz not null default now()
);

alter table public.multimedia_allowed_users enable row level security;
revoke all on table public.multimedia_allowed_users from anon, authenticated;
grant select on table public.multimedia_allowed_users to authenticated;

drop policy if exists "Team members can read own access"
  on public.multimedia_allowed_users;
create policy "Team members can read own access"
  on public.multimedia_allowed_users for select to authenticated
  using (email = lower(coalesce((select auth.jwt() ->> 'email'), '')));

create table if not exists public.multimedia_users (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique check (email = lower(btrim(email)) and position('@' in email) > 1),
  display_name text not null check (length(btrim(display_name)) > 0),
  role text not null default 'member' check (role in ('leader', 'member')),
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

alter table public.multimedia_users enable row level security;
revoke all on table public.multimedia_users from anon, authenticated;
grant select on table public.multimedia_users to authenticated;

drop policy if exists "Users can read their own active profile"
  on public.multimedia_users;
create policy "Users can read their own active profile"
  on public.multimedia_users for select to authenticated
  using (id = (select auth.uid()) and is_active);

do $$
begin
  if to_regclass('public.multimedia_allowed_users') is not null then
    execute $migration$
      insert into public.multimedia_users (id, email, display_name, role)
      select account.id, lower(account.email), lower(account.email), 'member'
      from public.multimedia_allowed_users as allowed
      join auth.users as account on lower(account.email) = allowed.email
      on conflict (id) do nothing
    $migration$;
  end if;
end;
$$;

alter table public.multimedia_tasks enable row level security;

revoke all on table public.multimedia_tasks from anon, authenticated;
grant select, insert, update, delete on table public.multimedia_tasks to authenticated;

drop policy if exists "Team can read multimedia tasks" on public.multimedia_tasks;
drop policy if exists "Team can create multimedia tasks" on public.multimedia_tasks;
drop policy if exists "Team can update multimedia tasks" on public.multimedia_tasks;
drop policy if exists "Team can delete multimedia tasks" on public.multimedia_tasks;

create policy "Team can read multimedia tasks"
  on public.multimedia_tasks for select
  to authenticated
  using (exists (
    select 1 from public.multimedia_users as member
    where member.id = (select auth.uid()) and member.is_active
  ));

create policy "Team can create multimedia tasks"
  on public.multimedia_tasks for insert
  to authenticated
  with check (exists (
    select 1 from public.multimedia_users as member
    where member.id = (select auth.uid()) and member.is_active
  ));

create policy "Team can update multimedia tasks"
  on public.multimedia_tasks for update
  to authenticated
  using (exists (
    select 1 from public.multimedia_users as member
    where member.id = (select auth.uid()) and member.is_active
  ))
  with check (exists (
    select 1 from public.multimedia_users as member
    where member.id = (select auth.uid()) and member.is_active
  ));

create policy "Team can delete multimedia tasks"
  on public.multimedia_tasks for delete
  to authenticated
  using (exists (
    select 1 from public.multimedia_users as member
    where member.id = (select auth.uid()) and member.is_active
  ));

create table if not exists public.multimedia_checklist (
  item_key text primary key check (length(btrim(item_key)) > 0),
  is_done boolean not null default false,
  updated_at timestamptz not null default now()
);

alter table public.multimedia_checklist enable row level security;

revoke all on table public.multimedia_checklist from anon, authenticated;
grant select, insert, update on table public.multimedia_checklist to authenticated;

drop policy if exists "Team can read multimedia checklist" on public.multimedia_checklist;
drop policy if exists "Team can create multimedia checklist" on public.multimedia_checklist;
drop policy if exists "Team can update multimedia checklist" on public.multimedia_checklist;
drop policy if exists "Team can delete multimedia checklist" on public.multimedia_checklist;

create policy "Team can read multimedia checklist"
  on public.multimedia_checklist for select
  to authenticated
  using (exists (
    select 1 from public.multimedia_users as member
    where member.id = (select auth.uid()) and member.is_active
  ));

create policy "Team can create multimedia checklist"
  on public.multimedia_checklist for insert
  to authenticated
  with check (exists (
    select 1 from public.multimedia_users as member
    where member.id = (select auth.uid()) and member.is_active
  ));

create policy "Team can update multimedia checklist"
  on public.multimedia_checklist for update
  to authenticated
  using (exists (
    select 1 from public.multimedia_users as member
    where member.id = (select auth.uid()) and member.is_active
  ))
  with check (exists (
    select 1 from public.multimedia_users as member
    where member.id = (select auth.uid()) and member.is_active
  ));

create or replace function public.set_multimedia_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create or replace function public.set_multimedia_task_timestamps()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    new.created_at = now();
    new.created_by = (select auth.uid());
  else
    new.created_at = old.created_at;
    new.created_by = old.created_by;
  end if;
  new.updated_at = now();
  return new;
end;
$$;

revoke all on function public.set_multimedia_updated_at() from public, anon, authenticated;
revoke all on function public.set_multimedia_task_timestamps() from public, anon, authenticated;

drop trigger if exists multimedia_tasks_set_updated_at on public.multimedia_tasks;
drop trigger if exists multimedia_tasks_set_timestamps on public.multimedia_tasks;
create trigger multimedia_tasks_set_timestamps
  before insert or update on public.multimedia_tasks
  for each row execute function public.set_multimedia_task_timestamps();

drop trigger if exists multimedia_checklist_set_updated_at on public.multimedia_checklist;
create trigger multimedia_checklist_set_updated_at
  before insert or update on public.multimedia_checklist
  for each row execute function public.set_multimedia_updated_at();

insert into public.multimedia_tasks (title, description, area, assigned_to)
values
  ('Actualizar fondos de letras y fuentes', 'Material para canciones.', 'Material multimedia', 'Abigail Bautista'),
  ('Actualizar fondos de prédica y material sin internet', 'Preparar recursos disponibles sin conexión.', 'Material multimedia', 'Abigail Bautista'),
  ('Reorganizar BIENVENIDOS y ANUNCIOS en Holyrics', 'Actualizar y ordenar las secciones de bienvenida y anuncios.', 'Material multimedia', 'Michael Multimedia'),
  ('Crear videos de salida para niños y jóvenes', 'Preparar material para proyectar.', 'Material multimedia', 'Kevin Carrillo'),
  ('Actualizar la imagen de los sobres', '', 'Material multimedia', 'Kevin Carrillo'),
  ('Preparar más imágenes motivacionales', '', 'Material multimedia', 'Abigail Bautista'),
  ('Preparar imágenes, fondos y letras para el domingo', 'Material para la iglesia general.', 'Material multimedia', 'Equipo'),
  ('Organizar el cronograma de eventos importantes', 'Coordinar fechas y actividades.', 'Actividades', 'Michael Multimedia')
on conflict (area, title) do nothing;

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'multimedia_tasks'
    ) then
      alter publication supabase_realtime add table public.multimedia_tasks;
    end if;
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'multimedia_checklist'
    ) then
      alter publication supabase_realtime add table public.multimedia_checklist;
    end if;
  end if;
end $$;
