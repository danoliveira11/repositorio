# Changelog – GGP

Histórico de alterações relevantes no app. Entradas novas sempre no topo. Ver `CLAUDE.md` para o contexto de arquitetura/regras por trás de cada mudança.

## 2026-12-22 — Usuários do Mapa de Campanhas deixam de aparecer no GGP

Pedido do Daniel: os acessos do GGP e do Mapa de Campanhas são distintos. Sem mudança no site; só no banco (script em `mapa-campanhas/supabase/usuarios_separados.sql`):

- O gatilho `novo_usuario()` (em `auth.users`) não cria mais `perfis` para contas `@campanhas.local`.
- As leituras de `parque`, `crc`, `recursos` e do bucket `anexos` que valiam para qualquer login agora exigem perfil no GGP. Nada muda para quem usa o GGP.

## 2026-12-21 — Nova coluna "Envio para Reforma" no Parque reserva

Pedido: adicionar uma coluna de "Envio para Reforma" no Parque reserva — quantidade de itens em envio pra reforma, igual às outras colunas de saldo por local (SALDO CRC, SALDO DISPONÍVEL MRO/TENDA/COMODATO).

- Nova coluna numérica "ENVIO PARA REFORMA" na tabela do Parque reserva, no formulário de novo item/edição, na exportação e importação por planilha (Excel), e como mais um KPI somado no topo da tela.
- Arquivos: `index.html` (`PQ_COLS`, `renderParque`, `openPq`/`$('pqSave').onclick` — já genéricos via `PQ_COLS`, não precisaram de mudança —, `exportParque`, `parseParque`, `#pqdlg`). Sem mudança de schema (campo novo dentro do `data jsonb` já existente) nem de Edge Function.
- Validado com Playwright: criei um item pelo formulário real com o campo preenchido, confirmei a célula na tabela e o KPI somado, reabri o item e confirmei o valor salvo, exportei e conferi a coluna na planilha gerada, e importei uma planilha real com a coluna preenchida confirmando que o valor foi lido certo.

## 2026-12-17 — Campo vazio no Parque reserva mostra "–" em vez de ficar em branco

Pedido: deixar mais visual/intuitivo — no Parque reserva, todo campo sem valor deve mostrar um traço, não ficar vazio. Só quando realmente não tiver nada — um valor 0 de verdade continua mostrando "0".

- Na tabela do Parque reserva: Part Number, Tipo, as 10 colunas numéricas (TAT, Necessário, Total, Vale, Sotreq, Comodato, Saldo CRC, MRO, Tenda, Saldo comodato) e Observação agora mostram "–" quando vazios, em vez de célula em branco.
- Arquivo: `index.html` (`renderParque`). Sem mudança de schema nem de Edge Function.
- Validado com Playwright: item de teste com campos realmente vazios e campos com 0 de verdade (`tat:0`, `crc:0`) — confirmado que só os vazios viraram "–" e os zeros continuaram "0".

## 2026-12-17 — Novo card "Backlogs P0" no relatório de Feedback da parada

Pedido: adicionar o card de P0 no relatório de feedback — contagem de backlogs gerados na inspeção antes de trocar o componente.

- Novo campo **P0** na seção "Ordens consideradas para a parada" do formulário de feedback, ao lado de Programado/Executado/Não executados/Extra executado/Po.
- Aparece como card de destaque (igual aos outros: Duração prevista, Duração real, Desvio de prazo etc.) no relatório — tanto no preview ao vivo quanto no PDF — e como coluna na tabela de Ordens, inclusive no HTML copiado pro e-mail.
- Arquivo: `index.html` (`fbNovo`, formulário de "Ordens consideradas", `fbPageHtml`, `fbEmailHtml`, CSS `.fbp .rp-kpis`). Sem mudança de schema nem de Edge Function.
- Validado com Playwright: preenchi o campo pelo formulário de verdade, confirmei o card aparecendo no preview com o valor certo, a coluna na tabela de Ordens, e o mesmo dado presente no HTML gerado pro e-mail.

## 2026-12-17 — Corrige não conseguir desmarcar um responsável depois de marcado

Pedido: depois de marcar ("flegar") um responsável na lista "Responsável (usuário do sistema)" de uma ação, não dava mais pra desmarcar ("desflegar") — o checkbox voltava sozinho.

- **Causa**: regressão da correção anterior (CHANGELOG 2026-12-03, `respSincroniza`). A função rodava tanto quando o texto mudava quanto quando qualquer checkbox da lista mudava, e sempre tentava marcar de volta qualquer nome presente no texto cuja caixa estivesse desmarcada — inclusive logo depois de o próprio usuário desmarcar uma caixa (o nome ainda estava no texto, só seria removido dele no fim da mesma função). Resultado: desmarcar qualquer responsável desfazia sozinho a própria ação.
- **Correção**: `respSincroniza` ganhou um parâmetro (`doTexto`) que só é `true` quando quem mudou foi o campo de texto (ou ao abrir o modal) — nunca depois de um clique na própria lista de checkboxes. Clicar numa caixa agora só reflete o estado atual das caixas no texto, nunca volta a marcar nada.
- Arquivo: `index.html` (`respSincroniza`, `openAc`, listeners de `#aRespList`/`#aResp`). Sem mudança de schema nem de Edge Function.
- Validado com Playwright: marcar um responsável com clique real, desmarcar com clique real (continua desmarcado), salvar e reabrir a ação e desmarcar de novo (continua funcionando), e confirmado que digitar um nome que bate com usuário cadastrado ainda vincula sozinho (o fluxo que a correção anterior resolveu continua funcionando).

## 2026-12-14 — Corrige de vez o anexo do responsável: regra CSS escondia o botão pra todo mundo, mesmo já vinculado certinho

Pedido: o Bruno Colombo continuava sem conseguir anexar numa ação da CA104/CA114, mesmo depois do redeploy da Edge Function e da correção do vínculo automático (entradas anteriores). O usuário pediu pra verificar com muita atenção e mandou prints.

