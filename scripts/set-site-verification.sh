#!/bin/bash
# Automatiza a verificação de POSSE do domínio no Google Search Console via meta-tag,
# SEM o usuário mexer no DNS — para SaaS cujo layout lê o token de google-site-verification
# de uma tabela de settings (ex.: Next.js generateMetadata lendo platform_settings) e emite
# a <meta name="google-site-verification">.
#
# Fluxo: grava o token no banco (PATCH via service_role) → (você) redeploy → confirma no HTML ao vivo.
# Depois disso: no Search Console, propriedade URL-prefix https://www.SAAS.com → método HTML tag → Verify.
#
# Uso:
#   ./set-site-verification.sh <ref-supabase> <service_role_key> <TOKEN> [tabela] [coluna] [id]
#   TOKEN = o valor do content da meta (SEM o "google-site-verification="), ex.: K2kmHv8e0kmYisC2r1Qu...
# Defaults: tabela=platform_settings coluna=google_site_verification id=1
set -u
REF="${1:?uso: set-site-verification.sh <ref> <service_role> <TOKEN> [tabela] [coluna] [id]}"
SR="${2:?falta service_role key}"
TOKEN="${3:?falta o TOKEN (só o content, sem google-site-verification=)}"
TABLE="${4:-platform_settings}"
COL="${5:-google_site_verification}"
ID="${6:-1}"
# tira o prefixo se o usuário colou a linha inteira
TOKEN="${TOKEN#google-site-verification=}"

BASE="https://$REF.supabase.co/rest/v1/$TABLE"
echo "== antes =="
curl -s "$BASE?id=eq.$ID&select=id,$COL" -H "apikey: $SR" -H "Authorization: Bearer $SR"
echo ""
echo "== gravando token =="
curl -s -X PATCH "$BASE?id=eq.$ID" \
  -H "apikey: $SR" -H "Authorization: Bearer $SR" \
  -H "Content-Type: application/json" -H "Prefer: return=representation" \
  -d "{\"$COL\":\"$TOKEN\"}" | sed -E "s/.*\"$COL\":(\"[^\"]*\").*/updated: \\1/"
echo ""
echo "PRÓXIMO PASSO:"
echo "  1) limpe ._* e faça deploy do SaaS (a rota é estática → token só entra no HTML após rebuild):"
echo "     find <dir> -path '*/node_modules' -prune -o -name '._*' -delete"
echo "     vercel --prod --yes --cwd <dir>"
echo "  2) confirme no ar:  curl -s https://www.SAAS.com/?nc=\$RANDOM | grep -i google-site-verification"
echo "  3) Search Console → URL-prefix https://www.SAAS.com → HTML tag → Verify"
