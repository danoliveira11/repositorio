# Mapa de Campanhas – Frota 794AC / 793F (S11D)

> Leia antes de mexer no app. Registre mudanças relevantes em `CHANGELOG.md`.

## O que é
App web (celular e PC) para gerir as campanhas de melhoria/inspeção da frota: mapa visual TAG × campanha, % de conclusão, registro por TAG (status, data, OS/OM, responsável, observação, campos extras, fotos antes/depois, histórico), cadastro de campanhas e frota, papéis de usuário e relatório em PDF (jsPDF + autotable, gerado no navegador).

## Arquitetura
- **Frontend**: um único `index.html` (HTML + CSS + JS vanilla, sem build). Bibliotecas: `@supabase/supabase-js@2.117.2` (jsdelivr), jsPDF 2.5.1 e jspdf-autotable 3.8.2 (cdnjs, carregados só ao exportar PDF).
- **Hospedagem**: GitHub Pages deste repositório, pasta `mapa-campanhas/`, branch `main`. URL: `https://danoliveira11.github.io/repositorio/mapa-campanhas/`.
- **Backend**: Supabase **GGP-S11D** (ref `ldvzqlnkkfbokydudlij`), mas numa área separada: schema **`campanhas`** (nada do schema `public` do GGP é alterado). O schema precisa estar em *Project Settings → API → Exposed schemas*.
- **Login**: o mesmo Auth do GGP (`usuario@ggp.local`). O app lê `public.perfis` só para nome e para saber quem é `dono`.
- SQL versionado em `supabase/schema.sql` (estrutura, RLS, bucket, realtime) e `supabase/seed.sql` (dados iniciais vindos das planilhas "Melhorias em Andamento e Mapa de Campanha.xlsx" e "Campanha_Inspecao_Motor Tração.xlsx").

## Modelo de dados (schema `campanhas`)
| Tabela | Conteúdo |
|---|---|
| `campanhas` | `id`, `data` = `{nome, sigla, desc, inicio, status (Planejada/Em andamento/Concluída/Cancelada), ordem, campos:[{n,t:'texto'|'numero'}]}` |
| `registros` | uma linha por campanha × TAG (`id = campanha|TAG`), `data` = `{s, d, os, r, o, x:{campo:valor}, fa:[paths], fd:[paths], h:[{t,u,s}], t, u}` |
| `frota` | `id` = TAG, `data` = `{serie, frota, hp}` |
| `papeis` | `user_id`, `papel` = admin/tecnico/leitor |

Status do registro: Pendente, Programado, Em execução, Com pendência, Concluído, N/A. **% = Concluído / (total − N/A).**
Fotos: bucket privado `campanhas-fotos`, caminho `<campanha>/<TAG>/<ts>-<rand>.jpg`, comprimidas no navegador (máx. 1600 px). Exibidas por signed URL (1 h).

## Papéis
- `campanhas.meu_papel()`: dono do GGP → `admin`; outro usuário com perfil no GGP → `campanhas.papeis.papel` ou `leitor` por padrão; sem perfil → sem acesso.
- admin: campanhas, frota, papéis, excluir. tecnico: grava `registros` e fotos. leitor: só lê e exporta PDF.
- Criar login novo: só o Dono, pela aba Usuários (chama a Edge Function `admin-users` do GGP, que cria o usuário como `viewer` no GGP) e depois define o papel aqui.

## Validar sintaxe antes de publicar
```
sed -n '/^<script>$/,/^<\/script>/p' index.html | sed '1d;$d' > /tmp/app.js && node --check /tmp/app.js
```

## Acesso aberto (temporário)
Desde 2026-12-17, a pedido do Daniel, o app funciona **sem login**: `campanhas.meu_papel()` devolve `admin` para quem não está logado enquanto `campanhas.config` tiver `acesso_aberto = 'true'` (ver `supabase/acesso_aberto.sql`). O login do GGP continua disponível pelo botão "Entrar". Para voltar a exigir login: `update campanhas.config set valor='false' where chave='acesso_aberto';` (o app então mostra a tela de login quando não há sessão).
