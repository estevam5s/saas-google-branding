# PROMPT.md — comandos prontos para a skill saas-google-branding

Cole um destes no Claude Code (ele carrega a skill `saas-google-branding` e opera o navegador + terminal).

## Aplicar em um SaaS (fluxo completo, automatizado)
```
Configure o "Sign in with Google" do SaaS <URL, ex: https://www.meusaas.com.br> para mostrar o
nome e o logo próprios na tela do Google (login e registro), em vez de xxxx.supabase.co — igual
fizemos no pytrack/Linkium. Use a skill saas-google-branding, fazendo o máximo automatizado:
detecte o registrador do domínio, crie o projeto Google dedicado, consent screen, OAuth client,
atualize o provider Google no Supabase (eu faço login e colo o Client Secret), VERIFIQUE a posse
do domínio (de preferência via meta-tag no site + deploy, sem eu mexer no DNS), submeta a
verificação de branding e me entregue um tutorial com prints.
```

## Se o domínio ainda NÃO está verificado no Google (sem mexer no DNS)
```
Quero o nome/logo do meu SaaS na tela do Google (skill saas-google-branding). Ainda não verifiquei
o domínio. Prefiro NÃO mexer no DNS — automatize a verificação de posse publicando a meta-tag
google-site-verification no meu site (tenho acesso ao repo e ao deploy Vercel) e verificando a
propriedade URL-prefix no Search Console. Depois faça o resto.
```

## Se eu prefiro verificar por DNS
```
Skill saas-google-branding. Vou verificar o domínio por DNS — me diga exatamente qual registro
(tipo, host, valor) adicionar e em qual painel (detecte meu registrador), sem eu apagar nada do
que já existe. Depois verifique e siga o fluxo.
```

## Rotacionar o Client Secret (se vazou no chat)
```
Rotacione o Client Secret do Google OAuth do <SaaS>: no console, cliente "<AppName> Web", gere um
novo secret (Add secret), eu colo no Supabase, você salva e remove o antigo, e atualiza o
CREDENCIAIS-SAAS.md.
```

## Re-checar a verificação de branding (quando estava "under review")
```
Checa aí o status do branding do <SaaS> no Google Cloud (projeto <id>). Se virou "verified and
being shown to users", testa a tela de consentimento ao vivo e me confirma com print. Se ainda
"under review", me diz e reagenda.
```

## O que a skill precisa de você (usuário)
- Estar logado no Chrome com a conta Google **dona do domínio**.
- **Fazer login no Supabase** quando pedido (o Claude não digita senhas).
- **Copiar o Client Secret** do Google e **colar no Supabase** (o Claude não digita/lê secrets).
- Se optar por verificação por **DNS**: adicionar 1 registro no painel do registrador (o caminho via meta-tag dispensa isso).

## Expectativa honesta
Com o domínio verificado, o Google faz a verificação de branding automática. Se o domínio foi
verificado **na hora**, a tela pode levar de minutos a **algumas horas** (até ~24h na 1ª vez) para
trocar `supabase.co` por "Nome + ícone". Não é erro — é a fila de revisão do Google.
