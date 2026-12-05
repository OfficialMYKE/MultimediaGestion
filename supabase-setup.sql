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
  using (true);

create policy "Team can create multimedia tasks"
  on public.multimedia_tasks for insert
  to authenticated
  with check (true);

create policy "Team can update multimedia tasks"
  on public.multimedia_tasks for update
  to authenticated
  using (true)
  with check (true);

create policy "Team can delete multimedia tasks"
  on public.multimedia_tasks for delete
  to authenticated
  using (true);

create table if not exists public.multimedia_checklist (
  item_key text primary key check (length(btrim(item_key)) > 0),
  is_done boolean not null default false,
  updated_at timestamptz not null default now()
);

alter table public.multimedia_checklist enable row level security;

revoke all on table public.multimedia_checklist from anon, authenticated;
grant select, insert, update, delete on table public.multimedia_checklist to authenticated;

drop policy if exists "Team can read multimedia checklist" on public.multimedia_checklist;
drop policy if exists "Team can create multimedia checklist" on public.multimedia_checklist;
drop policy if exists "Team can update multimedia checklist" on public.multimedia_checklist;
drop policy if exists "Team can delete multimedia checklist" on public.multimedia_checklist;

create policy "Team can read multimedia checklist"
  on public.multimedia_checklist for select
  to authenticated
  using (true);

create policy "Team can create multimedia checklist"
  on public.multimedia_checklist for insert
  to authenticated
  with check (true);

create policy "Team can update multimedia checklist"
  on public.multimedia_checklist for update
  to authenticated
  using (true)
  with check (true);

create policy "Team can delete multimedia checklist"
  on public.multimedia_checklist for delete
  to authenticated
  using (true);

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