- **Investigação**: o print mostrou o diálogo de anexos sem nenhum botão "Adicionar arquivos" — só a mensagem "Nenhum anexo ainda..." (a mensagem de quem TEM permissão) e o botão "Fechar". Isso é contraditório à primeira vista (se o texto mostrado é o de quem tem permissão, o botão deveria aparecer) — a pista de que tinha uma segunda causa escondida, não só o vínculo do responsável.
- **Causa raiz, achada ao reler a regra CSS que esconde botões de escrita pra Visualizador**: `.anx-drop` (a área com o botão "Adicionar arquivos") estava incluída na regra `body.ro ...{display:none!important}` — a mesma regra que esconde "Nova ação", "Editar dados da troca" etc. para qualquer Visualizador. Só que o botão de anexo **não deveria** estar nessa regra: a permissão dele depende de qual ação é (o responsável vinculado só pode mexer na própria ação), e isso já era decidido certinho, por ação, dentro de `renderAnx()`. Só que a regra CSS com `!important` escondia o botão de **qualquer** Visualizador, sem exceção — inclusive de quem estava corretamente vinculado como responsável via `respIds`. A lógica de permissão em JS sempre esteve certa; o CSS por cima simplesmente nunca deixava aparecer, pra ninguém, desde que essa regra foi escrita.
- **Segunda causa, encontrada ao testar a correção**: simplesmente tirar `.anx-drop` da regra CSS não bastava — `$('anxDrop').hidden=...` (o jeito como o JS tentava esconder/mostrar) não tem efeito nenhum, porque o elemento também tem uma regra de classe própria (`.anx-drop{display:flex;...}`) que, sem `!important`, ainda vence o `[hidden]` padrão do navegador. Corrigido pra também setar `style.display` direto via JS, que realmente vence.
- **Por que as duas correções anteriores (redeploy da Edge Function, vínculo automático do nome) não resolveram sozinhas**: elas corrigiam partes reais e necessárias do problema (a Edge Function reconhecer `respIds`, e o Bruno estar de fato vinculado como responsável), mas a regra CSS, um bug totalmente separado e anterior a essas correções, continuava escondendo o botão de qualquer forma — por isso parecia que "nada resolvia".
- Arquivo: `index.html` (regra CSS de `body.ro`, `renderAnx`). Sem mudança de schema nem de Edge Function.
- Validado com Playwright simulando o papel de Visualizador de verdade (`role='viewer'`), não só em modo local/demo (que nunca exercita esse caminho, já que nele `ro()` é sempre falso): confirmei que o botão aparece pro responsável vinculado, continua escondido pra um Visualizador qualquer (sem regressão), aparece normalmente pra Editor/Dono, e testei o upload de ponta a ponta — clique real, arquivo real, Edge Function simulada por resposta mockada — confirmando que o anexo é salvo e aparece na lista.

## 2026-12-03 — Nome digitado em "Responsável" vincula sozinho ao usuário do sistema correspondente

Pedido: o Bruno continuou sem conseguir anexar numa ação da CA114 mesmo depois do redeploy da Edge Function (entrada anterior). O usuário sugeriu que o campo Responsável devia atrelar automaticamente a um usuário cadastrado, pra já liberar o acesso sozinho.

- **Causa real** (iniciou duas entradas atrás, mas só ficou clara agora): o campo "Responsável" (texto livre) e a lista "Responsável (usuário do sistema)" (checkboxes, que geram `respIds` — o que realmente dá acesso) são preenchidos de forma independente. É possível digitar um nome no texto livre sem marcar a caixinha da pessoa — a ação mostra o nome normalmente, mas `respIds` fica vazio e `podeResp()` nega acesso. Foi exatamente o caso: "Bruno" estava só no texto, nunca tinha sido marcado na lista.
- **Correção**: o texto livre e a lista de checkboxes agora ficam sincronizados nos dois sentidos. Digitar (ou já ter digitado) o nome de alguém cadastrado marca sozinha a caixa correspondente — sem precisar abrir a lista manualmente — liberando o acesso daquela pessoa. Isso acontece: (a) toda vez que a ação é aberta pra edição (silencioso, corrige sozinho ações antigas com esse problema assim que alguém abrir e salvar de novo) e (b) sempre que o campo de texto perde o foco depois de editado (com um aviso). Nomes que não batem com nenhum usuário cadastrado (terceirizados, por exemplo) continuam no texto normalmente, sem serem mexidos. Desmarcar uma caixa também tira o nome do texto.
- Arquivos: `index.html` (`respSincroniza`, `openAc`, listeners de `#aRespList`/`#aResp`). Sem mudança de schema nem de Edge Function.
- Validado com Playwright: reproduzi o cenário exato (ação com "Bruno Silva" só no texto livre, `respIds` vazio, sem acesso) e confirmei que simplesmente abrir a ação já marca a caixa dele sozinha, e que salvar (sem mexer em mais nada) já dá acesso; testei também digitar nomes novos e um nome externo não cadastrado, que fica intacto no texto.
- **Ação imediata pro Bruno**: abra a ação da CA114 onde ele está como responsável e clique em Salvar (não precisa mudar nada) — isso já vincula o acesso dele.

## 2026-12-03 — Redeploy da Edge Function `acao-responsavel` (anexo do responsável falhando pra quem está só na lista de vários responsáveis)

Pedido: o Bruno, responsável por uma ação, não conseguia anexar arquivo nela.

- **Causa**: o código-fonte de `acao-responsavel` (`supabase/functions/acao-responsavel/index.ts`) já reconhece tanto o campo antigo `respId` (um só responsável) quanto o novo `respIds` (lista, vários responsáveis por ação) — igual ao cliente. Mas a versão **publicada** no Supabase estava desatualizada, de antes da migração pra múltiplos responsáveis: só reconhecia `respId`, então qualquer responsável que só estivesse em `respIds` (como o Bruno) tomava 403 ao tentar pegar a signed upload URL ou confirmar o anexo — o anexo nem chegava a ser enviado.
- **Correção**: refeito o deploy da função com o código-fonte atual (sem nenhuma mudança de código — só sincronizar o que já estava certo no repositório com o que está rodando em produção).
- **Lição**: toda vez que o código de uma Edge Function mudar no repositório, ela precisa ser redeployada (`npx supabase functions deploy <nome>` — ver seção "Edge Functions" do `CLAUDE.md`); se isso for esquecido numa sessão, o bug só aparece bem depois, de forma só prática (alguém específico não consegue fazer algo), sem nenhum erro visível no código-fonte.
- Edge Function: `acao-responsavel` (redeploy, sem mudança de código). Sem mudança de `index.html`/schema.

