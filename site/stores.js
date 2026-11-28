// Liens des stores, partagés par l'accueil (landing.js) et la page de
// secours (app.js). Un lien à null (app retirée d'un store) fait afficher
// « bientôt » sur l'accueil, un bouton vers l'accueil sur la page de secours,
// et Android sans l'app retombe sur l'accueil au lieu du Play Store.
// En changeant un lien, mettre aussi à jour les liens écrits en dur dans
// index.html et share.html (affichés sans JavaScript).
"use strict";

window.WISHY_STORES = Object.freeze({
  // App Store Connect → Informations sur l'app → Identifiant Apple. Avec
  // /fr/ : sans code pays, apps.apple.com redirige un ordinateur vers la
  // fiche américaine. Sur iPhone, l'app App Store ouvre le store du compte.
  appStore: "https://apps.apple.com/fr/app/id6755930972",
  playStore: "https://play.google.com/store/apps/details?id=com.raphtang.wishy",
});
