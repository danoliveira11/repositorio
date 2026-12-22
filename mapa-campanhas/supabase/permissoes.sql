-- Permissões por papel (pedido do Daniel em 2026-12-22). Rodar depois de schema.sql e acesso_aberto.sql.
-- técnico: preenche registros e fotos. leitor: só vê. Usuários/papéis: só o Dono do GGP.
-- campanhas.config, chave acesso_aberto = o que pode quem abre o site SEM login:
--   'leitura' → só visualiza (leitor) | 'false' → nada, login obrigatório | 'true' → tudo (admin, modo antigo)
begin;

create or replace function campanhas.sou_dono() returns boolean
language sql stable security definer set search_path to '' as $$
  select exists (select 1 from public.perfis q where q.user_id = auth.uid() and q.perfil = 'dono')
$$;
grant execute on function campanhas.sou_dono() to anon, authenticated;

create or replace function campanhas.meu_papel() returns text
language sql stable security definer set search_path to '' as $$
  select case
    when p.perfil = 'dono' then 'admin'
    when p.perfil is null then  -- sem login, ou login sem perfil no GGP
      case (select valor from campanhas.config where chave = 'acesso_aberto')
        when 'true' then 'admin' when 'leitura' then 'leitor' end
    else coalesce((select x.papel from campanhas.papeis x where x.user_id = auth.uid()), 'leitor')
  end
  from (select (select q.perfil from public.perfis q where q.user_id = auth.uid()) as perfil) p
$$;
grant execute on function campanhas.meu_papel() to anon, authenticated;

-- Papéis: só o Dono grava e vê todos; cada um vê o próprio
drop policy if exists ler on campanhas.papeis;
create policy ler on campanhas.papeis for select to public using (campanhas.sou_dono() or user_id = auth.uid());
drop policy if exists gravar on campanhas.papeis;
create policy gravar on campanhas.papeis for all to public using (campanhas.sou_dono()) with check (campanhas.sou_dono());

update campanhas.config set valor = 'leitura' where chave = 'acesso_aberto';
commit;