## 2026-11-30 — A classificação configurada do Status OS agora sempre vale no DE-PARA (antes, Status OM "Encerrado"/"Cancelado" sobrepunha)

Pedido: uma OS com Status OS "9. Ag. Expedição" (configurado como Pendente na tela de classificação) estava aparecendo como "OK" — o usuário apontou que tem que obedecer a classificação feita no site.

- **Causa**: a regra de que Status OM contendo "Encerrado"/"Cancelado" classifica sempre como OK/Cancelada era fixa e vinha **antes** da classificação configurada manualmente por Status OS — ou seja, mesmo que o usuário tivesse classificado "9. Ag. Expedição" como Pendente, um Status OM "Encerrado" (comum no SAP mesmo quando a peça ainda não foi despachada) sobrepunha essa escolha.
- **Correção**: invertida a ordem. Agora, se o Status OS tiver uma classificação configurada na tela "Configurar classificação dos status", ela **sempre** vale — a regra automática por Status OM só entra pra Status OS que ainda não foram classificados manualmente.
- Texto da própria tela de configuração atualizado pra explicar a nova ordem.
- Arquivo: `index.html` (`carteiraClassificar`, texto de `renderCarteira`). Sem mudança de schema nem de Edge Function.
- Validado com Playwright: reproduzi o caso (OS com Status OM "Encerrado" e Status OS "9. Ag. Expedição") — antes de configurar, dava OK (regra automática); depois de configurar "Ag. Expedição" como Pendente pela tela de verdade (clique real no select + Salvar classificação), o DE-PARA passou a respeitar Pendente mesmo com o Status OM "Encerrado".

## 2026-11-30 — Corrige DE-PARA errado por OS duplicada na Carteira Geral

Pedido: o usuário reportou uma OS do Backlog de aplicação classificada como "OK" quando deveria estar "Pendente" — suspeita de erro na classificação dos status.

- **Causa**: a Carteira Geral permitia a mesma OS ficar lançada mais de uma vez pra uma mesma frota (cadastro manual duplicado, ou reimportação de planilha em modo "adicionar" sem checar se a OS já existia). O DE-PARA (`carteiraDePara`) pegava sempre o **primeiro** registro encontrado pra aquela OS — se essa fosse uma entrada antiga (ex.: de uma importação anterior, já com Status OM "Encerrado"), o status real e mais atual (de uma entrada posterior, ainda em aberto) era ignorado.
- **Correção**: `carteiraDePara` agora, quando há mais de um registro pra mesma OS+frota, usa sempre o de `atualizado` mais recente. Além disso, pra impedir que o problema continue crescendo: criar uma OS manualmente com número já existente na mesma frota agora é bloqueado (pede pra editar a existente); e reimportar planilha em modo "adicionar" passou a atualizar o registro existente da OS em vez de duplicar.
- **Aviso visual**: a tela da Carteira Geral agora detecta e destaca (com um aviso no topo e as linhas marcadas) qualquer OS ainda duplicada na frota selecionada, pra o Editor/Dono poder excluir a repetição antiga manualmente — a correção automática já evita o status errado, mas o dado duplicado em si só se resolve excluindo.
- Arquivos: `index.html` (`carteiraAchados`/`carteiraDePara`, `renderCarteira`, `$('ctgSave').onclick`, import por planilha da Carteira Geral). Sem mudança de schema nem de Edge Function.
- Validado com Playwright: reproduzi o cenário exato (duas entradas da mesma OS, uma antiga "Encerrado"/OK e uma nova ainda em aberto) e confirmei que o DE-PARA passa a dar o status correto (Pendente); confirmei o aviso e o destaque na tela da Carteira Geral; confirmei que criar uma OS manual duplicada é bloqueado; e que reimportar uma planilha com uma OS já existente atualiza em vez de duplicar.

## 2026-11-30 — Desvios do Feedback da parada ganham início/fim com hora e tipo (Desvio ou Atraso)

Pedido: no Feedback da parada, colocar data de início e fim dos desvios (com hora) e indicar se cada um é desvio ou atraso.

- Cada desvio apontado trocou os campos antigos (horas + minutos digitados à parte, e uma data sem hora) por **Início** e **Fim** (data e hora, igual ao cronograma da parada) — o tempo do desvio agora é sempre calculado automaticamente a partir desses dois campos, igual ao desvio de prazo do cronograma. Mostrado ao vivo na tela conforme o usuário digita.
- Novo campo **Tipo**: Desvio ou Atraso, por item.
- O relatório (preview, e-mail, PDF) passou a mostrar Tipo e o período (início – fim) de cada desvio, em vez de só uma data.
- Indicadores (Pareto de motivos, tempo total em desvios, filtro por motivo) e o cálculo do total de desvios no próprio feedback passaram a usar o novo cálculo automático.
- **Compatibilidade**: desvios lançados antes dessa mudança (só tinham minutos + data, sem hora) continuam mostrando o tempo certo — o cálculo cai para o valor antigo quando não há início/fim. Mas a edição deles agora só é possível preenchendo início/fim; não tem mais como editar só os minutos.
- Arquivos: `index.html` (`fbNovo`/`fbCalc`/`dvMin`/`DV_TIPOS`, `renderFb`, `fbPageHtml`, `fbEmailHtml`, indicadores em `renderInd`). Sem mudança de schema nem de Edge Function.
- Validado com Playwright: adicionei um desvio pelo formulário de verdade (clique em "+ Adicionar desvio", preenchimento real dos campos), confirmei o tempo calculado ao vivo, o total certo com dois desvios, o preview mostrando "Atraso" e o horário, e a leitura correta de um desvio no formato antigo (só minutos + data), sem quebrar nada.

## 2026-11-24 — Permite agendar mesmo sem componente disponível no parque reserva (com aviso permanente)

