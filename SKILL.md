---
name: saas-google-branding
description: Faz a tela "Sign in with Google" de um SaaS mostrar o NOME + LOGO próprios (ex.: "Prosseguir para MeuSaaS") em vez do domínio do Supabase (xxxx.supabase.co). Fluxo ponta a ponta e o mais AUTOMATIZADO possível: detecta o registrador do domínio, cria um projeto Google Cloud dedicado, configura consent screen (App info + Audience), cria o OAuth Client, atualiza o provider Google no Supabase, VERIFICA a posse do domínio (automatizando via meta-tag no site + deploy, sem o usuário mexer no DNS quando possível), submete a verificação de branding e gera um TUTORIAL com prints. Use quando pedirem "mostrar o nome do meu SaaS no login com Google", "tirar o supabase.co da tela do Google", "logo/nome na tela de consentimento", "igual ao pytrack/Linkium".
---

# saas-google-branding — Branding próprio no "Sign in with Google"

Faz a tela de consentimento do Google exibir **o nome e o logo do SaaS** ("Prosseguir para MeuSaaS" + ícone) em vez de `xxxxxxxx.supabase.co`. Deixa o login/registro com Google profissional e confiável.

**Por que a tela mostra `supabase.co` por padrão:** quando o SaaS usa **Supabase Auth**, o `redirect_uri` do OAuth é `https://<ref>.supabase.co/auth/v1/callback`. Enquanto o app **não tem o branding verificado**, o Google exibe o domínio do redirect (o do Supabase). Além disso, muitos SaaS "pegam carona" no mesmo projeto Google de outro app (ex.: Gemini/N8N), cujo consent screen tem outro nome — e **o consent screen é por PROJETO, não por cliente OAuth**. Solução: **projeto Google dedicado + posse do domínio verificada + branding verificado**.

> **Validado na prática:**
> - **pytrack (2026-07-28):** domínio já estava no Search Console → verificação de branding **automática em <5 min**. Tela passou a mostrar logo + "to continue to Pytrack".
> - **Linkium/linkium.me (2026-07-30):** domínio NÃO estava verificado e o DNS era da **Wix** (usuário travou no registro DNS). Contornado **automatizando a verificação de posse** (meta-tag `google-site-verification` no site + redeploy → URL-prefix verificado no Search Console). Supabase trocado para o cliente novo, branding submetido. A revisão automática do branding, quando o domínio é verificado na hora, pode levar de minutos a **algumas horas** (às vezes ~24h na 1ª vez) — seja honesto sobre isso.

---

## Divisão de responsabilidades

Fluxo majoritariamente **navegador** (Google Cloud Console + Supabase + Search Console) + **terminal** (descoberta, deploy, DB). O Claude opera o navegador (Claude in Chrome). Pontos que **só o usuário faz**, por segurança:

| Ação | Quem faz | Motivo |
|------|----------|--------|
| Detectar domínio/registrador, criar projeto, consent screen, OAuth client, branding, verificar site, submeter verificação | **Claude** | configuração, sem segredo |
| **Login no Supabase** (inserir e-mail/senha, 2FA) | **Usuário** | Claude nunca digita senhas nem autentica |
| Copiar o **Client Secret** do Google e **colar no Supabase** | **Usuário** | Claude nunca digita/cola/lê secrets em campos |
| Adicionar registro **TXT/CNAME no DNS do registrador** (só se optar por verificação por DNS em vez da meta-tag) | **Usuário** | acesso ao painel do registrador |
| Preencher **Client ID** (público) no Supabase; subir logo; gravar token de verificação no site e dar deploy | **Claude** | sem segredo |

Antes de começar: confirme que o usuário está logado no Chrome com a **conta Google dona do domínio** (a mesma do Search Console). `list_connected_browsers` → o usuário escolhe o navegador.

**Regra de ouro do ritmo:** peça UMA coisa por vez e **espere** (login Supabase, colar secret). Não fique recarregando a tela em loop enquanto espera algo do usuário ou do Google — dê o passo, avise o que falta, e prossiga quando o usuário confirmar.

---

