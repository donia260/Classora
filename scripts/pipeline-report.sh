#!/usr/bin/env sh
# =============================================================================
# Rapport de pipeline - Classora
# -----------------------------------------------------------------------------
# Genere pipeline-report.txt : resume d'une execution Jenkins (quel pipeline,
# quel code, quel resultat). Ce fichier est archive avec les autres artefacts.
#
# Usage (dans Jenkins, bloc post { always { ... } }) :
#   ./scripts/pipeline-report.sh "${currentBuild.currentResult}" pipeline-report.txt
#
# Utilise les variables d'environnement fournies par Jenkins :
#   JOB_NAME, BUILD_NUMBER, BUILD_URL, BRANCH_NAME, CHANGE_ID, CHANGE_TARGET,
#   TAG_NAME, GIT_COMMIT
# =============================================================================

STATUS="${1:-UNKNOWN}"
REPORT="${2:-pipeline-report.txt}"
SMOKE_FILE="${SMOKE_FILE:-smoke-results.txt}"

# --- Quel pipeline a ete declenche ? ------------------------------------------
if [ -n "$TAG_NAME" ]; then
  TRIGGER="Tag $TAG_NAME  -> Pipeline 3 : Build versionne"
elif [ -n "$CHANGE_ID" ]; then
  TRIGGER="Pull Request #$CHANGE_ID vers ${CHANGE_TARGET:-dev}  -> Pipeline 1 : Build & Smoke sur PR"
elif [ "$BRANCH_NAME" = "dev" ]; then
  TRIGGER="Push sur dev  -> Pipeline 2 : Build complet"
else
  TRIGGER="Branche ${BRANCH_NAME:-inconnue} (execution manuelle)"
fi

# --- Informations sur le code --------------------------------------------------
COMMIT="${GIT_COMMIT:-$(git rev-parse HEAD 2>/dev/null || echo inconnu)}"
COMMIT_MSG=$(git log -1 --format='%s' 2>/dev/null || echo inconnu)
AUTHOR=$(git log -1 --format='%an' 2>/dev/null || echo inconnu)

# --- Resultat du smoke test ----------------------------------------------------
if [ -f "$SMOKE_FILE" ]; then
  SMOKE_STATUS=$(grep "STATUT GLOBAL" "$SMOKE_FILE" | sed 's/.*STATUT GLOBAL : //')
  SMOKE_SCORE=$(grep "Tests reussis" "$SMOKE_FILE" | sed 's/.*Tests reussis : //')
else
  SMOKE_STATUS="NON EXECUTE (le pipeline s'est arrete avant le smoke test)"
  SMOKE_SCORE="-"
fi

# --- Ecriture du rapport -------------------------------------------------------
{
  echo "=============================================="
  echo " RAPPORT DE PIPELINE - Classora"
  echo "=============================================="
  echo " Date            : $(date '+%Y-%m-%d %H:%M:%S')"
  echo " Job Jenkins     : ${JOB_NAME:-local}"
  echo " Build n°        : ${BUILD_NUMBER:-local}"
  echo " URL du build    : ${BUILD_URL:--}"
  echo " Declencheur     : $TRIGGER"
  echo "----------------------------------------------"
  echo " Commit          : $COMMIT"
  echo " Message         : $COMMIT_MSG"
  echo " Auteur          : $AUTHOR"
  echo "----------------------------------------------"
  echo " Node.js         : $(node -v 2>/dev/null || echo 'non disponible')"
  echo " Docker          : $(docker --version 2>/dev/null || echo 'non disponible')"
  echo "----------------------------------------------"
  echo " Smoke test      : $SMOKE_STATUS"
  echo " Tests reussis   : $SMOKE_SCORE"
  echo "----------------------------------------------"
  echo " RESULTAT FINAL  : $STATUS"
  echo "=============================================="
} > "$REPORT"

cat "$REPORT"