Pedido: a trava do parque reserva (TAT), que bloqueia agendar/mover uma troca quando não há componente disponível, estava sem saída além de usar outra data — o usuário precisa poder confirmar o agendamento mesmo assim, mas o aviso de indisponibilidade não pode desaparecer depois.

- O diálogo de indisponibilidade (`trvdlg`) ganhou um terceiro botão, "Agendar mesmo assim", ao lado de "Usar [data]" e "Entendi" — confirma o agendamento com a data originalmente escolhida (sem trocar nada) e grava um registro "Agendamento forçado" no histórico da troca, pra auditoria.
- Vale tanto pra salvar uma troca nova/editada (`$('save').onclick`) quanto pra arrastar no quadro (`travaMov`) — os dois caminhos que já mostravam esse aviso.
- **O aviso continua aparecendo depois**: não foi criada nenhuma flag de "ignorado" no card — a checagem do parque é recalculada a cada vez que a tela é desenhada, então o pilar "Componente reserva" continua marcando o item como indisponível, e agora também aparece na caixa de avisos do topo do Plano de ação (visível mesmo com o pilar fechado), até o parque normalizar de verdade.
- Arquivos: `index.html` (`mostrarTrava`, `travaMov`, `$('save').onclick`/`prosseguirSalvarTroca`, `maturidade`/`matHtml`, HTML do `#trvdlg`). Sem mudança de schema nem de Edge Function.
- Validado com Playwright: zerei o estoque de um componente no parque, tentei agendar uma troca pra uma data sem disponibilidade (clique real no botão "Novo card" → preencher → Salvar), confirmei que o diálogo abre e que "Agendar mesmo assim" salva a troca com a data escolhida e grava o histórico; testei também o caminho do arrastar no quadro (`travaMov`); e confirmei que o aviso aparece na caixa de avisos do Plano de ação mesmo com o pilar "Componente reserva" fechado.

## 2026-11-24 — Filtro e imagens nos pilares da Maturidade, Carteira de Backlog recolhível, e todos os blocos do Plano de ação começam fechados

Pedido: (1) filtro em Material de Instalação, Recursos e Insumos (pilares da Maturidade, dentro do Plano de ação); (2) botão de minimizar também nas duas listas da Carteira de Backlog; (3) as imagens cadastradas no Padrão de recursos (peça/recurso/insumo) aparecerem também no Plano de ação; (4) todos os blocos do Plano de ação devem começar recolhidos, só abrindo se o usuário clicar.

- **Filtro em Material de Instalação, Recursos e Insumos**: cada um desses 3 pilares ganhou busca (item/componente/orientação) + filtro por status (Solicitado/Pendente de ação/Disponível/Sem status), igual ao padrão já usado na Carteira de Backlog e no Plano de ação. Estado em `matFilter`, resetado ao trocar de troca. Como nas outras listas filtráveis do app, o filtro só esconde linhas da tabela — o resumo no cabeçalho continua contando todos os itens.
- **Imagens no Plano de ação**: os itens de Material de Instalação, Recursos e Insumos agora mostram, dentro do pilar, a mesma foto cadastrada no Padrão de recursos (quando existe) — miniatura clicável que abre a imagem ampliada, reaproveitando o visualizador que já existia na tela de Padrão de recursos.
- **Carteira de Backlog recolhível**: as duas listas (OS Material de Instalação, Backlog de aplicação) agora são blocos que abrem/fecham, com o resumo (contagem por status do DE-PARA) visível mesmo fechado; os botões "+ OS"/"Importar" e a tabela só aparecem depois de abrir.
- **Todos os blocos do Plano de ação começam fechados**: os pilares da Maturidade (inclusive Componente reserva) abriam automaticamente quando tinham algum item pendente, mesmo sem o usuário nunca ter clicado — removido; agora todo bloco (pilares e Carteira de Backlog) começa fechado e só abre com clique do usuário, com o estado lembrado entre redesenhos da tela como já acontecia nos outros blocos recolhíveis do app.
- Arquivos: `index.html` (`maturidade`, `matFilter`/`matFiltrar`/`matFiltroHtml`, `tab()` em `matHtml`, `carteiraSecHtml`, `renderCard`, `route`). Sem mudança de schema nem de Edge Function.
- Validado com Playwright: estado inicial fechado de cada bloco mesmo com pendência; imagem aparece e hidrata corretamente, clique real na miniatura abre o modal; filtro de busca e de status reduzem as linhas sem mudar o resumo do cabeçalho; clique real pra abrir um bloco (pilar e Carteira de Backlog) e confirmação de que o estado se mantém depois de um re-render real da tela.

## 2026-11-19 — Data de atualização no INFO CRC (corrigido: também aparece nas OS que já existiam)

Pedido: colocar a data de atualização no INFO CRC. Na primeira versão (campo novo `atualizado`, só gravado a partir de agora), o usuário testou em produção e não viu nenhuma data — porque todas as OS já cadastradas vieram de antes dessa mudança, então nenhuma tinha o campo ainda.

- Cada OS do CRC ganhou um campo `atualizado` (ISO, mesmo padrão já usado em Padrão de recursos e Carteira Geral), gravado ao criar/editar a OS, ao importar planilha e ao mudar o status pelo quadro (arrastar entre colunas). Isso por si só só vale a partir de agora — não resolve nada pra quem já tinha OS cadastradas.
- **Correção**: a tabela `crc` (como toda tabela com autor) já tinha, do lado do Postgres, uma coluna `updated_at` preenchida em **todo** `upsert` desde que a tabela existe — só que o app nunca lia essa coluna de volta (o adaptador só buscava `id,data`). Passou a buscar `updated_at` também (`sbAdapter`/`onSnapshot`) e guardar isso à parte, por OS, em `crcServerAt` (não dentro do item, pra não escrever esse valor de volta no próximo save). `crcAtualizadoDe(o)` usa `data.atualizado` quando existe e cai para `crcServerAt` quando não — então toda OS que já estava em produção passa a mostrar uma data correta (de quando foi gravada/importada por último), sem precisar esperar ser editada de novo.
- Arquivos: `index.html` (`sbAdapter`, `applyPending`, `crcAtualizadoDe`/`crcServerAt`, `renderCrc`, `$('crcSave').onclick`, `parseCrc`, handler de `drop` do quadro). Sem mudança de schema (a coluna já existia; só passou a ser lida) nem de Edge Function.
- Validado com Playwright: (a) fluxo local/demo, criando uma OS de verdade pelo formulário — mostra a data certa; (b) simulação do cenário de produção que causou o problema — OS sem `data.atualizado`, só com o `updated_at` do Postgres vindo do snapshot — confirmando que o cabeçalho mostra a data mesmo assim, e que uma OS com `data.atualizado` mais recente continua vencendo o `updated_at` mais antigo.