## Pré-requisitos (levante no começo)

1. **URL do SaaS** em produção — de preferência **domínio próprio** (não só `*.vercel.app`; sem domínio próprio a verificação não tem o que verificar).
2. **O usuário realmente TEM o domínio?** Confirme com `whois`/`dig` (passo 0). Se o domínio não resolve ou não é dele, PARE.
3. **Supabase project ref** (`<ref>` de `<ref>.supabase.co`). Em `CREDENCIAIS-SAAS.md`, `.env` ou `vercel env`. Redirect = `https://<ref>.supabase.co/auth/v1/callback`.
4. **Rotas legais reais** (privacidade + termos) que retornem **200** — o Google valida. **Nunca invente.**
5. **Acesso ao repo do SaaS** (recomendado) — para automatizar a verificação de posse via meta-tag + deploy, e para achar como o site emite meta tags.

---

## Passo a passo

### 0. Descoberta (terminal, antes do navegador)

**a) Confirme a posse e descubra o registrador do domínio:**
```bash
D=SAAS.com
echo "== resolve? =="; dig +short A $D; dig +short A www.$D
echo "== registrador / nameservers =="
whois $D 2>/dev/null | grep -iE "registrar:|registrar url|reseller|name server|creation date|expir" | head
echo "== canônico (www vs apex) =="; curl -s -o /dev/null -w 'apex->%{url_effective}\n' -L $D; curl -s -o /dev/null -w 'www->%{url_effective}\n' -L www.$D
echo "== TXT já existentes =="; dig +short TXT $D @8.8.8.8
```
Interprete os nameservers para saber onde é o DNS (o painel do usuário):
- `*.wixdns.net` → **Wix** (manage.wix.com/account/domains → *Gerenciar registros DNS*)
- `*.registro.br` → **Registro.br** · `*.cloudflare.com` → **Cloudflare** · `*.domaincontrol.com` → **GoDaddy** · `*.vercel-dns.com` → **Vercel**
- `Reseller:`/`Registrar:` no whois também indicam (ex.: Reseller: Wix mesmo com Registrar Tucows).

**b) Rotas legais (200):**
```bash
for p in privacidade termos legal/privacidade legal/termos privacy terms termos-e-privacidade; do
  echo "$(curl -s -o /dev/null -w '%{http_code}' -L https://www.$D/$p)  https://www.$D/$p"; done
```
Guarde: `APP_NAME`, `HOME=https://www.SAAS.com` (use o **canônico**), `PRIVACY`, `TERMS`, `SUPA_REF`, `REDIRECT`.

### 1. Criar projeto Google dedicado
- `https://console.cloud.google.com/projectcreate` → Project name = **`<AppName>`** → Create. Espere ~8s.
- Anote o **Project ID** (ex.: `linkium-503902`). Use em `?project=<id>` nas próximas URLs.
- ⚠️ **Nunca reaproveite** projeto com consent screen de outro app — o nome vaza para os dois.

### 2. Consent screen (Google Auth Platform)
- `https://console.cloud.google.com/auth/overview?project=<id>` → **Get started**.
- **App Information**: App name = `<AppName>`, User support email = e-mail do usuário → Next.
- **Audience**: **External** → Next.
- **Contact**: e-mail do usuário (Enter vira chip) → Next.
- **Finish**: marque "I agree..." → Continue → **Create**.
- **Publicar**: `.../auth/audience?project=<id>` → **Publish app** → **Confirm** → status **In production**.

### 3. OAuth Client (Web application)
- `https://console.cloud.google.com/auth/clients/create?project=<id>`.
- Application type = **Web application**; Name = `<AppName> Web`.
- **Authorized redirect URIs** → **`https://<ref>.supabase.co/auth/v1/callback`** (o MESMO callback do Supabase).
- **Authorized JavaScript origins** → `https://www.SAAS.com` e `https://SAAS.com`.
- **Create**. O diálogo mostra o **Client ID** (`...apps.googleusercontent.com`, público — capture) e o **Client Secret** (`GOCSPX-...`).
  - ⚠️ **O Client Secret é exibido UMA ÚNICA VEZ.** O usuário copia agora. Se fechar sem copiar, **não dá mais para ver** — gere outro em *Clients → `<AppName> Web` → **Add secret***. O Claude **não** copia/lê secret.
  - Recupere o Client ID completo depois em *Clients → `<AppName> Web`* (a lista trunca; a página de detalhe mostra inteiro).

