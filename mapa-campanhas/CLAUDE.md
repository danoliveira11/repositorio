# Mapa de Campanhas – Frota 794AC / 793F (S11D)

> **Regra do projeto (Daniel):** leia este arquivo e o `CHANGELOG.md` antes de mexer no app, em vez de ler o código inteiro. A cada alteração: atualize este arquivo (se mudou estrutura, dados ou regras), acrescente uma entrada no `CHANGELOG.md` e faça commit com mensagem descritiva. O histórico do git é o registro das atualizações.

## O que é
App web (versões Celular e PC/Notebook, escolhidas na abertura) para gerir as campanhas de melhoria/inspeção da frota: mapa visual TAG × campanha, % de conclusão, registro por TAG (status, data, OS/OM, responsável, observação, campos extras, fotos antes/depois, histórico), cadastro de campanhas e frota, papéis de usuário e relatório em PDF (jsPDF + autotable, gerado no navegador).

## Arquitetura
- **Frontend**: um único `index.html` (HTML + CSS + JS vanilla, sem build). Bibliotecas: `@supabase/supabase-js@2.117.2` (jsdelivr), jsPDF 2.5.1 e jspdf-autotable 3.8.2 (cdnjs, carregados só ao exportar PDF).
- **Hospedagem**: GitHub Pages deste repositório, pasta `mapa-campanhas/`, branch `main`. URL: `https://danoliveira11.github.io/repositorio/mapa-campanhas/`.
- **Backend**: Supabase **GGP-S11D** (ref `ldvzqlnkkfbokydudlij`), mas numa área separada: schema **`campanhas`** (nada do schema `public` do GGP é alterado). O schema precisa estar em *Project Settings → API → Exposed schemas*.
- **Login**: próprio do app, separado do GGP (ver "Usuários e papéis").
- SQL versionado em `supabase/schema.sql` (estrutura, RLS, bucket, realtime) e `supabase/seed.sql` (dados iniciais vindos das planilhas "Melhorias em Andamento e Mapa de Campanha.xlsx" e "Campanha_Inspecao_Motor Tração.xlsx").

## Modelo de dados (schema `campanhas`)
A "data da campanha" mostrada nas telas é sempre `data.inicio` (campo Início do Cadastro; campanha nova já vem com a data do dia). Não use a coluna `created_at`: nas campanhas importadas ela é só o dia da importação.

| Tabela | Conteúdo |
|---|---|
| `campanhas` | `id`, `data` = `{nome, sigla, desc, inicio, status (Planejada/Em andamento/Concluída/Cancelada), ordem, campos:[{n,t:'texto'|'numero'}], anexos:[{p:caminho,n:nome do arquivo,t:'foto'|'arq'}]}` |
| `registros` | uma linha por campanha × TAG (`id = campanha|TAG`), `data` = `{s, d, os, r, o, x:{campo:valor}, fa:[paths], fd:[paths], h:[{t,u,s}], t, u}` |
| `frota` | `id` = TAG, `data` = `{serie, frota, hp}` |
| `papeis` | `user_id`, `usuario`, `nome`, `papel` = dono/admin/tecnico/leitor |

Status do registro: Pendente, Programado, Em execução, Com pendência, Concluído, N/A. **% = Concluído / (total − N/A).**
Fotos: bucket privado `campanhas-fotos`, caminho `<campanha>/<TAG>/<ts>-<rand>.jpg`, comprimidas no navegador (máx. 1600 px). Exibidas por signed URL (1 h).
Anexos de exemplo da campanha (desde 23/12 b): mesmo bucket, em `<campanha>/_anexos/`. Foto (comprimida para JPEG), PDF, Word, Excel ou PowerPoint, até 20 MB. Os tipos e o limite do bucket vêm de `supabase/anexos_campanha.sql`; tipo novo precisa entrar lá e em `MIME` no `index.html`.

