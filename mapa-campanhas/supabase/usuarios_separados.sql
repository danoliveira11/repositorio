-- Usuários do Mapa de Campanhas separados do GGP (pedido do Daniel em 2026-12-22).
-- Rodar depois de schema.sql, acesso_aberto.sql e permissoes.sql. Pode ser rodado mais de uma vez.
-- Mapa de Campanhas: campanhas.papeis (login usuario@campanhas.local). GGP: public.perfis (usuario@ggp.local).
begin;

-- 1) Cadastro próprio: nome e login ficam em campanhas.papeis; papel "dono" também
alter table campanhas.papeis add column if not exists usuario text, add column if not exists nome text;
alter table campanhas.papeis drop constraint if exists papeis_papel_check;
alter table campanhas.papeis add constraint papeis_papel_check check (papel in ('dono','admin','tecnico','leitor'));

-- Situação inicial: quem já era Dono vira Dono aqui; quem já tinha papel aqui ganha nome e login
insert into campanhas.papeis (user_id, papel, usuario, nome)
  select user_id, 'dono', usuario, nome from public.perfis
  where perfil = 'dono' and not exists (select 1 from campanhas.papeis where papel = 'dono')
  on conflict (user_id) do update set papel = 'dono';
update campanhas.papeis x set usuario = coalesce(x.usuario, p.usuario), nome = coalesce(x.nome, p.nome)
  from public.perfis p where p.user_id = x.user_id and (x.usuario is null or x.nome is null);

-- 2) O papel aqui não olha mais para o GGP
create or replace function campanhas.sou_dono() returns boolean
language sql stable security definer set search_path to '' as $$
  select exists (select 1 from campanhas.papeis x where x.user_id = auth.uid() and x.papel = 'dono')
$$;
create or replace function campanhas.meu_papel() returns text
language sql stable security definer set search_path to '' as $$
  select case p.papel
    when 'dono' then 'admin'  -- nas políticas, Dono tem tudo de admin; o que é só dele usa sou_dono()
    else coalesce(p.papel, case (select valor from campanhas.config where chave = 'acesso_aberto')
      when 'true' then 'admin' when 'leitura' then 'leitor' end)
  end
  from (select (select x.papel from campanhas.papeis x where x.user_id = auth.uid()) as papel) p
$$;
-- Nomes para o histórico dos registros (sem login nem papel)
create or replace function campanhas.nomes() returns table (user_id uuid, nome text)
language sql stable security definer set search_path to '' as $$
  select x.user_id, coalesce(x.nome, x.usuario) from campanhas.papeis x where campanhas.meu_papel() is not null
$$;
grant execute on function campanhas.sou_dono(), campanhas.meu_papel(), campanhas.nomes() to anon, authenticated;

-- A linha do Dono não pode ser alterada nem apagada pelo app
drop policy if exists gravar on campanhas.papeis;
create policy gravar on campanhas.papeis for all to public
  using (campanhas.sou_dono() and papel <> 'dono') with check (campanhas.sou_dono() and papel <> 'dono');

-- 3) No GGP: usuário criado para o Mapa de Campanhas não ganha mais perfil automático
create or replace function public.novo_usuario() returns trigger
language plpgsql security definer set search_path to 'public' as $$
begin
  if new.email like '%@campanhas.local' then return new; end if;
  insert into public.perfis (user_id, usuario, perfil)
  values (new.id, split_part(new.email, '@', 1), 'viewer')
  on conflict (user_id) do nothing;
  return new;
end $$;

-- 4) No GGP: leituras que valiam para qualquer login passam a exigir perfil no GGP (nada muda para quem usa o GGP)
alter policy ggp_parque_ler on public.parque using (public.meu_perfil() is not null);
alter policy ggp_crc_ler on public.crc using (public.meu_perfil() is not null);
alter policy ggp_recursos_ler on public.recursos using (public.meu_perfil() is not null);
alter policy ggp_anexos_ler on storage.objects using (bucket_id = 'anexos' and public.meu_perfil() is not null);
commit;