### 4. Atualizar o Supabase (Client ID = Claude / Secret = usuário)
- **Login é do usuário.** Se a sessão do Supabase caiu, PEÇA para ele logar (não digite senha). Espere o "logado".
- `https://supabase.com/dashboard/project/<ref>/auth/providers` → **Auth Providers** → **Google** (expandir).
- **Client IDs**: o Claude limpa e digita o **novo Client ID** (público, ok). ⚠️ No campo do secret, **NÃO** use `Cmd+A` global (seleciona a página toda no dashboard do Supabase) — clique no campo antes.
- **Client Secret (for OAuth)**: **o usuário** apaga o antigo e cola o `GOCSPX-...` novo. Claude NÃO digita e **NÃO clica Save antes** (salvaria ID novo + secret velho → login quebra).
- Depois do usuário colar → **Save**. Confirme reabrindo o provider: Client ID novo persistido, Save cinza = salvo.
- Callback exibido = `https://<ref>.supabase.co/auth/v1/callback` (bate com o passo 3).

### 5. Branding (logo + App domain)
- `https://console.cloud.google.com/auth/branding?project=<id>`.
- **App logo**: suba o ícone do SaaS (PNG/JPG/BMP, quadrado, ideal 120×120, ≤1MB). Prefira o `app/icon.png`/`apple-icon.png` do repo.
  - 🔧 **Truque do input de logo oculto:** o `<input type=file>` (`.cfc-file-picker-file-input`) fica sob um ancestral `display:none`, então `find`/`read_page`/`file_upload` não o acham. Via `javascript_tool`: `document.body.appendChild(input)` + `style` `position:fixed;top:200px;left:400px;width:260px;height:36px;opacity:1;visibility:visible;z-index:2147483647`. Aí `find` acha o ref → `file_upload`. ⚠️ `offsetParent` é **sempre null** com `position:fixed`; confirme com `getBoundingClientRect()`. Depois dispare `change`/`input` e esconda off-screen (não remova — o widget lê o File no submit).
- **App domain**: home = `HOME`; privacy = `PRIVACY`; terms = `TERMS`.
- **Authorized domains**: `SAAS.com` (raiz, sem www) **e** `<ref>.supabase.co` (costuma entrar sozinho).
- **Developer contact**: e-mail do usuário → **Save** ("Branding changes saved!"). O botão **"Verify branding"** fica ativo.

### 6. Verificar a POSSE do domínio (o pulo do gato — e o que dá para AUTOMATIZAR)

O branding só é aprovado quando o Google confirma que a **home page (`https://www.SAAS.com`) é sua**. Há dois caminhos — **prefira o A** (Claude faz quase tudo, sem o usuário tocar no DNS):

**Caminho A — URL-prefix + meta-tag no site (automatizável) ✅ recomendado**
1. Search Console: `https://search.google.com/search-console/welcome` → **Add a website** / **Add property** → **URL prefix** → `https://www.SAAS.com` → Continue.
2. No diálogo de verificação, escolha **HTML tag** e capture o token da meta:
   `<meta name="google-site-verification" content="<TOKEN>" />` (leia o valor via `javascript_tool`; o texto na tela costuma vir truncado).