## 2026-11-18 — Corrige seleção de Responsável na ação e reforça a persistência dos blocos recolhíveis em todas as telas

Pedido: (1) o campo "Responsável (usuário do sistema)" na ação não deixava desmarcar um usuário já marcado com um clique normal; (2) revisar de novo o comportamento dos blocos que abrem/fecham sozinhos — o usuário reportou que, mesmo após a correção anterior (ver entrada abaixo, "Corrige blocos da Maturidade..."), o problema continuava acontecendo em algum lugar.

- **Responsável da ação**: campo trocado de `<select multiple>` para uma lista de checkboxes (padrão `.complist`, já usado em outro lugar do app para o mesmo tipo de seleção). O `<select multiple>` exigia Ctrl/Cmd+clique para desmarcar um item sem limpar os outros — um clique normal sempre trocava a seleção inteira pelo item clicado, então não tinha como sobrar menos de um item marcado só com clique simples. Com o checkbox, marcar/desmarcar qualquer um dos usuários é um clique normal, sem modificador.
- **Blocos recolhíveis (`<details>`) reabrindo sozinhos, causa real**: a correção anterior usava um único listener global (`document.addEventListener('toggle', fn, true)`) para gravar o estado em `detOpenState`. Testando com cliques reais (não só eventos sintéticos), esse listener global se mostrou pouco confiável para pelo menos um bloco (Indicadores → "Últimas alterações"): o clique real abria o bloco normalmente, mas o listener global não gravava o estado em `detOpenState`, então um redesenho da tela reabria/fechava o bloco de volta ao padrão.
- **Correção**: trocado o listener global por `wireDetOpen(root)` — liga o `.ontoggle` diretamente em cada `<details data-pkey>` dentro do container informado. Chamado explicitamente no fim de toda função de render que gera algum desses blocos: `renderCard`/`renderTrocas` (pilares da Maturidade, "Como funciona esse índice?", "Configurar índice", Modelos de plano e seu histórico), `renderInd` ("Últimas alterações") e `renderCarteira` ("Configurar classificação dos status", que ainda não tinha nenhuma chamada cobrindo ele). Ver convenção atualizada em `CLAUDE.md`.
- Arquivos: `index.html` (`aRespList`/`openAc`/`$('aSave').onclick` para o Responsável; `wireDetOpen` e suas chamadas para os blocos). Sem mudança de schema/Edge Function.
- Validado com Playwright, com cliques e seleções reais (não eventos sintéticos): (a) marcar/desmarcar vários usuários no Responsável só com clique simples, inclusive confirmando o `respIds` salvo na ação; (b) abrir cada um dos blocos recolhíveis com clique real, forçar um redesenho real da tela (troca de filtro/select/frota, ou chamando a própria função de render de novo, simulando o refresh automático de 60s) e confirmar que o estado aberto/fechado se mantém — inclusive o caso de Indicadores que tinha falhado com a correção anterior.

## 2026-11-18 — Novo status "Geração de OS" no INFO CRC

Pedido: adicionar o status "Geração de OS" ao INFO CRC.

- O quadro/lista do INFO CRC já aceitava qualquer texto de status vindo da planilha (um status não cadastrado em `CRC_ST` só caía num cinza padrão e ia para o fim da ordem — nada quebrava). O que faltava era dar a esse status específico uma cor e uma posição corretas na sequência.
- Adicionado `['GERACAO DE OS', '#5C6670']` como **primeiro** item de `CRC_ST` — antes de "Orçamentação", já que gerar a OS é a etapa anterior ao orçamento. Cor cinza-azulada neutra, para marcar visualmente uma etapa ainda bem inicial.
- Arquivo: `index.html` (`CRC_ST`). Sem mudança de schema/Edge Function.
- Validado com Playwright, inclusive contra os dados de exemplo (`CRC_EXEMPLO`, usados no modo local/demonstração): a coluna "Geração de OS" aparece primeiro no quadro, com a cor nova, contada certinho nos cartões de resumo e no gráfico de distribuição por status.

## 2026-11-18 — Corrige blocos da Maturidade "abrindo sozinhos" e adiciona importação por planilha na Carteira de Backlog

Pedido: (1) os blocos (pilares) da Maturidade, dentro do Plano de ação, estavam se abrindo sozinhos sem o usuário clicar; (2) adicionar importação por planilha nas duas listas da Carteira de Backlog (OS Material de Instalação e Backlog de aplicação), que até então só aceitavam lançamento manual item por item.

- **Causa do bug**: os blocos recolhíveis (`<details>`) dos pilares da Maturidade calculavam o atributo `open` direto dos dados (`pend ? ' open' : ''`) toda vez que a tela era desenhada de novo. Isso por si parecia inofensivo, mas a tela de uma troca redesenha inteira — inclusive a Maturidade — a cada 60 segundos (atualização automática) e a cada tecla digitada nos filtros (inclusive os novos filtros de Carteira de Backlog e Responsável/Prioridade adicionados há pouco). Resultado: se o usuário fechava manualmente um bloco com pendência, o próximo redesenho silencioso reabria ele sozinho.
- **Correção**: novo helper `detOpen(key, padrão)` guarda o estado real que o usuário escolheu (aberto/fechado) num objeto `detOpenState`, atualizado por um listener global do evento `toggle`. Aplicado aos 4 pilares com detalhe (Componente reserva/Material de Instalação/Recursos/Insumos), ao "Como funciona esse índice?", ao "Configurar índice" e ao "Configurar classificação dos status" da Carteira Geral — nenhum desses blocos deve mais mudar de estado sozinho, em nenhuma tela.
- **Importação por planilha na Carteira de Backlog**: as duas listas (OS Material de Instalação, Backlog de aplicação) ganharam botão "Importar (Excel)", com as mesmas colunas aceitas da Carteira Geral (OS, Descrição, Quantidade — Quantidade só vale para Material de Instalação) e a mesma escolha adicionar/substituir das outras importações do app.
- Arquivos: `index.html` (`matInfoHtml`, `tab()` em `matHtml`, `renderCarteira`, novo handler `$('ctpIn').onchange`, botões `data-ctpimp`). Sem mudança de schema/Edge Function.
- Validado com Playwright: (a) simulei abrir → fechar manualmente → forçar um re-render (o mesmo que o refresh de 60s faria) e confirmei que o bloco continua fechado, não reabre; (b) testei a importação de ponta a ponta com um arquivo `.xlsx` real gerado para o teste, disparando o seletor de arquivo de verdade (não só manipulando o estado direto) — as OS entraram certinho, com quantidade numérica.

