# Tableau de bord des ergothèques

Une page statique, sans construction : `index.html`.

## Déployer

Comme le portail IVY : le serveur sert un clone de ce dépôt, et déployer revient
à y faire un `git pull` de `main`. Commiter et pousser d'abord.

```sh
cp publish.conf.example publish.conf   # une fois : le serveur
make up               # la page en local
make dry-run          # ce qui serait déployé
make publish          # déployer
make publish-github   # la même chose, par le bouton GitHub Actions
```

Après un changement dans `caddy/Caddyfile`, redémarrer le conteneur
`dashboard-ergotheque-caddy` sur le serveur.
