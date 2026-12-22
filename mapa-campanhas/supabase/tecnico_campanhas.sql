-- Técnico também cadastra e edita campanhas (pedido do Daniel em 2026-12-22). Rodar depois de usuarios_separados.sql.
-- Excluir a campanha inteira continua só para admin e Dono.
begin;
drop policy if exists gravar on campanhas.campanhas;
drop policy if exists incluir on campanhas.campanhas;
create policy incluir on campanhas.campanhas for insert to public with check (campanhas.meu_papel() in ('admin','tecnico'));
drop policy if exists alterar on campanhas.campanhas;
create policy alterar on campanhas.campanhas for update to public
  using (campanhas.meu_papel() in ('admin','tecnico')) with check (campanhas.meu_papel() in ('admin','tecnico'));
drop policy if exists excluir on campanhas.campanhas;
create policy excluir on campanhas.campanhas for delete to public using (campanhas.meu_papel() = 'admin');
-- Desmarcar uma TAG ao editar a campanha apaga o registro dela
alter policy excluir on campanhas.registros using (campanhas.meu_papel() in ('admin','tecnico'));
commit;