## 2026-11-18 — Filtros em 4 listas: Material de Instalação (Padrão de recursos), Plano de ação, OS Material de Instalação e Backlog de aplicação

Pedido: adicionar filtro nesses 4 blocos.

- **Padrão de recursos**: novo campo de busca por código/descrição/orientação dentro da categoria e componente selecionados (`recF.iq`) — antes só dava para buscar por nome de componente na lista da esquerda, não por item dentro da lista. Reseta ao trocar de categoria ou componente.
- **Plano de ação (dentro da troca)**: a tabela já tinha filtro por status e busca livre; adicionados filtro por **Responsável** (lista os responsáveis já usados naquela troca, mais "Sem responsável") e por **Prioridade**.
- **Carteira de Backlog** (as duas listas, Material de Instalação e Backlog de aplicação): cada uma ganhou seu próprio filtro — busca por OS/descrição e um select de status do DE-PARA (OK/Atenção/Pendente/Cancelada/Não encontrada). O resumo no topo de cada lista continua contando todos os itens, não só os filtrados.
- Arquivos: `index.html` (`renderRec`, `renderCard`/`acFilter`, `carteiraSecHtml`/`ctFilter`). Sem mudança de schema/Edge Function.
- Validado com Playwright: cada filtro testado isoladamente contra uma lista com itens que deveriam e não deveriam aparecer, conferindo a contagem exata de linhas resultantes.

## 2026-11-18 — Nova funcionalidade: Carteira de Backlog (OS Material de Instalação + Backlog de aplicação) com DE-PARA automático

Pedido: criar um novo item da parada — Carteira de Backlog, com duas carteiras (OS Material de Instalação e Backlog de aplicação/carteira de criticidade). Depois desse cadastro fixo por parada, o Editor lança a carteira geral do equipamento, e o site faz o DE-PARA automático entre as duas, para saber o status real de cada OS (ok/pendente/etc). A pedido do usuário, entra também como 6º pilar do índice de maturidade.

- **Nova tabela Supabase `carteira_geral`** (RLS idêntica a `parque`/`crc`: editor/dono gravam, leitura pública), adicionada à publicação de realtime. Guarda OS por **equipamento** (frota exata, ex. `CA115` — confirmado com o usuário que "equipamento" aqui é o caminhão específico, não o tipo de frota 793F/794AC).
- **Nova aba "Carteira Geral"** (Editor/Dono): seletor de equipamento, lista de OS (Status OS/Status OM/Descrição), lançamento manual e importação por planilha (com a opção adicionar/substituir). Inclui um painel "Configurar classificação dos status" que lista todo Status OS já visto e deixa escolher OK/Atenção/Pendente/Cancelada para cada um.
- **DE-PARA automático**: Status OM com "Encerrado" → sempre OK; com "Cancelado" → sempre Cancelada (regra fixa); o resto segue a classificação configurada (ou um padrão automático: Discrepância/Desvio/Reprogramação → Atenção, resto → Pendente). Vocabulário real de status (SAP PM) recebido do usuário e usado para validar a lógica.
- **Nova seção "Carteira de Backlog"** na tela de cada troca: duas listas (OS Material de Instalação, com quantidade; Backlog de aplicação), cada OS mostrando o badge de status do DE-PARA (com Status OS/OM real no tooltip). Visível para todos (é um pilar público da maturidade); lançar/editar OS é só Editor/Dono.
- **6º pilar da Maturidade**: "Carteira de Backlog", peso padrão 1 — conta como pronto quando o DE-PARA dá OK ou Cancelada.
- Arquivos: `index.html` (nova seção "Carteira de Backlog", integração em `maturidade()`/`MAT_PIL`, sincronização em `flush()`/`startSession()`/`applyPending()`, tab/rota `#/carteira`). SQL aplicado direto no Supabase (tabela + RLS + realtime), sem Edge Function nova.
- Validado com Playwright/`role='local'` e `role='viewer'` simulado: DE-PARA testado com os 5 valores reais de status, resultado conferido linha a linha (ok/pendente/não encontrada/atenção/cancelada); pilar da maturidade calculando `tot`/`ok`/`pct` corretos; aba Carteira Geral e botões de lançamento corretamente escondidos para Visualizador, com a seção da troca continuando visível e só leitura.
- De brinde, a mesma escolha "adicionar ou substituir" pedida para esta importação foi aplicada também à importação do Padrão de recursos (pedido anterior do usuário que ainda não tinha sido feito).

## 2026-11-18 — Corrige import de planilha (coluna QNTD) e renomeia "Peças" para "Material de Instalação"

Pedido: a importação da planilha de peças (padrão da base, ex.: MATERIAL DE R&I MOTOR DIESEL) não estava trazendo a quantidade dos itens; e renomear a categoria "Peças" para "Material de Instalação".