3. **Publique a meta no site** (2 sub-casos):
   - **Se o layout já lê de uma tabela de settings** (comum: Next.js `generateMetadata()` lendo `platform_settings.google_site_verification` e emitindo `verification: { google: ... }`): grave o token no banco via **service_role** (PATCH PostgREST) e **redeploy** (a rota é estática → o token só entra no HTML após rebuild):
     ```bash
     SR="<service_role_key>"; REF="<ref>"
     curl -s -X PATCH "https://$REF.supabase.co/rest/v1/platform_settings?id=eq.1" \
       -H "apikey: $SR" -H "Authorization: Bearer $SR" -H "Content-Type: application/json" \
       -d '{"google_site_verification":"<TOKEN>"}'
     # limpe ._* do FAT32 antes do deploy: find . -path ./node_modules -prune -o -name '._*' -delete
     vercel --prod --yes --cwd <dir-do-saas>   # projeto linkado em .vercel/project.json
     ```
   - **Se não houver esse campo**: adicione a meta direto no `<head>` do layout raiz (ex.: `app/layout.tsx` → objeto `metadata.verification.google`, ou uma `<meta>` literal) e faça deploy.
4. Confirme no HTML ao vivo: `curl -s https://www.SAAS.com/?nc=$RANDOM | grep -i google-site-verification` (pode levar 1 build; Data Cache do Next persiste entre deploys — se sumir, mude a chave do cache).
5. Volte ao Search Console → **Verify**. Sucesso = **"Ownership verified"**.

**Caminho B — Domain property + DNS (o usuário adiciona 1 registro)**
- Use quando não há acesso ao repo/deploy, ou o usuário prefere. Search Console → **Add property** → **Domain** → `SAAS.com` → gera um **TXT** `google-site-verification=<TOKEN>` (ou CNAME).
- Oriente o usuário a adicionar **no painel do registrador certo** (detectado no passo 0). Ex. **Wix**: manage.wix.com/account/domains → *Gerenciar registros DNS* → seção **TXT** → *Adicionar registro* → Host `@` (ou vazio), Valor = o TXT, TTL padrão.
- ⚠️ **NÃO** apague/edite registros existentes (A do site, CNAME `www→…vercel…`, TXT de e-mail `resend._domainkey`/`send`/SPF). **Só adicione** o novo.
- Verifique a propagação antes de clicar Verify: `dig +short TXT SAAS.com @8.8.8.8 | grep google-site` (e `@1.1.1.1`). Quando aparecer nos dois resolvers, **Verify**. (No Search Console de Domain property, abrir direto no dashboard já significa verificado.)

> Domain property (nível raiz, via DNS) é a posse mais forte; URL-prefix via meta-tag é a mais rápida de automatizar. **Qualquer uma serve** para o branding. Fazer as duas é ok (belt-and-suspenders).

### 7. Verify branding (submeter/reexecutar)
- `.../auth/branding?project=<id>` → **Verify branding**. Se antes falhou com *"home page URL … is not registered to you"*, agora → **View issues** → **"I have fixed the issues"** → **Proceed**.
- Status vira **"Verification in progress…"** e depois **"currently under review"**. `Data access` normalmente diz **"Verification is not required"** (escopos básicos).
- **Expectativa honesta:** se o domínio já estava verificado há tempo → costuma virar **"verified and being shown to users"** em **<5 min**. Se o domínio foi verificado **agora**, o Google precisa propagar internamente → pode levar de **minutos a horas** (até ~24h na 1ª vez). **Não** fique recarregando em loop; agende re-checagens espaçadas (ex.: 30 min) ou oriente o usuário a testar depois em aba anônima.

### 8. Teste ao vivo
- Aba nova/anônima → tela de consentimento do cliente novo. Pode montar a URL direto:
  `https://accounts.google.com/o/oauth2/v2/auth?client_id=<ID>&redirect_uri=<REDIRECT-encoded>&response_type=code&scope=email%20profile&prompt=consent`
- Sucesso = **logo + "to continue to <AppName>"** (não mais `<ref>.supabase.co`). **Não** complete o login (não selecione conta). Enquanto o branding estiver "under review", ainda mostra `supabase.co` — é esperado.

### 9. Registrar credenciais + tutorial
- Atualize `construir-saas/CREDENCIAIS-SAAS.md` (**gitignored** — confirme com `git check-ignore`) na seção do SaaS › **Google Auth**: projeto Google (`<id>`), Client ID novo, Client Secret (o usuário cola; se passou pelo chat → **ROTACIONAR**), redirect, JS origins, branding.
- **Gere um TUTORIAL com prints** (entregável): carregue `Skill artifact-design`, capture screenshots de cada passo (`save_to_disk:true`), embuta em base64 numa página HTML autossuficiente (tema claro/escuro), e publique com a ferramenta `Artifact`. Estrutura: antes/depois, pré-requisitos, passos 1–9 com print + explicação, valores reais, e o que ficou pendente (revisão do Google). Foi assim que se fez o tutorial do Linkium.

