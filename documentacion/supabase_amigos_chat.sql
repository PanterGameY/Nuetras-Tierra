-- Tabla de amigos para Nuestra Tierra 2.0
-- Ejecutar una sola vez en Supabase -> SQL Editor

create table if not exists public.amigos (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references public.perfiles(id) on delete cascade,
  amigo_id uuid not null references public.perfiles(id) on delete cascade,
  estado text not null default 'pendiente' check (estado in ('pendiente', 'aceptado')),
  creado_en timestamptz not null default now(),
  unique (usuario_id, amigo_id)
);

create index if not exists idx_amigos_usuario on public.amigos(usuario_id);
create index if not exists idx_amigos_amigo on public.amigos(amigo_id);

alter table public.amigos enable row level security;

drop policy if exists "amigos_select_propios" on public.amigos;
create policy "amigos_select_propios"
  on public.amigos for select
  using (auth.uid() = usuario_id or auth.uid() = amigo_id);

drop policy if exists "amigos_insert_propio" on public.amigos;
create policy "amigos_insert_propio"
  on public.amigos for insert
  with check (auth.uid() = usuario_id and usuario_id <> amigo_id);

drop policy if exists "amigos_update_destinatario" on public.amigos;
create policy "amigos_update_destinatario"
  on public.amigos for update
  using (auth.uid() = amigo_id)
  with check (auth.uid() = amigo_id and estado = 'aceptado');

drop policy if exists "amigos_delete_participantes" on public.amigos;
create policy "amigos_delete_participantes"
  on public.amigos for delete
  using (auth.uid() = usuario_id or auth.uid() = amigo_id);