- **Bug de import**: o leitor de planilha do Padrão de recursos só reconhecia as colunas de quantidade como `QUANTIDADE` ou `QTD`. A planilha padrão do usuário usa `QNTD` (ordem de letras diferente de `QTD`), que não batia com nenhum dos dois — por isso a quantidade ficava sempre vazia. Também percebi, pelo mesmo motivo, que a coluna `Orientações` (plural) não batia com o `ORIENTAÇÃO` (singular) esperado — mesma classe de bug, mesmo não reportado. Ampliei os sinônimos aceitos para PART NUMBER/CÓDIGO/COD/PN, QUANTIDADE/QTD/QNTD/QTDE/QUANT, UNIDADE/UN/UND, DESCRIÇÃO (+variações) e ORIENTAÇÃO/ORIENTAÇÕES (+variações). Validado reproduzindo os cabeçalhos exatos da planilha do usuário.
- **Renomeação**: "Peças" virou "Material de Instalação" em toda a interface — aba/categoria em Padrão de recursos, pilar do índice de maturidade, textos descritivos. A chave interna da categoria continua `peca` (não mudei o dado gravado, só o rótulo), então nada quebra em itens já cadastrados.
- Arquivos: `index.html` (`REC_CAT`, `MAT_PIL`, import da planilha de recursos). Sem mudança de schema/Edge Function.

## 2026-11-18 — Nova edição de modelo propaga para as trocas pendentes do componente

Pedido: quando um novo plano/edição é salvo para um componente, ele deve substituir o plano de ação em todas as trocas que ainda estão **pendentes** (planejado/pendente) daquele componente. Trocas em execução ou já concluídas não devem ser alteradas.

- Toda ação inserida por um modelo (`applyModels`, tanto automático na criação da troca quanto pelo botão "Aplicar modelo") agora carrega `origemComp`/`origemVersao`, para dar pra saber depois "esta ação veio do modelo X, edição Y".
- Ao salvar uma nova edição (botão "Salvar plano como modelo" ou importação de modelo por planilha), o app lista as trocas desse componente que ainda não estão em execução/concluídas e pergunta (confirm) se quer aplicar a edição nova nelas também. Confirmando, a nova função `propagarEdicaoModelo` troca só as ações que vieram daquele modelo (preserva ações digitadas manualmente e as de outros componentes) e registra no histórico de cada troca afetada.
- A troca de onde o modelo foi salvo nunca entra nessa lista (ela já está com o plano certo).
- Limitação conhecida, documentada no `CLAUDE.md`: ações aplicadas por um modelo antes desta mudança não têm a marcação de origem, então uma propagação futura não vai substituí-las automaticamente — isso só vale a partir de agora.
- Arquivos: `index.html` (seção "Modelos de plano por componente"). Sem mudança de schema/Edge Function.
- Validado com Playwright/`role='local'`: criei 3 trocas do mesmo componente (planejado, execução, concluído), salvei uma nova edição do modelo e confirmei que só a troca "planejado" teve a ação substituída — as outras duas ficaram exatamente como estavam.

## 2026-11-18 — Modelos de plano por componente agora são versionados

Pedido: o Editor não conseguia salvar uma nova edição do plano-modelo de um componente (ex.: "plano de motor") — o sistema só sabia **substituir** o modelo existente (um `confirm()` de "Substituir?" e, se confirmado, a edição anterior era perdida de vez). Pedido do usuário: permitir lançar uma nova edição e manter um histórico das anteriores.

- Novo helper `salvarModelo(comp, acoes, origem)`: em vez de apagar e recriar o documento do modelo, incrementa `versao` e empilha a edição anterior inteira (ações, origem, data) em `historico[]` (até 20 entradas) dentro do mesmo documento. Usado tanto no botão "Salvar plano como modelo" quanto na importação de modelo por planilha (esse segundo caminho nem avisava antes de sobrescrever — agora também versiona).
- Removido o `confirm()` de "Já existe modelo... Substituir?": não faz mais sentido pedir confirmação para algo que não é mais destrutivo.
- Tela "Modelos de plano por componente" (em "Plano de troca do caminhão") agora mostra a coluna "Edição" e, dentro de cada componente, um bloco recolhível "Histórico (N edição(ões) anterior(es))" com as ações, origem e data de cada edição anterior.
- `applyModels()`/`modelFor()` continuam usando só a edição atual (`m.acoes`) para auto-aplicar o modelo numa troca nova — o histórico é só para consulta, não existe (ainda) um "restaurar edição antiga".
- Arquivos: `index.html` (seção "Modelos de plano por componente"). Nenhuma mudança de schema/Edge Function — o histórico mora dentro do mesmo jsonb que já existia.
- Validado com o truque do `role='local'` + Playwright (ver `CLAUDE.md`): salvei duas edições seguidas do mesmo componente e confirmei que a edição 1 aparece no histórico da edição 2, com as ações certas.

## 2026-11-18 — Layout da tabela de ações, maturidade reformatada, múltiplos responsáveis e telas restritas a Editor/Dono

Pedido: (1) a tabela do plano de ação obrigava a rolar pro lado para ver as últimas colunas; (2) o bloco de pilares da maturidade estava "desordenado"; (3) uma ação devia poder ter mais de um responsável; (4) Histórico, Feedback da parada, Padrão de recursos e Parque reserva deveriam ficar visíveis só para Editor e Dono (confirmado com o usuário que isso inclui o Dono, não só o Editor); (5) nenhum botão de lançar/alterar deve aparecer para quem não tem permissão naquele lugar.

