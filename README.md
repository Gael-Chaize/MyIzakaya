# MyIzakaya

Ouvrir `project.godot` et lancer avec **F5**, ou double-cliquer sur `Lancer le prototype.cmd` si l’éditeur Godot est dans le dossier parent. La scène est en portrait. Le bouton **Debug** en haut à droite ouvre un panneau vide et permet de le refermer au toucher ou à la souris.

## Images et JSON

Déposer les images dans `Source/Sprites/` ou `Source/Backgrounds/`. Godot les importe à l’ouverture du projet dans l’éditeur. Pour associer des métadonnées à une image, placer un JSON de même nom à côté, par exemple `lanterne.png` et `lanterne.json`. Le JSON doit contenir un objet. Il est facultatif pour une image seule, notamment un fond.

```json
{
  "pivot_px": [32, 96],
  "frames": {
    "idle_0": { "x": 0, "y": 0, "w": 64, "h": 96 }
  }
}
```

`ArtImport.load_art("res://Source/Sprites/lanterne.png")` renvoie `texture` et `metadata`, ou `error` si l’image ou le JSON est invalide. La texture peut être affectée à un `Sprite2D` ou un `TextureRect`. L’exemple de JSON propose des coordonnées en pixels depuis le coin supérieur gauche. Le découpage d’atlas, le pivot et la lecture animée seront à brancher quand le format des sprites sera fixé.

Lors d’un futur export mobile, inclure `Source/**/*.json` dans le filtre des fichiers à exporter pour que `FileAccess` puisse les lire.

## Édition du décor

Le bouton **Éditer décor**, sous **Debug**, affiche la liste des éléments de `Source/Sprites/`, puis **Add**, **Remove** et **Scale (%)**. Chaque entrée `captures` des JSON est un élément séparé, découpé avec `bbox` et positionné avec son `pivot` ; ce ne sont pas des frames d’animation.

- **Add** ajoute l’élément choisi au centre de la scène et le sélectionne.
- Cliquer sur un élément le sélectionne (cadre jaune), puis glisser pour le déplacer. Les positions sont arrondies au pixel dans le repère 720 × 1280 du jeu.
- Les flèches du clavier déplacent la sélection de **1 pixel** par appui, avec répétition si la touche est maintenue.
- **Remove** supprime la sélection ; **Scale (%)** permet de saisir son échelle (100 % = taille originale).
- **Fin édition** masque les outils et conserve le décor pendant la session. Les placements ne sont pas encore sauvegardés entre deux lancements.
