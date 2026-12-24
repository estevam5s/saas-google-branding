# saas-google-branding

Skill do Claude Code que faz a tela **"Sign in with Google"** de um SaaS exibir o **nome + logo próprios** ("Prosseguir para MeuSaaS" + ícone) em vez de `xxxxxxxx.supabase.co` — no login **e** no registro.

Feita para ser o mais **automatizada** possível: o Claude opera o navegador (Google Cloud Console, Supabase, Search Console) e o terminal (descoberta, deploy, banco). O que sobra para o usuário é só o essencial e sensível (login no Supabase e colar o Client Secret).

## Conteúdo
- **SKILL.md** — o fluxo completo ponta a ponta (descoberta → projeto Google dedicado → consent screen → OAuth client → Supabase → branding → **verificação de posse do domínio** → verify branding → teste → tutorial), com a divisão de responsabilidades e as armadilhas reais.
- **PROMPT.md** — prompts prontos para disparar a skill.
- **scripts/descobrir-dados.sh** — confirma a **posse do domínio**, detecta o **registrador/DNS** (Wix, Cloudflare, Registro.br, GoDaddy, Vercel…), acha as rotas legais (privacidade/termos 200) e o **Supabase ref**.
- **scripts/set-site-verification.sh** — automatiza a verificação de posse **via meta-tag no site + deploy** (grava o `google-site-verification` numa tabela de settings), sem o usuário precisar mexer no DNS.

## Como funciona (resumo)
A tela do Google mostra `supabase.co` porque o redirect do Supabase Auth é `<ref>.supabase.co/auth/v1/callback` e o app não tem **branding verificado**. A skill cria um **projeto Google dedicado** (consent screen é por projeto, não por cliente), configura o branding, **verifica a posse do domínio** e **submete a verificação de branding**.

**Verificar a posse do domínio** é o pulo do gato — dois caminhos:
- **A (automatizável, preferido):** propriedade **URL-prefix** no Search Console + **meta-tag** publicada no site (via banco de settings + redeploy, ou direto no `<head>`). O Claude faz quase tudo.
- **B (DNS):** propriedade **Domain** + registro **TXT/CNAME** no registrador (o usuário adiciona 1 registro — sem apagar os existentes).

Com escopos básicos (`email profile`) e o domínio verificado, o Google faz a **verificação de branding automaticamente**. Se o domínio foi verificado na hora, pode levar de minutos a algumas horas até a tela trocar (a skill é honesta sobre isso).

## Pré-requisitos
- SaaS com **domínio próprio** (não só `*.vercel.app`) e páginas de **privacidade/termos** públicas (200).
- Chrome logado na conta Google **dona do domínio** (Claude in Chrome).
- **Acesso ao repo/deploy** do SaaS (recomendado) — para automatizar a verificação de posse.

## O que só o usuário faz
- **Login no Supabase** (Claude não digita senhas).
- **Copiar o Client Secret** do Google e colar no Supabase (Claude nunca digita/lê secrets).
- Adicionar o **TXT no DNS** — **apenas** se optar pelo caminho B (o A dispensa DNS).

## Validado
- **pytrack (2026-07-28):** domínio já no Search Console → branding automático em <5 min.
- **Linkium/linkium.me (2026-07-30):** DNS na Wix; posse verificada **sem DNS do usuário** (meta-tag + redeploy); Supabase trocado; branding submetido.
