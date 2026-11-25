// Page d'aide : le français est écrit dans le HTML (visible sans JavaScript),
// l'anglais est appliqué ici avec la logique commune de lang.js
// (WISHY_LANG.applyTexts : data-i18n, data-i18n-html, data-i18n-attr,
// data-href-en).
//
// Chargé sans defer, juste après lang.js : en anglais, la page reste masquée
// (classe i18n-pending, cf. legal.css) jusqu'à la traduction, pour ne pas
// afficher le français une fraction de seconde.
"use strict";

const EN = {
  pageTitle: "Help and contact · Wishy",
  pageDescription: "Help, frequently asked questions and contact for the Wishy app.",
  back: "Back to home",
  title: "Help and contact",
  contactTitle: "Write to us",
  contactText1:
    'A question, a bug, an idea? Email us at <a href="mailto:wishyapp.contact@gmail.com?subject=Wishy%20%C2%B7%20help">wishyapp.contact@gmail.com</a>. There are two of us making Wishy and we read every message.',
  contactText2:
    "For a bug, tell us what you were doing, on which phone, and the app version. It's shown at the bottom of Settings. A screenshot helps a lot.",
  faqTitle: "Frequently asked questions",
  signInTitle: "I can't sign in",
  signInText1:
    "On first launch, the app opens on the sign-up screen. If you already have an account, tap “Already have an account? Sign in!”. You can sign in with your email or your username. Lost your password? “Forgot password?” on the sign-in screen emails you a reset link.",
  signInText2:
    "If you signed up with Apple or Google, sign in again with the same button. The Apple button only exists on iPhone: on Android, try “Forgot password?” with your account's email to create a password, or write to us.",
  shareTitle: "How do I share a wishlist?",
  shareText:
    "A public wishlist can be seen by anyone who has Wishy and has the link or finds it in the app. You can send it by link to anyone. A private wishlist no longer shows up for your friends and can no longer be shared by link. People who had already booked a wish on it still see its name.",
  bookedTitle: "Can I see what's been booked for me?",
  bookedText:
    "No, by default: your friends know, you don't. If you'd rather know, turn on “See what is booked” in the wishlist's settings. You can turn it off at any time.",
  friendTitle: "How do I add a friend?",
  friendText:
    "In the Friends tab, search for them by username or email and send them a request. Once they've accepted it, you'll find their public wishlists in the Friends tab.",
  shopTitle: "Add a wish from an online shop",
  shopText:
    "On the product page, tap the Share button of your browser or app, then choose Wishy. A new wish opens with the link (or the image) already filled in.",
  deleteTitle: "Delete my account",
  deleteText:
    'In the app: Settings, then “Delete my account”. Without the app, or to find out what gets deleted, everything is explained in the <a href="/privacy#suppression-compte" hreflang="en">privacy policy</a>.',
  madeBy: "Wishy · made by Raphaël & Tanguy",
  footerNav: "Useful links",
  privacy: "Privacy",
  terms: "Terms of use",
};

(function () {
  const root = document.documentElement;
  const LANG = window.WISHY_LANG || fallback();

  // lang.js absent (bloqué, erreur réseau) : même ordre sans choix enregistré
  // (?lang=, puis le navigateur), traduction vers l'anglais seulement, et pas
  // de bouton de langue.
  function fallback() {
    return {
      initial() {
        const fromUrl = new URLSearchParams(window.location.search).get("lang");
        if (fromUrl === "fr" || fromUrl === "en") {
          return fromUrl;
        }
        return (navigator.language || "fr").toLowerCase().startsWith("fr") ? "fr" : "en";
      },
      applyTexts(texts, lang) {
        if (lang !== "en") {
          return;
        }
        root.lang = "en";
        document.querySelectorAll("[data-i18n]").forEach((element) => {
          element.textContent = texts[element.dataset.i18n] || element.textContent;
        });
        document.querySelectorAll("[data-i18n-html]").forEach((element) => {
          element.innerHTML = texts[element.dataset.i18nHtml] || element.innerHTML;
        });
        document.querySelectorAll("[data-i18n-attr]").forEach((element) => {
          const [attribute, key] = element.dataset.i18nAttr.split(":");
          if (texts[key]) {
            element.setAttribute(attribute, texts[key]);
          }
        });
        document.querySelectorAll("[data-href-en]").forEach((element) => {
          element.setAttribute("href", element.dataset.hrefEn);
          element.setAttribute("hreflang", "en");
        });
      },
      remember: (element, key, value) => value,
    };
  }

  function applyLang(lang) {
    LANG.applyTexts(EN, lang);
    const frTitle = LANG.remember(root, "frTitle", document.title);
    document.title = lang === "en" ? EN.pageTitle : frTitle;
  }

  // Une seule lecture de la langue, pour le masquage et la traduction.
  let lang = LANG.initial();

  function init() {
    applyLang(lang);
    if (!window.WISHY_LANG) {
      return;
    }
    document.querySelectorAll("[data-lang-toggle]").forEach((button) => {
      button.hidden = false;
      button.addEventListener("click", () => {
        lang = lang === "fr" ? "en" : "fr";
        LANG.choose(lang);
        applyLang(lang);
      });
    });
  }

  if (lang === "en") {
    root.classList.add("i18n-pending");
  }
  document.addEventListener("DOMContentLoaded", () => {
    try {
      init();
    } finally {
      root.classList.remove("i18n-pending");
    }
  });
})();
