# Déploiement du tableau de bord, sur le modèle du portail IVY.
#
# Le serveur sert un clone git de ce dépôt : déployer = y faire un `git pull`.
#   make publish         # depuis ta machine : ssh + git pull
#   make publish-github  # par le bouton GitHub Actions (demande gh)
# Les deux déploient ce qui est poussé sur main, jamais ta copie de travail.
#
# Le serveur se règle dans publish.conf (hors de git : ce dépôt est public).

REMOTE_USER ?= $(USER)
SSH_PORT    ?= 22
-include publish.conf

# -A : sur le serveur, le `git pull` se connecte à GitHub avec TA clé.
SSH := ssh -A -p $(SSH_PORT) $(REMOTE_USER)@$(REMOTE_HOST)

# Préfixe 91 du plan de ports commun, 80 = entrée HTTP.
PREVIEW_PORT ?= 9180

.DEFAULT_GOAL := help
.PHONY: help up down publish publish-github dry-run _conf _check-pushed

help: ## Afficher cette aide
	@grep -E '^[a-z-]+:.*?## ' $(firstword $(MAKEFILE_LIST)) | awk 'BEGIN{FS=":.*?## "}{printf "  \033[1;32mmake %-15s\033[0m %s\n", $$1, $$2}'

up: ## Servir la page en local, avec la configuration de production
	@docker run -d --rm --name dashboard-ergotheque-local -p 127.0.0.1:$(PREVIEW_PORT):80 \
		-v "$(CURDIR)":/srv:ro -v "$(CURDIR)/caddy":/etc/caddy:ro caddy:2.11.2-alpine >/dev/null
	@echo "✓ http://localhost:$(PREVIEW_PORT)  (make down pour arrêter)"

down: ## Arrêter la page locale
	@docker stop dashboard-ergotheque-local

_conf:
	@test -n "$(REMOTE_HOST)" && test -n "$(REMOTE_PATH)" || { echo "✗ Serveur inconnu : cp publish.conf.example publish.conf, puis remplis-le."; exit 1; }

# Prévient, sans bloquer, si ta copie diffère de ce qui sera déployé.
_check-pushed:
	@git fetch origin --quiet 2>/dev/null || true
	@test -z "$$(git status --porcelain)" || echo "⚠ Modifications non commitées : elles ne seront PAS déployées."
	@test "$$(git log origin/main..HEAD --oneline 2>/dev/null | wc -l)" -eq 0 || echo "⚠ Commits absents de main sur GitHub : ils ne seront PAS déployés."

dry-run: _conf ## Lister les commits qui seraient déployés
	@out=$$($(SSH) "cd '$(REMOTE_PATH)' && git fetch origin --quiet && git log --oneline HEAD..origin/main") || exit 1 ; \
	if [ -n "$$out" ]; then echo "$$out"; else echo "Rien à déployer : le serveur est à jour."; fi

publish: _conf _check-pushed ## Déployer depuis ta machine
	@$(SSH) "cd '$(REMOTE_PATH)' && git pull --ff-only && git log -1 --oneline"
	@echo "✓ Terminé."

publish-github: _check-pushed ## Déployer par GitHub Actions
	@gh workflow run publish.yml && sleep 4
	@gh run watch $$(gh run list --workflow=publish.yml --limit 1 --json databaseId -q '.[0].databaseId') --exit-status
	@echo "✓ Terminé."
