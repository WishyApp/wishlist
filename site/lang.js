// Langue du site, partagée par l'accueil (landing.js), la page d'aide
// (support.js) et la page de secours (app.js) pour qu'elles affichent toujours
// la même : ?lang=, puis le choix enregistré par un bouton de langue, puis la
// langue du navigateur. Seul un bouton enregistre un choix : un lien avec
// ?lang= ne change que la page ouverte, et les liens entre pages portent la
// langue affichée (withLang).
"use strict";

(function () {
  const STORAGE_KEY = "wishy-lang";

  function isSupported(lang) {
    return lang === "fr" || lang === "en";
  }

  function readStored() {
    try {
      return window.localStorage.getItem(STORAGE_KEY);
    } catch (error) {
      return null;
    }
  }

  // Captures de l'app : le français est le src écrit dans le HTML (visible sans
  // JavaScript), l'anglais est cherché ici via data-i18n-src.
  const EN_IMAGES = {
    imgHome: "/img/app-home-en.webp",
    imgWl: "/img/app-wl-en.webp",
    imgBooked: "/img/app-booked-en.webp",
    imgFriendWish: "/img/app-friendwish-en.webp",
    imgFriendWl: "/img/app-friendwl-en.webp",
  };

  // Garde la valeur française d'origine d'un élément pour pouvoir y revenir.
  function remember(element, key, value) {
    if (!(key in element.dataset)) {
      element.dataset[key] = value;
    }
    return element.dataset[key];
  }

  // Adresse d'une autre page du site, avec la langue affichée en ?lang=.
  function withLang(href, lang) {
    const url = new URL(href, window.location.href);
    url.searchParams.set("lang", lang);
    return url.pathname + url.search + url.hash;
  }

  window.WISHY_LANG = Object.freeze({
    remember,

    // "fr" ou "en". Ne fait que lire : rien n'est enregistré.
    initial() {
      const fromUrl = new URLSearchParams(window.location.search).get("lang");
      if (isSupported(fromUrl)) {
        return fromUrl;
      }
      const stored = readStored();
      if (isSupported(stored)) {
        return stored;
      }
      const browser = (navigator.language || "fr").toLowerCase();
      return browser.startsWith("fr") ? "fr" : "en";
    },

    withLang,

    // Textes des pages traduites. Le français est écrit dans le HTML et gardé
    // (remember) pour y revenir ; texts contient l'anglais :
    // - data-i18n : texte simple (textContent) ;
    // - data-i18n-html : texte avec balises (lien, <em>), chaînes du site ;
    // - data-i18n-attr="attribut:clé" : un attribut (aria-label, alt...) ;
    // - data-href-en : adresse de la version anglaise d'un lien.
    applyTexts(texts, lang) {
      const isEn = lang === "en";
      document.documentElement.lang = lang;

      document.querySelectorAll("[data-i18n]").forEach((element) => {
        const fr = remember(element, "fr", element.textContent);
        const en = texts[element.dataset.i18n];
        element.textContent = isEn && en ? en : fr;
      });

      document.querySelectorAll("[data-i18n-html]").forEach((element) => {
        const fr = remember(element, "frHtml", element.innerHTML);
        const en = texts[element.dataset.i18nHtml];
        element.innerHTML = isEn && en ? en : fr;
      });

      document.querySelectorAll("[data-i18n-attr]").forEach((element) => {
        const [attribute, key] = element.dataset.i18nAttr.split(":");
        const fr = remember(element, "frAttr", element.getAttribute(attribute) || "");
        element.setAttribute(attribute, isEn && texts[key] ? texts[key] : fr);
      });

      // Liens vers une page qui existe en anglais : data-href-en donne l'adresse.
      document.querySelectorAll("[data-href-en]").forEach((element) => {
        const frHref = remember(element, "frHref", element.getAttribute("href"));
        element.setAttribute("href", isEn ? element.dataset.hrefEn : frHref);
        element.setAttribute("hreflang", lang);
      });

      // Liens vers une autre page du site qui suivent la langue affichée.
      document.querySelectorAll("[data-lang-link]").forEach((element) => {
        const href = remember(element, "frLangHref", element.getAttribute("href"));
        element.setAttribute("href", withLang(href, lang));
      });

      document.querySelectorAll("[data-lang-toggle]").forEach((button) => {
        button.textContent = isEn ? "FR" : "EN";
        button.setAttribute("aria-label", isEn ? "FR, passer en français" : "EN, switch to English");
      });
    },

    // Passe les <img data-i18n-src> dans la langue donnée (retour au français
    // possible : le src d'origine est gardé dans data-fr-src).
    applyImages(lang) {
      document.querySelectorAll("[data-i18n-src]").forEach((element) => {
        const fr = remember(element, "frSrc", element.getAttribute("src") || "");
        const en = EN_IMAGES[element.dataset.i18nSrc];
        element.setAttribute("src", lang === "en" && en ? en : fr);
      });
    },

    // Choix fait avec un bouton de langue : enregistré, et ?lang= de l'adresse
    // mis à jour pour qu'un rechargement ne revienne pas à l'ancienne langue.
    choose(lang) {
      try {
        window.localStorage.setItem(STORAGE_KEY, lang);
      } catch (error) {
        // Stockage indisponible (navigation privée) : la langue ne sera pas retenue.
      }
      const url = new URL(window.location.href);
      if (url.searchParams.has("lang")) {
        url.searchParams.set("lang", lang);
        window.history.replaceState(null, "", url);
      }
    },
  });
})();
