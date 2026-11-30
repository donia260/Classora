\# Workflow Git - Classora



\## Branches

\- main : code stable, protégée, seules les releases en partent.

\- dev : intégration de l'équipe, protégée. Un push déclenche le build complet.

\- feature/<sujet> : une fonctionnalité, créée depuis dev.



\## Cycle de travail

1\. git switch dev puis git pull

2\. git switch -c feature/mon-sujet

3\. Commits, puis git push -u origin feature/mon-sujet

4\. Pull Request vers dev : Jenkins lance "Build \& Smoke"

5\. Review (1 approbation) puis Squash and merge



Jamais de commit direct sur main ni dev.



\## Commits

Format : type(portée): message

Types : feat, fix, docs, refactor, test, build, ci, chore

Exemple : feat(homework): add homework service



\## Versions (tags)

Format vX.Y.Z (SemVer). Un tag poussé depuis main déclenche le "Build versionné".

git tag -a v1.0.0 -m "Release v1.0.0"

git push origin v1.0.0

Un tag n'est jamais supprimé : en cas d'erreur, on publie v1.0.1.

Demo : changement valide.

## Convention de nommage des branches
| Préfixe | Usage | Exemple |
|---|---|---|
| feature/ | Nouvelle fonctionnalité | feature/jenkinsfile-pipelines |
| fix/ | Correction de bug | fix/nginx-healthcheck |
| docs/ | Documentation, rapport | docs/branch-convention |
| ci/ | Pipelines, Docker | ci/smoke-tests |

Règles :
- minuscules, mots séparés par des tirets, pas d'espaces ni d'accents ;
- un seul sujet par branche ;
- toujours créée depuis dev et fusionnée vers dev par Pull Request ;
- supprimée après la fusion