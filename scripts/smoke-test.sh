BASE_URL="${1:-http://localhost:8081}"
RESULTS_FILE="${2:-smoke-results.txt}"
MAX_WAIT="${SMOKE_MAX_WAIT:-30}"   # secondes max pour attendre le demarrage

PASSED=0
FAILED=0

# Ecrit une ligne a l'ecran ET dans le fichier de resultats
log() {
  echo "$1"
  echo "$1" >> "$RESULTS_FILE"
}

# Enregistre le resultat d'un test : check "nom du test" 0|1 "detail"
check() {
  if [ "$2" -eq 0 ]; then
    PASSED=$((PASSED + 1))
    log "[PASSED] $1"
  else
    FAILED=$((FAILED + 1))
    log "[FAILED] $1 -> $3"
  fi
}

# Renvoie uniquement le code HTTP d'une URL (000 si le serveur ne repond pas)
http_code() {
  curl -s -o /dev/null -w "%{http_code}" --max-time 5 "$1"
}

# --- En-tete du rapport -------------------------------------------------------
: > "$RESULTS_FILE"
log "=============================================="
log " SMOKE TEST - Classora"
log " Date   : $(date '+%Y-%m-%d %H:%M:%S')"
log " Cible  : $BASE_URL"
log "=============================================="

# --- Etape 0 : attendre que le conteneur soit pret ----------------------------
log "Attente du demarrage de l'application (max ${MAX_WAIT}s)..."
i=0
until [ "$(http_code "$BASE_URL/health")" = "200" ]; do
  i=$((i + 1))
  if [ "$i" -ge "$MAX_WAIT" ]; then
    break
  fi
  sleep 1
done

# --- Test 1 : le endpoint /health repond 200 avec "OK" -------------------------
code=$(http_code "$BASE_URL/health")
body=$(curl -s --max-time 5 "$BASE_URL/health")
if [ "$code" = "200" ] && [ "$body" = "OK" ]; then
  check "GET /health renvoie 200 et 'OK'" 0
else
  check "GET /health renvoie 200 et 'OK'" 1 "code=$code, corps='$body'"
fi

# --- Test 2 : la page d'accueil repond 200 et contient le titre ----------------
code=$(http_code "$BASE_URL/")
page=$(curl -s --max-time 5 "$BASE_URL/")
if [ "$code" = "200" ] && echo "$page" | grep -q "<title>Classora"; then
  check "GET / renvoie 200 et le titre 'Classora'" 0
else
  check "GET / renvoie 200 et le titre 'Classora'" 1 "code=$code"
fi

# --- Test 3 : le fichier JavaScript de l'application est bien servi -------------
# Le build Vite genere un fichier du type /assets/index-XXXX.js reference dans
# index.html. S'il manque, l'application affiche une page blanche.
# Attention : si le fichier manque, Nginx renvoie index.html avec un code 200.
# On verifie donc aussi que la reponse est bien du JavaScript (Content-Type).
js_path=$(echo "$page" | grep -o 'src="/assets/[^"]*\.js"' | head -n 1 | sed 's/src="//;s/"//')
js_type=""
if [ -n "$js_path" ]; then
  js_type=$(curl -s -o /dev/null -w "%{http_code} %{content_type}" --max-time 5 "$BASE_URL$js_path")
fi
if echo "$js_type" | grep -q "^200 .*javascript"; then
  check "Bundle JavaScript servi ($js_path)" 0
else
  check "Bundle JavaScript servi" 1 "fichier JS absent ou mauvais type (recu: '$js_type')"
fi

# --- Test 4 : une route interne (/login) fonctionne (routage React) -------------
# Nginx doit renvoyer index.html pour toutes les routes de l'application.
code=$(http_code "$BASE_URL/login")
if [ "$code" = "200" ]; then
  check "GET /login renvoie 200 (routage SPA)" 0
else
  check "GET /login renvoie 200 (routage SPA)" 1 "code=$code"
fi

# --- Bilan --------------------------------------------------------------------
TOTAL=$((PASSED + FAILED))
log "----------------------------------------------"
log " Tests reussis : $PASSED / $TOTAL"
if [ "$FAILED" -eq 0 ]; then
  log " STATUT GLOBAL : PASSED"
  log "=============================================="
  exit 0
else
  log " STATUT GLOBAL : FAILED ($FAILED test(s) en echec)"
  log "=============================================="
  exit 1
fi
