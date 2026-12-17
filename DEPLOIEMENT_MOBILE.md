# Déployer MyIzakaya sur Android

Le jeu peut être publié sur GitHub Pages et installé depuis Chrome comme application Web (PWA). MyIzakaya utilise le rendu **Compatibility**, le format portrait et **Godot 4.7.2-stable**.

## Configuration Web du projet

- Le preset **Web PWA** exporte `index.html` avec **Thread Support** désactivé et **Progressive Web App** activé en mode **Standalone**, orientation **Portrait**. `export_presets.cfg` inclut les métadonnées JSON et les dialogues TXT lus via `FileAccess`. [Export Web Godot](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)
- Le workflow `.github/workflows/deploy-web.yml` utilise `GODOT_RELEASE` pour installer Godot et les templates correspondants. Ajuster cette valeur si la version locale change. Le script `web/prepare_pwa.py` prépare le cache hors ligne, y compris les fichiers `.wasm` et `.pck`.
- Le dossier `web/` contient les icônes 512 × 512 et 192 × 192. Le nom affiché vient de `application/config/name`. GitHub Actions publie l’export comme artefact et `build/` reste local.

## Publier sur GitHub Pages

1. Créer le dépôt GitHub de MyIzakaya et pousser les fichiers sur la branche par défaut, par exemple `main`. Avec GitHub Free, le dépôt doit être public pour utiliser Pages. [Configuration de GitHub Pages](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages)
2. Dans **Settings → Pages**, choisir **GitHub Actions** comme source. Dans **Actions → Publish Godot Web to GitHub Pages**, cliquer sur **Run workflow** et sélectionner la branche. Laisser `debug` décoché pour la version standard.
3. Une fois le job **deploy** terminé, ouvrir l’URL indiquée dans **Settings → Pages**, généralement `https://<compte>.github.io/<dépôt>/`. Pour chaque mise à jour, pousser les changements puis relancer le workflow.

## Installer et vérifier sur Android

1. Ouvrir l’URL HTTPS dans Chrome, attendre que le jeu soit chargé et choisir **Installer** dans le menu. Lancer ensuite le jeu depuis son icône une première fois avec Internet. [Installation dans Chrome Android](https://support.google.com/chrome/answer/9658361?hl=fr)
2. Vérifier le catalogue du décor et le chargement des sprites. Modifier le décor, fermer le jeu puis le rouvrir en mode avion depuis son icône. Vérifier que le jeu démarre et que le décor personnalisé est conservé.
3. Après un nouveau déploiement, rouvrir le jeu en ligne et toucher **Installer la mise à jour** si le bouton apparaît. Garder la même URL et le même profil Chrome pour retrouver la sauvegarde locale `user://decor_layout.cfg`.

Au premier lancement de cette version sur Android, le jeu importe les réglages debug du laptop depuis `mobile_debug/`. Les modifications effectuées ensuite sur le téléphone sont sauvegardées dans ce profil Chrome.
