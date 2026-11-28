// Liens des stores, partagés par l'accueil (landing.js) et la page de
// secours (app.js). Un lien à null (app retirée d'un store) fait afficher
// « bientôt » sur l'accueil, un bouton vers l'accueil sur la page de secours,
// et Android sans l'app retombe sur l'accueil au lieu du Play Store.
// En changeant un lien, mettre aussi à jour les rangées des stores écrites en
// dur dans index.html (affichées sans JavaScript).
"use strict";

window.WISHY_STORES = Object.freeze({
  // App Store Connect → Informations sur l'app → Identifiant Apple. Sans
  // code pays : Apple ouvre la fiche du pays du visiteur.
  appStore: "https://apps.apple.com/app/id6755930972",
  playStore: "https://play.google.com/store/apps/details?id=com.raphtang.wishy",
});