## Usuários e papéis (cadastro próprio, separado do GGP desde 22/12 c)
**Regra do Daniel: acesso do Mapa de Campanhas e acesso do GGP são coisas distintas; criar, mudar ou remover num app não pode aparecer no outro.**
- Os dois apps usam o mesmo projeto Supabase (mesmo `auth.users`), mas o login do Mapa é `usuario@campanhas.local` e o do GGP `usuario@ggp.local`. O cadastro do Mapa é a tabela `campanhas.papeis` (`user_id, usuario, nome, papel`); o do GGP é `public.perfis`. Nenhum lê o do outro.
- O trigger `public.novo_usuario()` (do GGP, em `auth.users`) criava perfil no GGP para toda conta nova; agora ignora `@campanhas.local`. As leituras do GGP exigem perfil no GGP.
- Exceção: a conta do Dono (Daniel) é a mesma nos dois apps, com a mesma senha. Por isso o login tenta `@campanhas.local` e depois `@ggp.local`; conta do GGP sem linha em `campanhas.papeis` não entra.
- Criar, editar (nome e login) e remover: página Usuários → Edge Function `campanhas-usuarios` (`supabase/functions/campanhas-usuarios/index.ts`, ações `create`, `update` e `delete`, só para o Dono; o login do Dono não muda por aqui porque é o mesmo do GGP). Não use a `admin-users`, que é do GGP.
- SQL: `supabase/usuarios_separados.sql`.

| Papel | Pode |
|---|---|
| dono | tudo, e é o único que vê a página Usuários; a linha dele não pode ser alterada pelo app |
| admin | tudo do técnico, mais frota e excluir campanha |
| tecnico | criar e editar campanhas (inclusive marcar/desmarcar TAGs), registros (status, data, OS/OM, campos, observação) e fotos |
| leitor | só visualiza e exporta PDF; a página Cadastro não aparece para ele |

- Quem decide é o banco, nas políticas RLS: `campanhas.meu_papel()` (devolve `admin` para o Dono) e `campanhas.sou_dono()`. O app lê o papel por `rpc('meu_papel')` em `carregar()` (se falhar, assume leitor) e usa `can('dono'|'admin'|'edit')` só para mostrar ou esconder ações. `rpc('nomes')` dá os nomes para o histórico; só o Dono lê a tabela `papeis` inteira.
- `#usuarios` sem ser Dono e `#cadastro` para leitor voltam para o mapa, e os links ficam escondidos (`carregar()`).
- Regras do técnico em campanhas: `supabase/tecnico_campanhas.sql`.

## Duas versões: Celular e PC/Notebook (desde 22/12)
Um só `index.html`, mesmos dados e mesmas funções; muda o layout conforme `<html data-v="cel|pc">`, **escolhido pela pessoa** e nunca pela largura da tela.
- **Tela de escolha** `#escolha` (botões `[data-ver]`): aparece quando `<html>` não tem `data-v`; nesse estado o CSS esconde todo o resto, enquanto os dados já carregam por trás.
- `aplicarVer(v)` (script no `<head>`, roda antes de desenhar): define `data-v`, grava em `sessionStorage['mapa-campanhas-versao']` (vale por aba) e ajusta o `<meta viewport>` (PC usa `width=1280`, para o layout de computador aparecer inteiro mesmo num celular). `escolherVer(v)` troca com o app aberto; `escolherVer(null)` volta à escolha (botão `#trocaVer` no menu). `ver()` devolve a versão atual.
- **CSS**: a base é comum; ajustes em dois blocos, `[data-v=cel] …` e `[data-v=pc] …`. Não use `@media(max-width)`: ponha a regra no bloco da versão.
- **Celular**: coluna de até 520px, barra inferior `#bnav`, `#drawer` deslizante, diálogos em tela cheia, `table.list.stack` vira cartões. No mapa, `S.modo` = `camp` (`mapaCel()`: seletor `#mcSel`/`S.mc` e blocos `.tiles`, um por TAG) ou `mapa` (grade completa).
- **PC**: `body` em grid; o mesmo `#drawer` fica fixo na coluna esquerda e o ☰ recolhe (`menuPc()`, classe `semmenu` no `<html>`); `fecharMenu()` não faz nada no PC. `#dlgReg` em duas colunas.
- Ao mudar uma tela, confira **nas duas versões**.

