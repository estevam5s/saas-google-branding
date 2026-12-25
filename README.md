<div align="center">

<img src="docs/marca/logo.svg" alt="Logo: saas-google-branding" width="120" />

# saas-google-branding: seu nome e seu logo no login com Google

**Troca o "xxxx.supabase.co" da tela do Google pela marca do seu SaaS.**

Skill do Claude Code que cria o projeto no Google Cloud, configura a tela de consentimento, liga o provedor no Supabase, confirma o domínio e envia a marca para verificação.

🔗 **Roteiro completo:** [SKILL.md](SKILL.md) · **Prompt pronto:** [PROMPT.md](PROMPT.md)

> 🤝 **Vai continuar o projeto (você ou outro agente/dev)?** O login no Supabase e o Client Secret são sempre do usuário: a skill para e pede. O passo a passo está em `SKILL.md`.

<br/>

![Claude Code](https://img.shields.io/badge/Claude_Code-D97757?style=for-the-badge&logo=claude&logoColor=white)
![Google Cloud](https://img.shields.io/badge/Google_Cloud-4285F4?style=for-the-badge&logo=googlecloud&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-3FCF8E?style=for-the-badge&logo=supabase&logoColor=white)
![OAuth 2.0](https://img.shields.io/badge/OAuth_2.0-EB5424?style=for-the-badge&logoColor=white)
![Shell](https://img.shields.io/badge/Shell-4EAA25?style=for-the-badge&logo=gnubash&logoColor=white)

</div>

---

## 📑 Sumário

1. [O que é](#-o-que-é)
2. [É um SaaS ou Micro-SaaS?](#-é-um-saas-ou-micro-saas)
3. [Visão geral em números](#-visão-geral-em-números)
4. [Instalação](#-instalação)
5. [Visão geral](#-visão-geral)
6. [Conteúdo](#-conteúdo)
7. [Como funciona (resumo)](#-como-funciona-resumo)
8. [Pré-requisitos](#-pré-requisitos)
9. [O que só o usuário faz](#-o-que-só-o-usuário-faz)
10. [Validado](#-validado)
11. [Estrutura de pastas](#-estrutura-de-pastas)
12. [Perguntas frequentes](#-perguntas-frequentes)
13. [Licença](#-licença)

---

## 🎯 O que é

Skill do Claude Code que faz a tela Sign in with Google de um SaaS mostrar nome e logo próprios em vez do domínio do Supabase: cria projeto Google Cloud dedicado, consent screen e OAuth Client, atualiza o provider no Supabase, verifica o domínio e submete o branding.

---

## 🏷 É um SaaS ou Micro-SaaS?

Skill para o Claude Code. É uma ferramenta de quem desenvolve SaaS, não um SaaS.

---

## 📊 Visão geral em números

| Item | Quantidade |
|---|---|
| Arquivos no repositório | 6 |
| Linhas de código | 122 |
| Linguagens principais | Shell |

Contagem de 25/12/2026, sem dependências nem arquivos gerados pela instalação.

---

## 💻 Instalação

```bash
git clone https://github.com/estevam5s/saas-google-branding.git ~/.claude/skills/saas-google-branding
```

Depois, no Claude Code, digite `/saas-google-branding` ou descreva o pedido em português.

---

## 🔎 Visão geral

Skill do Claude Code que faz a tela **"Sign in with Google"** de um SaaS exibir o **nome + logo próprios** ("Prosseguir para MeuSaaS" + ícone) em vez de `xxxxxxxx.supabase.co`, no login **e** no registro.

Feita para ser o mais **automatizada** possível: o Claude opera o navegador (Google Cloud Console, Supabase, Search Console) e o terminal (descoberta, deploy, banco). O que sobra para o usuário é só o essencial e sensível (login no Supabase e colar o Client Secret).

---

## 📌 Conteúdo

- **SKILL.md**, o fluxo completo ponta a ponta (descoberta → projeto Google dedicado → consent screen → OAuth client → Supabase → branding → **verificação de posse do domínio** → verify branding → teste → tutorial), com a divisão de responsabilidades e as armadilhas reais.
- **PROMPT.md**, prompts prontos para disparar a skill.
- **scripts/descobrir-dados.sh**, confirma a **posse do domínio**, detecta o **registrador/DNS** (Wix, Cloudflare, Registro.br, GoDaddy, Vercel…), acha as rotas legais (privacidade/termos 200) e o **Supabase ref**.
- **scripts/set-site-verification.sh**, automatiza a verificação de posse **via meta-tag no site + deploy** (grava o `google-site-verification` numa tabela de settings), sem o usuário precisar mexer no DNS.

---

## ⚡ Como funciona (resumo)

A tela do Google mostra `supabase.co` porque o redirect do Supabase Auth é `<ref>.supabase.co/auth/v1/callback` e o app não tem **branding verificado**. A skill cria um **projeto Google dedicado** (consent screen é por projeto, não por cliente), configura o branding, **verifica a posse do domínio** e **submete a verificação de branding**.

**Verificar a posse do domínio** é o pulo do gato, dois caminhos:
- **A (automatizável, preferido):** propriedade **URL-prefix** no Search Console + **meta-tag** publicada no site (via banco de settings + redeploy, ou direto no `<head>`). O Claude faz quase tudo.
- **B (DNS):** propriedade **Domain** + registro **TXT/CNAME** no registrador (o usuário adiciona 1 registro, sem apagar os existentes).

Com escopos básicos (`email profile`) e o domínio verificado, o Google faz a **verificação de branding automaticamente**. Se o domínio foi verificado na hora, pode levar de minutos a algumas horas até a tela trocar (a skill é honesta sobre isso).

---

## 💻 Pré-requisitos

- SaaS com **domínio próprio** (não só `*.vercel.app`) e páginas de **privacidade/termos** públicas (200).
- Chrome logado na conta Google **dona do domínio** (Claude in Chrome).
- **Acesso ao repo/deploy** do SaaS (recomendado), para automatizar a verificação de posse.

---

## 📌 O que só o usuário faz

- **Login no Supabase** (Claude não digita senhas).
- **Copiar o Client Secret** do Google e colar no Supabase (Claude nunca digita/lê secrets).
- Adicionar o **TXT no DNS**, **apenas** se optar pelo caminho B (o A dispensa DNS).

---

## 📌 Validado

- **pytrack (2026-07-28):** domínio já no Search Console → branding automático em <5 min.
- **Linkium/linkium.me (2026-07-30):** DNS na Wix; posse verificada **sem DNS do usuário** (meta-tag + redeploy); Supabase trocado; branding submetido.

---

## 📁 Estrutura de pastas

```text
SKILL.md                          o roteiro que o Claude segue
PROMPT.md                         pedido pronto para copiar
scripts/descobrir-dados.sh        acha domínio, registrador e projeto
scripts/set-site-verification.sh  coloca a etiqueta de verificação no site
```

---

## ❓ Perguntas frequentes

**Quanto tempo o Google leva para aprovar?**
Depende dele, e pode levar dias. Até lá, o login continua funcionando com a tela antiga.

**Preciso mexer no DNS?**
Na maioria dos casos não: a posse do domínio é provada por uma etiqueta no próprio site.

**Funciona sem Supabase?**
A parte do Google, sim. A troca do provedor foi escrita para o Supabase.

---

## 📄 Licença

Sem arquivo de licença neste repositório: até que uma seja incluída, valem os direitos do autor. Fale com [Estevam Souza](https://www.estevamsouza.com.br/contact) antes de reutilizar.

---

<div align="center">

Feito por [Estevam Souza](https://www.estevamsouza.com.br)

</div>