- **Tabela do plano de ação** (por card e a lista global "Plano de ação"): mescladas as colunas Farol+Status e Peso+%avanço+Peso realizado, títulos de coluna encurtados, nova classe `.tbl-ac` com fonte/padding mais compactos. Resultado: cabe sem rolagem horizontal a partir de ~1366px de largura; abaixo disso (ex.: 1024px) ainda pode precisar de uma rolagem pequena — não dava para eliminar de vez sem sacrificar legibilidade dos badges de status.
- **Maturidade da parada**: a lista de pilares (`.mat-pls`) não tinha nenhum estilo próprio (sem borda, sem fundo, sem título) — por isso parecia uma lista solta "desordenada", principalmente quando a tela ficava estreita e ela caía para baixo do resto. Agora é um card com borda/fundo e título "Pilares do índice".
- **Múltiplos responsáveis por ação**: `acoes[i].respId` (uuid único) virou `acoes[i].respIds` (array de uuids); o campo antigo continua lido via o novo helper `respIdsOf(a)` para não quebrar ações já salvas. O select de responsável no diálogo da ação virou multi-seleção (`<select multiple>`). `podeResp`, `respLabel`, `minhasAcoes()` e a Edge Function `acao-responsavel` foram todos atualizados para considerar a lista inteira, não só um uuid.
- **Telas restritas a Editor/Dono**: Parque reserva, Padrão de recursos, INFO CRC (sub-rota do Parque), Feedback da parada (seção no card e "Últimas alterações" em Indicadores) e Histórico de cada card agora escondem a aba E bloqueiam a rota por hash direto para Visualizador (nova função `podeGerenciar()`, mesma regra de `podeReport()` hoje). Usuários continua só Dono; Report continua Editor/Dono (sem mudança, já estava certo).
- **Auditoria de botões**: a maior parte dos botões de escrita (Nova ação, Editar dados da troca, Novo card, status da troca, importar/aplicar modelo, adicionar imagens etc.) já ficava escondida para Visualizador por uma regra CSS única (`body.ro ...{display:none!important}`) que já existia no projeto — nada a mudar aí. Os dois pontos que vazavam um botão sem checar a permissão certa: o botão "Adicionar arquivos" e o "Excluir" de cada anexo dentro do diálogo de Anexos, que agora só aparecem conforme a regra do responsável (própria ação / próprio upload), em vez de aparecer sempre e só falhar no clique.
- Arquivos: `index.html` (várias seções — ver `CLAUDE.md`); `supabase/functions/acao-responsavel/index.ts` (redeploy, suporte a `respIds`).
- Validado visualmente com Playwright, sem precisar de login real (`role='local'` para layout geral; `role='viewer'` forçado via `page.evaluate` para conferir a regra de visibilidade) — ver seção "Testar visualmente sem credenciais reais do Supabase" no `CLAUDE.md`.

## 2026-11-17 — Explicação do índice de maturidade

Adicionado bloco recolhível "Como funciona esse índice?" na tela de cada troca, logo abaixo do título "Maturidade da parada". Mostra os 5 pilares com os pesos atualmente configurados, como a % de cada pilar e o índice final são calculados, e como as faixas (Liberada/Atenção/Não liberada/Sem dados) são definidas — inclusive a regra de bloqueio por ação Crítica/com impacto na parada ainda não executada. Visível para todos os perfis.

- Arquivos: `index.html` (função `matInfoHtml`, chamada em `matHtml`).
- Nenhuma mudança de backend.

## 2026-11-17 — Responsável da ação vinculado a usuário + "Minhas ações" + permissão por ação

Pedido: relacionar o responsável de cada ação a um usuário de verdade, sinalizar pendências por usuário ao entrar, e permitir que o editor (ou o próprio responsável) altere a ação — mas o responsável, se for apenas viewer, só pode marcar execução e anexar evidência da própria ação, nunca editar o resto.

- Novo campo opcional `acoes[i].respId` (uuid), além do texto livre `resp` que já existia (mantido por compatibilidade com filtros/exportação/modelos de plano).
- Diálogo de edição de ação (Editor/Dono) ganhou um select "Responsável (usuário do sistema)".
- Botão "Minhas ações" no topo: contador de ações pendentes (`respId === meu user_id` e `!executado`) atribuídas ao usuário logado, com lista clicável.
- Viewer vinculado como responsável de uma ação: ao clicar na própria ação (linha fica com marca amarela na lateral), abre um diálogo restrito (`#respdlg`) só com a data de execução e os anexos daquela ação — nada mais editável.
- Nova Edge Function **`acao-responsavel`** (service role): valida que quem chama é o responsável daquela ação específica (ou editor/dono) antes de gravar `executado` ou anexos. Usa signed upload URL do bucket `anexos` para o upload do responsável (a RLS de Storage continua só editor/dono; o signed URL contorna isso pontualmente, sem afrouxar a policy). O cliente nunca grava direto em `cards` nesse caminho — tudo passa pela função, que também registra no `card.hist`.
- Tabelas/colunas: nenhuma migração de schema (tudo dentro do jsonb de `cards.data`).
- Arquivos: `index.html` (múltiplos pontos — diálogo da ação, click-delegation, anexos, badge "Minhas ações"); `supabase/functions/acao-responsavel/index.ts` (novo).

## 2026-11-17 — Gestão de usuários direto pelo site (sem abrir o Supabase)

Pedido: dono conseguir criar/remover usuários do GGP pela própria aba "Usuários", sem precisar abrir o painel do Supabase toda vez.

- Nova Edge Function **`admin-users`** (service role): só age se o perfil de quem chama é `dono`. Ações: criar usuário Auth (+ linha em `perfis`) e remover usuário Auth (+ linha em `perfis`).
- Aba "Usuários" ganhou formulário "Adicionar usuário" (usuário, nome, senha inicial, nível) e botão "Remover" por linha (exceto a própria).
- Arquivos: `index.html` (seção "Usuários"); `supabase/functions/admin-users/index.ts` (novo).
- Observação de ambiente: deploy de Edge Function exige `api.supabase.com` liberado no ambiente e um personal access token da conta Supabase (não confundir com anon key/service role key do projeto) — ver `CLAUDE.md`.

## 2026-11-17 — Publicação inicial do site neste repositório

Site GGP (antes só um arquivo `.html` enviado pelo usuário) publicado em `danoliveira11/repositorio`, pasta `ggp-gestao-paradas/`, com `.nojekyll` na raiz do repositório para o GitHub Pages servir o HTML puro. Backend Supabase (projeto GGP-S11D) já existia e já estava configurado no próprio HTML (URL + anon key); nenhuma mudança de backend nesta etapa.

- Repositório escolhido por ser público (GitHub Pages em repositório privado exige plano pago) — alternativa descartada: repositório privado `danoliveira11/Performance`, usado só para a primeira tentativa antes de decidir pelo público (não é o site em produção; considerar remover essa cópia duplicada se ainda existir).
- GitHub Pages precisa ser ativado manualmente nas configurações do repositório (Settings → Pages → branch `main`, pasta `/`) — a API de Pages é bloqueada pelo proxy desta sessão, não dá para automatizar esse passo específico por aqui.
- Arquivos: `index.html` (novo, nesta pasta), `.nojekyll` (raiz do repositório).
