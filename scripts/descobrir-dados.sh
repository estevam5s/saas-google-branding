#!/bin/bash
# Descobre os dados necessários para configurar o branding do Google OAuth de um SaaS:
# - rotas legais reais (privacidade/termos que retornam 200)
# - Supabase project ref (se passado o domínio, tenta achar no bundle/env)
# Uso: ./descobrir-dados.sh https://www.meusaas.com.br [caminho/do/dir/do/saas]
set -u
BASE="${1:?uso: descobrir-dados.sh <URL do SaaS> [dir]}"
DIR="${2:-}"
BASE="${BASE%/}"
# extrai o domínio raiz (sem protocolo, sem www, sem path)
HOSTNAME=$(echo "$BASE" | sed -E 's#^https?://##; s#/.*$##')
ROOT=$(echo "$HOSTNAME" | sed -E 's#^www\.##')

echo "=== $BASE ==="
echo "--- posse do domínio ($ROOT) ---"
A_APEX=$(dig +short A "$ROOT" 2>/dev/null | head -1)
A_WWW=$(dig +short A "www.$ROOT" 2>/dev/null | head -1)
if [ -z "$A_APEX" ] && [ -z "$A_WWW" ]; then
  echo "  ⚠️  o domínio $ROOT não resolve — confirme se o usuário TEM esse domínio antes de prosseguir"
else
  echo "  resolve: apex=$A_APEX www=$A_WWW"
fi
# registrador / DNS (onde o usuário adiciona registros, se optar por DNS)
NS=$(dig +short NS "$ROOT" 2>/dev/null | tr '\n' ' ')
echo "  nameservers: ${NS:-<none>}"
case "$NS" in
  *wixdns*)        echo "  → DNS na WIX: manage.wix.com/account/domains → Gerenciar registros DNS";;
  *cloudflare*)    echo "  → DNS na CLOUDFLARE: dash.cloudflare.com → DNS → Records";;
  *registro.br*)   echo "  → DNS no REGISTRO.BR: registro.br → painel do domínio → DNS";;
  *domaincontrol*) echo "  → DNS na GODADDY: dcc.godaddy.com → DNS";;
  *vercel-dns*)    echo "  → DNS na VERCEL: vercel.com → domínio → DNS";;
  *) echo "  → registrador/DNS: veja whois abaixo";;
esac
whois "$ROOT" 2>/dev/null | grep -iE "registrar:|registrar url|reseller|creation date|creat|expir" | head -6 | sed 's/^/  /'
echo "  TXT atuais: $(dig +short TXT "$ROOT" @8.8.8.8 2>/dev/null | tr '\n' ' ' | sed 's/  */ /g')"
# canônico (www vs apex) — use na home/JS origins
CANON=$(curl -s -o /dev/null -w '%{url_effective}' -L --max-time 12 "$BASE" 2>/dev/null)
echo "  canônico: ${CANON:-$BASE}"

echo "--- rotas legais (procurando 200) ---"
CANDS=(/privacidade /termos /legal/privacidade /legal/termos /privacy /terms \
       /politica-de-privacidade /termos-de-uso /termos-de-servico /legal/privacy /legal/terms)
PRIV=""; TERMS=""
for p in "${CANDS[@]}"; do
  code=$(curl -s -o /dev/null -w '%{http_code}' -L --max-time 12 "$BASE$p" 2>/dev/null)
  if [ "$code" = "200" ]; then
    echo "  200  $BASE$p"
    case "$p" in *privac*|*privacidade*) [ -z "$PRIV" ] && PRIV="$BASE$p";; *term*) [ -z "$TERMS" ] && TERMS="$BASE$p";; esac
  fi
done
[ -z "$PRIV" ] && echo "  ⚠️  nenhuma rota de PRIVACIDADE 200 — verifique manualmente"
[ -z "$TERMS" ] && echo "  ⚠️  nenhuma rota de TERMOS 200 — verifique manualmente"

echo "--- Supabase ref ---"
REF=""
# 1) tenta no bundle da home (client Supabase costuma expor a URL)
REF=$(curl -s --max-time 15 "$BASE" 2>/dev/null | grep -oE 'https://[a-z0-9]{20}\.supabase\.co' | head -1 | sed -E 's#https://([a-z0-9]+)\.supabase\.co#\1#')
# 2) tenta nos assets JS
if [ -z "$REF" ]; then
  for c in $(curl -s --max-time 15 "$BASE" 2>/dev/null | grep -oE '/(assets|_next/static/chunks)/[a-zA-Z0-9._/-]+\.js' | sort -u | head -25); do
    r=$(curl -s --max-time 12 "$BASE$c" 2>/dev/null | grep -oE '[a-z0-9]{20}\.supabase\.co' | head -1 | sed -E 's#\.supabase\.co##')
    [ -n "$r" ] && { REF="$r"; break; }
  done
fi
# 3) tenta no .env do dir do SaaS
if [ -z "$REF" ] && [ -n "$DIR" ]; then
  REF=$(grep -rhoE 'https://[a-z0-9]{20}\.supabase\.co' "$DIR"/.env* 2>/dev/null | head -1 | sed -E 's#https://([a-z0-9]+)\.supabase\.co#\1#')
fi

if [ -n "$REF" ]; then
  echo "  ref: $REF"
  echo "  redirect URI: https://$REF.supabase.co/auth/v1/callback"
else
  echo "  ⚠️  ref não encontrado automaticamente — pegue em CREDENCIAIS-SAAS.md ou no Supabase dashboard"
fi

echo ""
echo "=== RESUMO (use no console do Google) ==="
echo "  Home:     $BASE"
echo "  Privacy:  ${PRIV:-<preencher>}"
echo "  Terms:    ${TERMS:-<preencher>}"
echo "  Redirect: ${REF:+https://$REF.supabase.co/auth/v1/callback}"
echo "  JS origins: $BASE  e  $(echo "$BASE" | sed -E 's#://www\.#://#')"
