-- Mapa de Campanhas: área própria (schema "campanhas") dentro do projeto Supabase GGP-S11D.
-- Não altera nenhuma tabela do GGP. Login: mesmo Auth do GGP (usuario@ggp.local), lido de public.perfis.
-- Papel no app: campanhas.papeis (admin/tecnico/leitor). Quem é "dono" no GGP é sempre admin aqui.

create schema if not exists campanhas;
grant usage on schema campanhas to anon, authenticated, service_role;

create table if not exists campanhas.papeis (
  user_id uuid primary key references auth.users(id) on delete cascade,
  papel text not null check (papel in ('admin','tecnico','leitor')),
  updated_by uuid, updated_at timestamptz default now()
);
create table if not exists campanhas.campanhas (
  id text primary key, data jsonb not null default '{}'::jsonb,
  updated_by uuid, updated_at timestamptz default now(), created_at timestamptz default now()
);
create table if not exists campanhas.registros (
  id text primary key,                         -- <campanha>|<TAG>
  campanha text not null references campanhas.campanhas(id) on delete cascade,
  tag text not null,
  data jsonb not null default '{}'::jsonb,
  updated_by uuid, updated_at timestamptz default now()
);
create index if not exists registros_campanha on campanhas.registros(campanha);
create table if not exists campanhas.frota (
  id text primary key, data jsonb not null default '{}'::jsonb,
  updated_by uuid, updated_at timestamptz default now()
);

create or replace function campanhas.meu_papel() returns text
language sql stable security definer set search_path to '' as $$
  select case
    when p.perfil = 'dono' then 'admin'
    when p.perfil is null then null
    else coalesce((select x.papel from campanhas.papeis x where x.user_id = auth.uid()), 'leitor')
  end
  from (select (select q.perfil from public.perfis q where q.user_id = auth.uid()) as perfil) p
$$;
grant execute on function campanhas.meu_papel() to authenticated;

grant select, insert, update, delete on all tables in schema campanhas to authenticated;
grant all on all tables in schema campanhas to service_role;

alter table campanhas.papeis enable row level security;
alter table campanhas.campanhas enable row level security;
alter table campanhas.registros enable row level security;
alter table campanhas.frota enable row level security;

drop policy if exists ler on campanhas.papeis;
create policy ler on campanhas.papeis for select to authenticated using (campanhas.meu_papel() is not null);
drop policy if exists gravar on campanhas.papeis;
create policy gravar on campanhas.papeis for all to authenticated using (campanhas.meu_papel() = 'admin') with check (campanhas.meu_papel() = 'admin');

drop policy if exists ler on campanhas.campanhas;
create policy ler on campanhas.campanhas for select to authenticated using (campanhas.meu_papel() is not null);
drop policy if exists gravar on campanhas.campanhas;
create policy gravar on campanhas.campanhas for all to authenticated using (campanhas.meu_papel() = 'admin') with check (campanhas.meu_papel() = 'admin');

drop policy if exists ler on campanhas.frota;
create policy ler on campanhas.frota for select to authenticated using (campanhas.meu_papel() is not null);
drop policy if exists gravar on campanhas.frota;
create policy gravar on campanhas.frota for all to authenticated using (campanhas.meu_papel() = 'admin') with check (campanhas.meu_papel() = 'admin');

drop policy if exists ler on campanhas.registros;
create policy ler on campanhas.registros for select to authenticated using (campanhas.meu_papel() is not null);
drop policy if exists incluir on campanhas.registros;
create policy incluir on campanhas.registros for insert to authenticated with check (campanhas.meu_papel() in ('admin','tecnico'));
drop policy if exists alterar on campanhas.registros;
create policy alterar on campanhas.registros for update to authenticated using (campanhas.meu_papel() in ('admin','tecnico')) with check (campanhas.meu_papel() in ('admin','tecnico'));
drop policy if exists excluir on campanhas.registros;
create policy excluir on campanhas.registros for delete to authenticated using (campanhas.meu_papel() = 'admin');

-- Fotos antes/depois (bucket próprio, privado)
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('campanhas-fotos','campanhas-fotos', false, 10485760, array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;
drop policy if exists campanhas_fotos_ler on storage.objects;
create policy campanhas_fotos_ler on storage.objects for select to authenticated using (bucket_id = 'campanhas-fotos' and campanhas.meu_papel() is not null);
drop policy if exists campanhas_fotos_enviar on storage.objects;
create policy campanhas_fotos_enviar on storage.objects for insert to authenticated with check (bucket_id = 'campanhas-fotos' and campanhas.meu_papel() in ('admin','tecnico'));
drop policy if exists campanhas_fotos_excluir on storage.objects;
create policy campanhas_fotos_excluir on storage.objects for delete to authenticated using (bucket_id = 'campanhas-fotos' and campanhas.meu_papel() in ('admin','tecnico'));

-- Tempo real
do $$ begin
  begin alter publication supabase_realtime add table campanhas.campanhas; exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table campanhas.registros; exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table campanhas.frota; exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table campanhas.papeis; exception when duplicate_object then null; end;
end $$;