## Mapa do código (`index.html`, ~790 linhas)
Tudo num `<script>` no fim do arquivo, dividido por comentários `/* ---------- nome ---------- */`. Ache com `grep -n "^/\* ----------\|^function \|^async function " index.html` e leia só o trecho necessário.
- **Topo do script**: `ST` (status), `SV`/`RGB` (cores), `PAP` (papéis), `S` (estado global: `camps`, `equip`, `usr`, `role`, filtros), `CONFIG` (URL/anon key do Supabase, `DOMINIO_LOGIN`, `BUCKET`), `DBX(t)` = `sb.schema('campanhas').from(t)`, helpers `esc`, `fmtD`, `today`, `can('admin'|'edit')`, `stats(c)` (contagem e %), `signAll(paths)` (signed URLs das fotos; `<img data-p>` é preenchida depois).
- **views / páginas** (desde 18/12 e o app tem 3 páginas no menu): **Mapa de status** `#painel` → `vPainel` (KPIs + mapa TAG × campanha com linha fixa "Progresso" no cabeçalho: % e barrinha por campanha, `tr.pcrow`, sticky em top:188px; + barras). O cabeçalho do mapa tem 3 linhas fixas: `tr.dtrow` (data de início, 38px), `tr.nmrow` (nomes, top:38px, 150px) e `tr.pcrow`; mudou uma altura, ajuste os `top` das seguintes. Ordem das campanhas: `campPorData()` = `data.inicio` crescente, sem data no fim (na ordem do cadastro); Gestão e Cadastro seguem em `campList()` (campo `ordem`). **Mapa consolidado** `#consolidado` → `vConsol` (desde 23/12; botão amarelo no Mapa de status, sem item próprio no menu): tabela `table.cons` com #, campanha, data início, aderência (= `stats(c).p`, em barra) e status, mesma ordem e mesmo filtro `S.fil`; no celular cada linha vira cartão; **Gestão de campanhas** `#gestao` (alias antigo `#campanhas`) → `vCamps` (cards com %, nº de TAGs com foto) e `#c-<id>` → `vCamp` (tabela por TAG com status, OS/OM e coluna Evidências; toque na linha abre o registro; "Sem foto" em vermelho quando Concluído sem evidência; sem botão de editar cadastro); **Cadastro** `#cadastro` → `vCad` (tabela das campanhas; linha `tr[data-cad]` abre `openCamp`; "+ Nova campanha"), com sub-abas `cadTabs()` para `#frota` → `vFrota` e `#usuarios` → `vUsers` (só Dono; ver "Usuários e papéis"). `NAV` mapeia hash → aba ativa; `route()`, `render()`. `stats(c)` devolve também `ev` (TAGs com alguma foto).
- **registro (tag)**: `openReg(cid,tag)` abre `#dlgReg`; `segDraw` (botões de status), `fotoDraw`/`addFotos`/`shrink` (fotos → bucket), `saveReg` (upsert em `registros`, acrescenta `h[]`, apaga do bucket fotos removidas).
- **campanha (cadastro)**: `openCamp`/`saveCamp` (upsert em `campanhas`, insere/apaga linhas de `registros` conforme TAGs marcadas). Anexos de exemplo: estado de edição em `CX`, `addAnexos` envia na hora, `saveCamp` grava a lista e apaga do bucket os removidos, e fechar sem salvar apaga os recém-enviados (evento `close` do `#dlgCamp`). `anxHtml(l,ed)` desenha no cadastro e na seção "Exemplo de aplicação" de `vCamp` (só aparece se houver anexo; o leitor também vê); `abrirArq` abre PDF em outra aba e baixa os demais. Campos extras: textarea, uma linha por campo, sufixo `:n` = número.
- **frota**: `openEq`/`saveEq`.
- **PDF**: `exportPdf(id)` carrega jsPDF sob demanda; capa, barra de %, tabela colorida por status, páginas de fotos antes/depois (`imgData` reduz para 1000 px).
- **eventos**: um listener de `click`, `change`, `input` e `submit` no `document` (delegação por `data-*` e `id`).
- **dados**: `carregar()` (lê as 4 tabelas + `rpc('nomes')`, monta `S.camps[id].tags`, lê `S.role` do banco), `sessao(u)` (com ou sem usuário; liga realtime uma vez), `start()`, login em `#fLogin`.

