# Changelog – Mapa de Campanhas

## 2026-12-17
- Primeira versão: mapa TAG × campanha, % por campanha, registro por TAG com OS/OM e fotos antes/depois, cadastro de campanhas e frota, papéis (admin/técnico/leitor) com o mesmo login do GGP, relatório PDF.
- Dados iniciais importados das planilhas: 30 campanhas, 894 registros, 34 equipamentos.
- Acesso aberto sem login (temporário, pedido do Daniel): visitantes sem login agem como admin; login do GGP opcional pelo botão "Entrar".
- Documentação: mapa do código e regra de manter CLAUDE.md + CHANGELOG atualizados a cada mudança.
- Correção: navegador com login antigo do GGP salvo (mesmo endereço github.io, mesma chave de sessão do Supabase) podia travar a abertura. Agora, se a sessão salva falhar ou não tiver perfil, o app descarta essa sessão local e entra sem login; `getSession` e a carga têm tempo-limite; erros de abertura aparecem na tela.

## 2026-12-18
- Correção: a tela de login aparecia sozinha e impedia o uso. Agora o app nunca abre a tela de login por conta própria; se algo falhar, mostra a mensagem de erro com "Tentar de novo" e "Entrar com usuário".
- A sessão do app passou a ter chave própria no navegador (`mapa-campanhas-auth`), separada da sessão do GGP, para um não travar o outro. O usuário e a senha continuam os mesmos.
- `campanhas.meu_papel()`: no modo aberto, usuário logado sem perfil no GGP também entra como admin.
- Rótulo de versão no topo e na tela de login ("versão 18/12 b") para confirmar qual versão o navegador está mostrando.
- **Causa real do "não consigo entrar"**: a classe `.login{display:grid}` vencia o atributo `hidden`, então a tela de login ficava sempre por cima do app, mesmo com o app carregado por trás, e os botões pareciam não fazer nada. Corrigido com `[hidden]{display:none!important}` (versão 18/12 c). Ao esconder qualquer elemento que tenha classe com `display` próprio, confie nessa regra global.
- **Identidade visual Sotreq (versão 18/12 d)**: visual corporativo/sistêmico. Cabeçalho grafite (#24272B) fixo com faixa amarela (#F2B300), marca e menu em caixa alta condensada, aba ativa sublinhada em amarelo; fontes Barlow / Barlow Condensed (mesmas do GGP); botões principais amarelos com texto escuro; painéis brancos sobre fundo cinza (#E7E9EC); KPIs com borda esquerda colorida; cabeçalhos de tabela grafite; cards e diálogos com borda superior amarela; cores de status alinhadas ao GGP; PDF com cabeçalho grafite + faixa amarela. No celular o subtítulo do topo some.
- **App em 3 páginas (versão 18/12 e)**, pedido do Daniel: menu agora é *Mapa de status* · *Gestão de campanhas* · *Cadastro*. Gestão = execução e evidências por TAG (status, OS/OM, fotos antes/depois; mostra quantas TAGs têm foto e marca "Sem foto" nas concluídas sem evidência). Cadastro = tabela de campanhas (nova/editar/excluir) com sub-abas Frota e Usuários. O botão "Editar campanha" saiu da Gestão e foi para o Cadastro.
- Correção: no celular as tabelas não viravam lista com rótulos (a regra `table.list td` vencia `.stack td`); agora usam `table.list.stack`.
- **% no mapa (versão 18/12 f)**, pedido do Daniel: o Mapa de status ganhou a linha "Progresso" logo abaixo dos nomes das campanhas, com o % e uma barrinha verde de cada campanha. A linha fica fixa ao rolar. A antiga linha de % no rodapé do mapa saiu.
- **Layout no padrão do GGP (versão 18/12 g)**, pedido do Daniel: topo grande grafite com selo "MC" e faixa amarela (igual ao GGP), barra branca fixa com botão de menu ☰ e o nome da página, e menu lateral com ícones (Mapa de status, Gestão de campanhas, Cadastro de campanhas; Configurações: Frota e Usuários). As sub-abas do Cadastro saíram (Frota e Usuários estão no menu). Indicadores no estilo do GGP (número em seta colorida). Correção: o botão "Entrar" ficava invisível na barra branca.

## 2026-12-22
- **Duas versões do app: Celular e PC/Notebook (versão 22/12)**, pedido do Daniel. Ao abrir o link aparece uma tela com dois botões e a pessoa escolhe. A escolha vale enquanto a aba estiver aberta (F5 não pergunta de novo); abrir o link de novo mostra a tela outra vez. Para mudar no meio do uso: menu ☰ → *Trocar versão*.
- **Celular**: coluna única, letras e botões maiores, barra fixa embaixo (Mapa, Gestão, Cadastro), registro e cadastro em tela cheia, tabelas viram cartões. O mapa abre em *Por campanha* (escolhe a campanha e vê as TAGs em blocos coloridos com o nome); *Mapa completo* mostra a grade inteira com quadrados de 44 px.
- **PC/Notebook**: menu lateral sempre aberto (o ☰ recolhe), conteúdo na largura toda da janela, mapa preenchendo a tela, cabeçalho das tabelas fixo ao rolar, registro da TAG em duas colunas (dados à esquerda, fotos à direita).
- O layout não muda mais sozinho pela largura da tela: as regras `@media(max-width)` saíram e quem manda é a versão escolhida.
- O filtro de frota mostra "Todas as frotas" em vez de "Todas". Sem mudança no banco de dados.
- **Permissões por papel (versão 22/12 b)**, pedido do Daniel: *Técnico* preenche os registros (status, data, OS/OM, observação, campos extras e fotos); *Leitor* só visualiza e exporta PDF; a página *Usuários* aparece e funciona **só para o Dono** do GGP (antes qualquer administrador via). *Administrador* continua cuidando do cadastro de campanhas e da frota.
- O papel agora vem do banco (`campanhas.meu_papel()`), então o que a tela mostra é sempre o que o banco permite. O topo mostra o papel de quem está usando, com ou sem login.
- Banco: novo `supabase/permissoes.sql` (só o Dono grava papéis; novo modo opcional "sem login só visualiza").
- **Login obrigatório para todos**, decisão do Daniel: depois de escolher Celular ou PC, quem não está logado vai para a tela de login. Sem login o banco não entrega nenhum dado. Encerra o acesso aberto de 17/12.
- **Usuários separados do GGP (versão 22/12 c)**, pedido do Daniel: criar um acesso no Mapa de Campanhas fazia a pessoa aparecer no GGP. Causa: a página Usuários usava a função de cadastro do GGP e, além disso, um gatilho do banco criava perfil no GGP para toda conta nova. Agora o Mapa tem cadastro, logins (`@campanhas.local`) e função próprios (`campanhas-usuarios`), e quem tem só login do GGP não entra mais no Mapa. A página Usuários ganhou o botão *Remover*. O Dono continua com a mesma conta nos dois apps.
- Banco: `supabase/usuarios_separados.sql`.
- **Editar usuários (versão 22/12 d)**, pedido do Daniel: na página Usuários, o botão *Editar* muda o nome e o login. A senha e o papel não mudam. No cadastro do Dono só o nome é editável, porque o login é o mesmo do GGP. Ação `update` na função `campanhas-usuarios`.
- **Técnico cadastra campanhas (versão 22/12 e)**, pedido do Daniel: além de preencher os registros, o Técnico agora cria e edita campanhas. Para o Leitor, a página Cadastro e todas as ações de preenchimento não aparecem. Excluir campanha e editar a frota continuam com Administrador e Dono. Banco: `supabase/tecnico_campanhas.sql`.


## 2026-12-23
- **Mapa Consolidado (versão 23/12)**, pedido do Daniel: botão no Mapa de status que abre uma tabela no modelo da planilha dele, com número, campanha, data de início, aderência (% em barra verde) e status. Tem o mesmo filtro por status; tocar no nome abre a campanha.
- **Data no Mapa de status**, pedido do Daniel: a data de início aparece acima do nome de cada campanha e o mapa fica em ordem crescente de data. No celular, em *Por campanha*, a data aparece acima do nome escolhido e a lista segue a mesma ordem. Campanhas sem data ficam no fim com "—" até a data ser preenchida no Cadastro.
- Sem mudança no banco de dados.
- **Fotos e anexos da campanha (versão 23/12 b)**, pedido do Daniel: no Cadastro, cada campanha aceita fotos e arquivos (PDF, Word, Excel, PowerPoint, até 20 MB cada) que mostram como ela deve ser aplicada. Aparecem para todos na página da campanha, na seção *Exemplo de aplicação*. Quem inclui e remove: Técnico, Administrador e Dono.
- Banco: `supabase/anexos_campanha.sql` (o bucket de fotos passa a aceitar esses tipos de arquivo; permissões iguais).
