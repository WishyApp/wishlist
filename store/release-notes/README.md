# Notes de version des stores

Un dossier par version, trois fichiers :

- `app-store-fr.txt` et `app-store-en.txt` : champ « Nouveautés » / "What's New" d'App Store Connect, une langue par fichier.
- `google-play.txt` : champ « Release notes » de Play Console, à coller tel quel. Chaque langue est entre ses balises (`<fr-FR>…</fr-FR>`, `<en-GB>…</en-GB>`), le format que Play Console attend. Play limite chaque langue à 500 caractères, balises non comprises.

Texte grand public, tiré du `CHANGELOG.md` : les nouveautés visibles d'abord, puis les corrections qui comptent pour les utilisateurs. Les points propres à Android (mises à jour in-app) ne vont que dans `google-play.txt`.
