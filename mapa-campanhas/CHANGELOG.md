# Changelog – Mapa de Campanhas

## 2026-12-17
- Primeira versão: mapa TAG × campanha, % por campanha, registro por TAG com OS/OM e fotos antes/depois, cadastro de campanhas e frota, papéis (admin/técnico/leitor) com o mesmo login do GGP, relatório PDF.
- Dados iniciais importados das planilhas: 30 campanhas, 894 registros, 34 equipamentos.
- Acesso aberto sem login (temporário, pedido do Daniel): visitantes sem login agem como admin; login do GGP opcional pelo botão "Entrar".
- Documentação: mapa do código e regra de manter CLAUDE.md + CHANGELOG atualizados a cada mudança.
- Correção: navegador com login antigo do GGP salvo (mesmo endereço github.io, mesma chave de sessão do Supabase) podia travar a abertura. Agora, se a sessão salva falhar ou não tiver perfil, o app descarta essa sessão local e entra sem login; `getSession` e a carga têm tempo-limite; erros de abertura aparecem na tela.
