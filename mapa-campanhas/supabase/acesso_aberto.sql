-- Modo "acesso aberto" (pedido do Daniel em 2026-12-17: usar sem login por enquanto).
-- Quem abre o site sem login age como admin do app. Para voltar a exigir login:
--   update campanhas.config set valor = 'false' where chave = 'acesso_aberto';
create table if not exists campanhas.config (chave text primary key, valor text not null);
insert into campanhas.config values ('acesso_aberto','true') on conflict (chave) do nothing;
alter table campanhas.config enable row level security;
revoke all on campanhas.config from anon, authenticated;

create or replace function campanhas.meu_papel() returns text
language sql stable security definer set search_path to '' as $$
  select case
    when auth.uid() is null then
      case when (select valor from campanhas.config where chave = 'acesso_aberto') = 'true' then 'admin' end
    when p.perfil = 'dono' then 'admin'
    when p.perfil is null then
      case when (select valor from campanhas.config where chave = 'acesso_aberto') = 'true' then 'admin' end
    else coalesce((select x.papel from campanhas.papeis x where x.user_id = auth.uid()), 'leitor')
  end
  from (select (select q.perfil from public.perfis q where q.user_id = auth.uid()) as perfil) p
$$;
grant execute on function campanhas.meu_papel() to anon, authenticated;
grant select, insert, update, delete on campanhas.campanhas, campanhas.registros, campanhas.frota, campanhas.papeis to anon;

-- Políticas valem para qualquer papel do banco (anon e authenticated); a decisão fica em meu_papel()
do $$ declare r record; begin
  for r in select schemaname, tablename, policyname from pg_policies where schemaname = 'campanhas'
     or (schemaname = 'storage' and policyname like 'campanhas_fotos_%') loop
    execute format('alter policy %I on %I.%I to public', r.policyname, r.schemaname, r.tablename);
  end loop;
end $$;
