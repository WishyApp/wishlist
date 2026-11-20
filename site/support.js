// Page d'aide : le français est écrit dans le HTML (visible sans JavaScript),
// l'anglais est appliqué ici selon WISHY_LANG (?lang=en, choix de l'accueil ou
// langue du navigateur). Les textes sont des constantes du site, d'où innerHTML
// pour garder les liens qu'ils contiennent.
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
    'In the app: Settings, then “Delete my account”. Without the app, or to find out what gets deleted, everything is explained in the <a href="/privacy#suppression-compte">privacy policy</a>.',
  madeBy: "Wishy · made by Raphaël &amp; Tanguy",
  footerNav: "Useful links",
  privacy: "Privacy",
  terms: "Terms of use",
};

(function () {
  const lang = window.WISHY_LANG.initial();
  if (lang !== "en") {
    return;
  }
  document.documentElement.lang = "en";
  document.title = EN.pageTitle;
  const description = document.querySelector('meta[name="description"]');
  if (description) {
    description.setAttribute("content", EN.pageDescription);
  }
  document.querySelectorAll("[data-i18n]").forEach((element) => {
    const text = EN[element.dataset.i18n];
    if (text) {
      element.innerHTML = text;
    }
  });
  document.querySelectorAll("[data-href-en]").forEach((element) => {
    element.setAttribute("href", element.dataset.hrefEn);
  });
  document.querySelectorAll("[data-i18n-label]").forEach((element) => {
    const label = EN[element.dataset.i18nLabel];
    if (label) {
      element.setAttribute("aria-label", label);
    }
  });
})();