## Identidade visual (Sotreq, desde 18/12 d) e menu no padrão GGP (desde 18/12 g)
Layout copiado do GGP (ggp-gestao-paradas): topo `header.top` grafite com selo amarelo "MC", título, subtítulo amarelo e linha da frota, faixa amarela de 6px; abaixo uma barra branca fixa `.tabs#tbar` com botão ☰ `#menuBtn`, nome da página `#curPage` (de `TIT`) e à direita `#me` (login/sair). Menu lateral `aside.drawer#drawer` (deslizante no celular, fixo no PC; grafite, itens com ícone SVG, item ativo com borda amarela) com `nav#nav`: Mapa de status, Gestão de campanhas, Cadastro de campanhas e, em "Configurações", Frota e Usuários; rodapé `#drFoot` mostra quem está logado. `abrirMenu()/fecharMenu()`; fecha no ✕, no fundo escuro `#scrim`, com Esc e ao trocar de página (`route()`). KPIs no estilo GGP (número em seta colorida `--k`, bolinha no canto). Para incluir página nova: link em `#nav` (e em `#bnav`, se for principal), entrada em `NAV` e `TIT`, e a view em `render()`.
Paleta em `:root` (não usar cores soltas fora dela): `--page` #E7E9EC fundo, `--bg` #FFF painéis, `--soft` #F4F5F7, `--ink` #1D1F22, `--mut` #5E646C, `--line` #D2D6DB, `--y` #F2B300 amarelo Sotreq/Cat (destaque, botão principal, aba ativa), `--band` #24272B grafite (cabeçalho, th de tabela). Status: Pendente #C9CDD2, Programado #1F6FB2, Em execução #E8891C, Com pendência #D3392A, Concluído #2E9E4F. Fontes Barlow (texto) e Barlow Condensed (`--hf`, títulos/números/menus). Raio 8px. Mesma linguagem visual do GGP. PDF usa grafite + faixa amarela.
Conferir visual sem Supabase: servir o index.html com um mock de `window.supabase` (dados de /home/user/app/seed) via Playwright `page.route` no CDN do supabase-js.

## Armadilhas conhecidas
- Uma classe com `display` próprio vence o atributo `hidden` do HTML. Por isso existe a regra global `[hidden]{display:none!important}` no CSS: não remova. (Foi a causa da tela de login presa por cima do app em 18/12.)
- Ao testar, confira a visibilidade real (`getComputedStyle(el).display`), não só `el.hidden`.

## Validar sintaxe antes de publicar
```
sed -n '/^<script>$/,/^<\/script>/p' index.html | sed '1d;$d' > /tmp/app.js && node --check /tmp/app.js
```

## Acesso sem login
`campanhas.config`, chave `acesso_aberto`: `'true'` = sem login pode tudo (modo de 17/12, `supabase/acesso_aberto.sql`); `'leitura'` = sem login só visualiza; `'false'` = login obrigatório. Os modos `'leitura'` e a trava de papéis só para o Dono vêm de `supabase/permissoes.sql`, que deixa em **`'false'`: login obrigatório, decisão do Daniel em 2026-12-22**. Trocar depois: `update campanhas.config set valor='...' where chave='acesso_aberto';`.
A sessão do Supabase deste app fica numa chave própria do localStorage (`mapa-campanhas-auth`), separada da do GGP. A tela de login abre sozinha só quando `meu_papel()` devolve nulo para quem não está logado (login obrigatório), sem o botão "Continuar sem login"; nos outros modos, só pelo botão Entrar. Se a carga falhar, mostra o erro com "Tentar de novo". Se a sessão salva falhar, `sessao()` descarta essa sessão local e tenta sem login.