---

## Armadilhas conhecidas (aprendidas na prática)

- **Consent screen é por PROJETO, não por cliente** → um projeto Google por SaaS/marca. Renomear branding de projeto compartilhado muda o nome para todos.
- **Mostra o domínio do redirect até a revisão fechar** → antes de "verified and being shown to users", a tela exibe `<ref>.supabase.co` mesmo com nome/logo configurados e domínio verificado. Política do Google. A verificação de domínio é **pré-requisito**, mas não dispara a troca na hora.
- **Client Secret aparece UMA vez** → se perdeu, *Add secret* gera novo (o antigo vira inacessível). Nunca é revelado depois.
- **Rota estática cacheia a meta-tag** → gravar o token no banco não basta; precisa **redeploy** para o build assar a `<meta>` no HTML. Confirme com `curl … | grep google-site-verification`.
- **`Cmd+A` no dashboard do Supabase** seleciona a página toda (não o campo). Clique no campo primeiro; melhor ainda, deixe o secret 100% com o usuário.
- **Input de logo oculto** no Branding → mover para `body` + tornar visível via JS (ver passo 5); `offsetParent` é null com `position:fixed`.
- **NUNCA digitar/colar/ler secret em campo** → o usuário cola o secret no Supabase. Registrar em arquivo gitignored é ok.
- **Nunca chutar o registrador pelo domínio** → confirme por `whois`/nameservers. (Ex.: Wix usa Tucows como registrar de fundo; `Reseller: Wix` denuncia.)
- **Não apagar registros DNS existentes** (A, CNAME `www`, TXT de e-mail). Só adicionar o de verificação.
- **`._*` do FAT32** (pendrive) → `find . -path ./node_modules -prune -o -name '._*' -delete` antes do `vercel --prod`, senão o build quebra.
- **Login do Supabase é do usuário** → se a sessão caiu, peça para logar; não tente autenticar.
- **Revisão pode demorar** → com domínio recém-verificado, pode levar horas. Não prometa "na hora"; agende re-checagens espaçadas.
- **Alternativa "definitiva" (paga)**: domínio de auth próprio no Supabase Pro (`auth.SAAS.com`) faz o redirect ser do domínio do usuário — dispensa depender do supabase.co. Mencione como opção.

## Verificação final (checklist)
- [ ] Domínio confirmado (whois/dig) e registrador identificado.
- [ ] Projeto Google dedicado; consent screen App name = SaaS, **In production**.
- [ ] OAuth client Web: redirect = callback do Supabase + JS origins do domínio.
- [ ] Supabase provider Google: Client ID novo + Secret novo (usuário), **salvo**.
- [ ] Branding: home/privacy/terms (200) + logo + authorized domains, **salvo**.
- [ ] **Posse do domínio verificada** (URL-prefix via meta-tag+deploy, e/ou Domain via DNS).
- [ ] Verify branding submetido → **under review** → (aguardar) **verified and being shown to users** ✅.
- [ ] Teste ao vivo mostra logo + nome (não supabase.co).
- [ ] CREDENCIAIS-SAAS.md atualizado; secret rotacionado se exposto.
- [ ] Tutorial com prints publicado (Artifact).

## Don'ts
- Não reutilizar projeto Google de outro app.
- Não digitar/colar/ler o Client Secret; não fazer login no Supabase pelo usuário.
- Não clicar Save no Supabase antes do usuário colar o secret novo.
- Não inventar URLs de privacidade/termos; teste 200.
- Não apagar registros DNS existentes.
- Não completar o login no teste.
- Não recarregar em loop esperando a revisão do Google; agende re-checagens.
- Não prometer que "aparece na hora" quando o domínio foi verificado agora.
