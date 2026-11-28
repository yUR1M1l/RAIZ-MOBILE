-- RAIZ Marketplace - migracao incremental segura para persistencia online/offline.
-- Execute no SQL Editor do projeto Supabase depois de conferir o Project ID.
-- NAO execute os scripts antigos que concedem direitos de escrita a ANON.
-- A chave publica so da acesso as policies aqui declaradas. Nunca use service_role no app.

create table if not exists public.raiz_perfis (
  id uuid primary key references auth.users(id) on delete cascade,
  nome text not null check (length(trim(nome)) between 2 and 150),
  telefone text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.raiz_produtos (
  id uuid primary key,
  owner_id uuid not null references auth.users(id) on delete cascade,
  nome text not null check (length(trim(nome)) between 2 and 200),
  categoria text not null check (categoria in ('plantas','vasos','insumos','ferramentas')),
  preco numeric(12,2) not null check (preco >= 0),
  estoque integer not null check (estoque >= 0),
  descricao text not null default '',
  ativo boolean not null default true,
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists idx_raiz_produtos_owner on public.raiz_produtos(owner_id);
create index if not exists idx_raiz_produtos_categoria on public.raiz_produtos(categoria);

alter table public.raiz_perfis enable row level security;
alter table public.raiz_produtos enable row level security;

-- Negar permissoes amplas herdadas de outros scripts ao criar tabelas dedicadas.
revoke all on table public.raiz_perfis from public, anon, authenticated;
revoke all on table public.raiz_produtos from public, anon, authenticated;
grant select, insert, update, delete on table public.raiz_perfis to authenticated;
grant select on table public.raiz_produtos to anon;
grant select, insert, update, delete on table public.raiz_produtos to authenticated;

drop policy if exists raiz_perfis_select_own on public.raiz_perfis;
drop policy if exists raiz_perfis_insert_own on public.raiz_perfis;
drop policy if exists raiz_perfis_update_own on public.raiz_perfis;
drop policy if exists raiz_perfis_delete_own on public.raiz_perfis;
create policy raiz_perfis_select_own on public.raiz_perfis for select to authenticated using ((select auth.uid()) = id);
create policy raiz_perfis_insert_own on public.raiz_perfis for insert to authenticated with check ((select auth.uid()) = id);
create policy raiz_perfis_update_own on public.raiz_perfis for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);
create policy raiz_perfis_delete_own on public.raiz_perfis for delete to authenticated using ((select auth.uid()) = id);

drop policy if exists raiz_produtos_public_read on public.raiz_produtos;
drop policy if exists raiz_produtos_owner_read on public.raiz_produtos;
drop policy if exists raiz_produtos_owner_insert on public.raiz_produtos;
drop policy if exists raiz_produtos_owner_update on public.raiz_produtos;
drop policy if exists raiz_produtos_owner_delete on public.raiz_produtos;
create policy raiz_produtos_public_read on public.raiz_produtos for select to anon, authenticated using (ativo and deleted_at is null);
create policy raiz_produtos_owner_read on public.raiz_produtos for select to authenticated using ((select auth.uid()) = owner_id);
create policy raiz_produtos_owner_insert on public.raiz_produtos for insert to authenticated with check ((select auth.uid()) = owner_id);
create policy raiz_produtos_owner_update on public.raiz_produtos for update to authenticated using ((select auth.uid()) = owner_id) with check ((select auth.uid()) = owner_id);
create policy raiz_produtos_owner_delete on public.raiz_produtos for delete to authenticated using ((select auth.uid()) = owner_id);

-- A migracao e repetivel e NAO sobreescreve tabelas antigas nem dados existentes.
-- Se ja executou scripts legados que liberam grants / policies amplas noutras tabelas,
-- revise-os separadamente antes de disponibilizar o marketplace publicamente.
