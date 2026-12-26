# Changelog

Toutes les modifications notables de ce projet seront documentées dans ce fichier.

## [1.5.0] - 2026-12-26

### Nouvelles fonctionnalités

- **Ton année Wishy** : la carte de l'accueil a sa propre illustration, le personnage fier en haut de trois cadeaux. Les dix profils de l'année ont aussi chacun la leur sur l'écran du récap et l'image à partager (en ligne depuis le 26 décembre, sans mise à jour de l'app)
- **Carte « Choisis ton nom privé »** : l'accueil annonce le nom privé à ceux qui n'en ont pas encore, jusqu'au 31 janvier. « Choisir » ouvre l'écran Nom privé, et la carte disparaît dès qu'un nom est enregistré
- **Aperçu des liens sur iPhone** : quand le serveur ne trouve pas l'image ou le titre d'un lien (souvent sur Amazon), l'iPhone lit lui-même la page et complète l'aperçu. Le titre et le prix trouvés par le serveur s'affichent sans attendre

### Corrections de bugs

- La carte « Ton année Wishy » ne disparaît plus quand on ouvre le récap : elle reste jusqu'au 15 janvier, pour le revoir ou le partager à nouveau. « Masquer » la retire toujours pour de bon
- Sur une carte sombre de l'accueil, l'illustration est dessinée en blanc : à l'encre noire, elle était presque invisible
- Le titre d'un wish passe à la ligne dans le formulaire, sur 3 lignes au plus : un titre long n'est plus coupé à la saisie sur iPhone. Un retour à la ligne collé devient un espace
- En haut de l'accueil, ton nom privé s'affiche directement : le pseudo n'apparaît plus une fraction de seconde avant lui. Sur « Modifier le profil », la ligne « Nom privé » est remplie dès l'ouverture
- Les photos des membres d'une liste partagée (réglages de la liste, invitation, liste des membres) n'ont plus le cadre marron épais, comme ailleurs dans l'app ; l'avatar par défaut garde son cercle

### Technique

- Migration de la carte du nom privé (`home_cards`), appliquée à la prod par le tag
- Le build Android de la CD libère de l'espace disque avant de démarrer : la sauvegarde du cache Gradle échouait faute de place
- Profil « rêveur » du récap : seuil passé de 15 à 30 wishs ajoutés dans l'année, réglé en base le 26 décembre

## [1.4.0] - 2026-12-13

### Nouvelles fonctionnalités

- **Nom privé** : en plus de ton pseudo, tu peux choisir un nom que seuls tes amis voient (Modifier le profil › Nom privé). Tes amis le voient partout où l'app montre une personne : liste d'amis, fiche ami, membres d'une liste, réservations, accueil, et dans les notifications. Les autres, y compris les demandes d'amis en attente, voient toujours ton pseudo, qui reste celui de la connexion et de la recherche
  - La fiche d'un ami montre son `@pseudo` sous son nom privé
  - Le nom d'un ami se met à jour au retour dans l'app ou en tirant pour rafraîchir

### Corrections de bugs

- Le dialog « Dupliquer le wish » / « Ajouter à mes wishs » prend la couleur de la wishlist
- La feuille « Inviter des amis » ne monte plus jusqu'en haut de l'écran avec beaucoup d'amis, les classe par ordre alphabétique et a des lignes arrondies
- Les noms sont triés sans tenir compte des accents : « Émilie » passe avant « Zoé »
- Sur la fiche d'un ami, la date d'anniversaire et son compte à rebours ne sont plus coupés par la tuile de liste partagée

### Technique

- Le build Android de release ne lance plus le lint d'Android Gradle Plugin 9, qui plantait sur `firebase_core`

## [1.3.0] - 2026-12-12

### Nouvelles fonctionnalités

- **Notifications push** : Wishy prévient quand un ami t'envoie une demande ou l'accepte, quand un wish que tu as réservé est modifié ou supprimé, le jour de l'anniversaire d'un ami, pour une invitation à une liste partagée ou des wishs ajoutés à une liste partagée (regroupés), pour une demande de confirmation de réception et sa réponse. Deux rappels perso : 30 jours avant ton anniversaire, et le 25 novembre pour mettre tes wishlists à jour avant Noël. Toucher la notification ouvre l'écran concerné
  - L'app demande l'autorisation après une action utile (réservation, demande d'ami, liste créée…), avec une explication avant la fenêtre du système. « Plus tard » la met en pause 7 jours, et une carte sur l'accueil permet de les activer tant qu'elles sont coupées
  - L'accord est donné par compte : un autre compte sur le même téléphone ne reçoit rien sans le sien
  - Les textes suivent la langue de l'app
- **Choix de la langue** : une ligne « Langue » dans Réglages › Général permet de choisir le français, l'anglais ou l'arménien, ou de suivre la langue du téléphone. Le titre des aperçus de lien suit aussi la langue de l'app
- **Copier un wish** : depuis l'écran d'un wish, « Ajouter à mes wishs » copie le wish de quelqu'un d'autre dans une de tes wishlists, « Dupliquer le wish » copie le tien. Le formulaire s'ouvre pré-rempli et reste modifiable
- **Thème Noël** : une cinquième couleur de wishlist, rouge avec un motif de flocons à la place des vagues. De la neige tombe quelques secondes sur l'en-tête à l'ouverture de la liste (rien avec « Réduire les animations »)

### Corrections de bugs

- Un appui long sur le bouton retour n'affiche plus de bulle « Retour »
- Le champ de recherche du choix de devise utilise la police de l'app, et garde sa forme arrondie au focus, à la couleur de la wishlist
- **iOS** : les demandes d'accès à l'appareil photo et aux photos sont traduites en arménien

### Sécurité et confidentialité

- Politique de confidentialité mise à jour pour les notifications push : jeton de l'appareil, plateforme et langue, journal des envois gardé 90 jours, transfert vers Firebase Cloud Messaging
- À la déconnexion, le jeton de notification de l'appareil est retiré ; si la déconnexion se fait hors ligne, il l'est au prochain lancement avec une connexion

### Technique

- Flutter 3.50 (Riverpod 3, freezed 3, go_router 18, Android Gradle Plugin 9, paquets Swift sur iOS)
- **iOS 15 minimum** : les iPhone restés sur iOS 13 ou 14 ne reçoivent plus les mises à jour
- Les lectures du serveur sont retentées une fois en cas d'échec réseau
- Notes de version Play au format de la Play Console (une seule saisie, toutes langues)

## [1.2.0] - 2026-12-06

### Nouvelles fonctionnalités

- **Wishlists collaboratives** : le propriétaire d'une wishlist invite jusqu'à 9 amis depuis le panneau « Membres » des réglages. Les membres ajoutent, modifient et suppriment les wishs, changent le nom, la couleur et l'icône de la liste ; un wish reçu l'est par tous les membres. Les invitations arrivent sur l'accueil, la liste porte un badge, et ses lecteurs voient à qui ils offrent. La visibilité, la date de fin, l'archivage et la suppression restent au propriétaire
- **Confirmation de réception** : après avoir offert un cadeau réservé, on peut demander au propriétaire s'il l'a bien reçu. Il répond « Oui, reçu » ou « Pas encore » depuis l'accueil ou l'écran du wish. Une réservation confirmée ne peut plus être annulée ni modifiée
- **Plusieurs devises** : chaque wish garde sa devise, choisie à côté du prix. La devise par défaut vient de la région du téléphone et se change dans les Paramètres. Les wishs existants restent en euros
  - Le détail d'un wish affiche le prix converti dans ta devise quand elle diffère (« ≈ 27,64 € »)
  - Le champ prix suit les décimales de la devise (aucune pour le yen, trois pour le dinar koweïtien)
  - Ajouter un wish depuis un lien remplit le prix et sa devise quand la page produit les indique
- **Arménien** : l'app est disponible en arménien
- **Android** : quand une mise à jour est nécessaire ou conseillée, elle s'installe depuis l'app via Google Play, sans passer par la fiche du store

### Corrections de bugs

- Les mots de passe acceptent tous les caractères spéciaux que le serveur accepte (`-`, `_`, `+`, `/`…). Certains étaient refusés à l'inscription alors que tous les critères étaient remplis
- La barre de navigation flottante garde une marge en bas sur les téléphones qui n'en annoncent pas (iPhone 8, Android sans barre de gestes), et le trait de l'onglet actif reste centré sous l'icône sur les petits écrans
- L'aperçu d'un lien garde le titre ou l'image de secours quand une balise de la page est vide, et rend ce qu'il a trouvé quand la page est trop lente
- À l'étape du pseudo, le lien « Se déconnecter » se place selon la place réellement disponible au-dessus du clavier
- Plus de fine ligne en bord des vagues dans les barres d'en-tête

### Sécurité et confidentialité

- La fonction qui renvoyait l'email d'un compte à partir de son pseudo est supprimée : la connexion par pseudo passe uniquement par le serveur depuis la 1.1.4
- Une demande de confirmation de réception dit au propriétaire qui lui a offert le wish, même sur une liste où il ne voit pas les réservations. L'app le rappelle avant l'envoi

### Technique

- Taux de change rafraîchis chaque jour côté serveur
- Le CD renvoie le build sur la piste interne de Play sans l'envoyer en examen quand Google refuse l'envoi automatique

## [1.1.5] - 2026-11-28

### Corrections de bugs

- **Android** : l'app ne demande plus l'accès à toutes les photos du téléphone. Les photos se choisissent dans le sélecteur du système, comme l'exige Google Play, qui avait refusé la 1.1.4 pour cette raison

## [1.1.4] - 2026-11-26

La 1.1.3 n'a pas été publiée dans les stores : ses changements sortent avec cette version.

### Corrections de bugs

- Pendant l'inscription, revenir en arrière sur l'étape du pseudo ne mène plus à l'accueil avec un compte incomplet, où créer une wishlist ou ajouter un ami échouait. L'étape du pseudo est obligatoire avant d'accéder à l'app

## [1.1.3] - 2026-11-25

### Nouvelles fonctionnalités

- **Rapports de plantage** : une section « Confidentialité » dans les Paramètres permet de couper l'envoi des rapports de plantage (activé par défaut)
- Quand l'app est en anglais, les liens « Conditions d'utilisation » et « Politique de confidentialité » des Paramètres ouvrent les pages en anglais sur wishy-app.fr
- **Plus fluide** : les onglets Accueil, Amis et Réservés restent chargés d'un passage à l'autre, le wish voisin est préparé avant le swipe, et le motif de vagues des cartes se dessine plus vite
- **iPhone** : l'accueil, les Paramètres et les onglets d'une wishlist rebondissent en fin de défilement, comme les autres apps

### Corrections de bugs

- Un produit Amazon partagé dans Wishy s'enregistre de nouveau : le lien est réduit à l'adresse du produit, les paramètres de suivi (`utm_*`, `fbclid`…) sont retirés de tous les liens, et un lien peut faire jusqu'à 2048 caractères (500 auparavant). Un lien encore trop long a son propre message
- L'étape du pseudo ne bloque plus quand le profil existe déjà (réseau instable, compte créé sur un autre appareil) : le pseudo saisi est enregistré et l'inscription continue
- Changer de photo de profil n'affiche plus d'erreur quand l'ancienne photo n'a pas pu être supprimée
- Plus de fine ligne de couleur le long du bord droit des cartes de wishlist pendant le défilement
- **iPhone** : l'App Store indique le français parmi les langues de l'app, et les demandes d'accès à l'appareil photo et aux photos s'affichent en français
- L'accueil a le même espace en bas que les onglets Amis et Réservés

### Sécurité et confidentialité

- **Connexion par pseudo** : elle passe par une fonction du serveur qui ne renvoie que la session, sans exposer d'autres données du compte
- Les journaux de connexion sont effacés après 90 jours, et la session d'un appareil inactif depuis 13 mois est supprimée
- L'avis d'un wish réservé que son propriétaire a supprimé est effacé la nuit qui suit sa fermeture, ou un an après s'il n'a jamais été fermé
- **Photos de profil** : après un changement de photo, les anciennes sont supprimées du serveur, et supprimer son compte efface toutes ses photos de profil, pas seulement l'actuelle
- L'annulation d'une réservation ou d'un wish reçu n'est plus diffusée en temps réel aux autres utilisateurs
- **Aperçu des liens** : le service de secours ne reçoit plus que l'adresse sans ses paramètres, et les journaux du serveur ne gardent plus l'adresse complète d'un lien en erreur

### Technique

- Les fichiers qu'une suppression de compte n'a pas pu effacer sont journalisés
- La connexion Google impossible faute de compte sur le téléphone Android remonte dans Sentry en avertissement, avec un tag pour suivre son volume
- Le déploiement Supabase sur dev retente la vérification de dérive et ignore les déploiements dépassés

## [1.1.2] - 2026-11-13

### Nouvelles fonctionnalités

- **Favori depuis le détail d'un wish** : le propriétaire touche le cœur pour ajouter ou retirer le wish de ses favoris. Chez un ami, le cœur vide n'apparaît plus, seul un favori affiche son cœur

### Corrections de bugs

- Modifier l'image d'un wish n'affiche plus d'erreur générique. L'ancienne image n'est supprimée qu'une fois le wish enregistré
- Supprimer une wishlist supprime aussi les images de ses wishs
- Un double tap rapide sur le cœur d'une carte de wish n'est plus perdu : le cœur change tout de suite et ignore les taps pendant l'enregistrement
- Les listes gardent leur position de défilement après l'animation d'arrivée
- **Ajout d'ami** : les résultats restent affichés pendant que la recherche se met à jour, et fermer la fenêtre pendant une recherche ne provoque plus d'erreur
- **Connexion Google** : quand elle n'aboutit pas sur Android, un message court invite à ajouter un compte Google au téléphone ou à utiliser son email, au lieu d'une erreur générique. Le message « besoin de Safari » sur iPhone est raccourci lui aussi

### Technique

- Les erreurs inattendues montrées à l'utilisateur remontent dans Sentry
- La prod Supabase peut être migrée sans release, par le workflow `supabase-prod.yml`

## [1.1.1] - 2026-10-30

### Nouvelles fonctionnalités

- **Ton année Wishy** arrive après Noël : la carte s'affiche du 26 décembre au 15 janvier, avec le récap de l'année qui se termine, cadeaux de Noël compris. L'écran et l'image à partager disent « En 2026, j'étais » plutôt que « Cette année, j'étais »

### À savoir

- La 1.1.0 n'affiche plus la carte « Ton année Wishy » : il faut la 1.1.1 pour voir son récap

### CI/CD

- Le build Android de la CD utilise Java 17, l'image Ubuntu de GitHub étant passée à Java 25

## [1.1.0] - 2026-10-30

### Nouvelles fonctionnalités

- **Nouvel accueil** : en haut, ta photo et ton pseudo, avec « Modifier le profil » ; en dessous, le nombre de wishs reçus et la date du dernier, qui mène à « Mes wishs complétés ». Sans wishlist, l'accueil garde l'en-tête au-dessus d'un bloc « Pas encore de wishlist »
- **Page « Modifier le profil »** : photo, pseudo et anniversaire quittent les Réglages pour leur propre page, qui précise que le pseudo et la photo sont visibles par tous
- **Cartes du moment** sur l'accueil, en pile : glisser à gauche pour masquer une carte, à droite pour la revoir le lendemain. La carte penche sous le doigt et se teinte en orange (masquer) ou en gris (plus tard), les cartes suivantes se devinent derrière, et « Annuler » la fait revenir du côté par lequel elle est partie. Selon le moment :
  - l'anniversaire d'un ami qui approche, puis le jour J ;
  - Noël qui approche, avec ta liste de Noël, puis « C'est le grand jour » le 25 décembre ;
  - après Noël ou ton anniversaire, « Cocher ce que j'ai reçu » ouvre la bonne liste, avec la date de la fête déjà proposée ;
  - un rappel pour les cadeaux que tu as réservés avant la fête ;
  - un wish que tu avais réservé et que son propriétaire a retiré ;
  - une demande d'ami acceptée ;
  - une liste sans activité depuis 3 mois (« Liste à l'abandon »), la plus ancienne d'abord ; une fois l'une d'elles passée, aucune autre n'arrive avant le lendemain ;
  - les premiers pas pour un nouveau compte
- **Ton année Wishy** : en décembre, une carte ouvre le récap de ton année (wishs reçus et offerts, le plus attendu…), avec ton profil de l'année, du Père Noël discret au roi du dernier moment, et une image à partager
- **Date de réception d'un wish** : en complétant un wish, l'app demande le jour où il a été reçu. La date se modifie ensuite depuis « Wishs complétés », dont chaque carte a un menu ⋮ (modifier la date, modifier la quantité, retirer des complétés)

### Corrections de bugs

- **iPad** : le partage d'une wishlist fonctionne (il affichait une erreur)
- En sélection, l'action de complétion s'appelle « Compléter » au lieu de « Valider »
- Le bouton des messages en bas de l'écran (« Annuler », « Voir »…) est en gris foncé, bien lisible quelle que soit la couleur de la wishlist
- « Continuer avec Google » explique que la connexion a besoin de Safari quand il est bloqué sur l'iPhone, au lieu d'une erreur générique
- Une erreur passagère du serveur pendant la vérification de la version est réessayée au lieu d'être remontée
- **Android** : dans « Wishs complétés » et le choix de la wishlist à l'ajout d'un wish, le dernier élément de la liste n'est plus caché par la barre de navigation

## [1.0.0] - 2026-10-28

### À savoir

- **Première version publique** : cette version part d'abord aux testeurs, puis sur l'App Store et le Google Play Store

### Nouvelles fonctionnalités

- **Connexion avec Google et Apple** : « Continuer avec Google » (iPhone et Android) et « Continuer avec Apple » (iPhone) à côté de l'email et du mot de passe. Un nouveau compte passe par le choix du pseudo, comme après une inscription par email ; avec l'adresse d'un compte Wishy existant, on retrouve ce compte. Supprimer un compte Apple révoque aussi l'autorisation donnée à Wishy chez Apple
- **Écran de connexion revu** : logo de l'app, boutons Apple et Google, liens « Mot de passe oublié ? » et « Vous avez déjà un compte ? » toujours visibles en bas de l'écran, y compris sur les petits téléphones ; à l'inscription, les critères du mot de passe s'affichent au moment de le saisir
- **Anniversaires** : chacun peut indiquer son anniversaire (jour et mois, sans l'année) dans les Réglages ou à l'inscription, à une étape facultative après le pseudo. Seuls les amis le voient : un badge dans la liste d'amis quand il approche (30 jours), et la date sur la fiche de l'ami
- **Inscription illustrée** : les étapes du pseudo et de l'anniversaire ont leur illustration
- **Réservations en deux onglets** : « À offrir » et « Offerts ». Un cadeau que l'ami a marqué comme reçu passe dans « Offerts » et ne compte plus dans les cadeaux à acheter
- **Souhaits reçus d'un ami en carrousel** sur sa fiche, avec « Tout voir » : ses wishlists restent visibles sans faire défiler
- **Sélection de plusieurs souhaits** : une carte affiche le nombre de souhaits sélectionnés, avec « Tout sélectionner » et un bouton pour quitter la sélection ; les actions (valider, déplacer, supprimer) ne cachent plus la liste
- **Paramètres d'une wishlist sur leur propre page** : un seul bouton « Enregistrer », et plus de modification perdue en fermant
- **Erreurs de chargement illustrées** : une illustration pour les problèmes de réseau, une autre pour les autres erreurs

### Corrections de bugs

- L'app ne plante plus en revenant au premier plan juste après l'avoir quittée, et les écrans se mettent à jour à ce retour
- À la déconnexion, plus d'écran d'erreur affiché un court instant
- **Android** : la barre de navigation n'est plus collée à la barre système sur certains téléphones (Android 10 à 14, navigation à 3 boutons)
- Dans une wishlist, un souhait déjà reçu ne reste plus dans l'onglet « Réservés »
- Écran des réservations : « 0 offert » et « 0 à offrir » au lieu de « 1 » quand l'onglet est vide
- Les liens « Conditions d'utilisation » et « Politique de confidentialité » des Réglages ouvrent les pages à jour sur wishy-app.fr
- Les écrans vides et les erreurs en pleine page ont une marge sur les côtés
- Fiche d'un ami : plus de bande vide en bas de l'écran
- Barre de navigation : plus d'ondulation au toucher des onglets

## [0.3.1] - 2026-10-22

### Corrections de bugs

- **Remontée des plantages** : les plantages et erreurs arrivent maintenant dans Sentry (la 0.3.0 les envoyait vers un projet qui n'existe plus)
- **Android** : le build de release ne casse plus sur les classes OkHttp optionnelles du recadrage d'images (déjà inclus dans la 0.3.0 publiée sur Google Play)

## [0.3.0] - 2026-10-22

### À savoir

- **Mise à jour nécessaire** : une fois la 0.3.0 publiée, la connexion par pseudo et la recherche d'amis ne fonctionnent plus avec la version 0.2.4. Mettre à jour l'app

### Nouvelles fonctionnalités

- **Partager vers Wishy** : Un lien ou une image partagé depuis une autre app (Safari, Amazon, Photos…) ouvre la création d'un souhait, préremplie avec le nom, le lien et l'image ; avec plusieurs wishlists, on choisit d'abord la wishlist. Coller un lien dans le formulaire va aussi chercher son titre et son image
- **Recadrage des images** de souhait
- **Souhaits reçus** : Le propriétaire marque un souhait comme reçu, la quantité restante à offrir en tient compte et les souhaits reçus ont leur écran (Réglages). Supprimer une wishlist qui contient des souhaits reçus conserve ces souhaits
- **Liens de partage en https** : Une wishlist se partage avec un lien `https://wishy-app.fr/w/<id>`, cliquable dans les messageries, qui ouvre la wishlist dans l'app si elle est installée, sinon une page qui propose d'ouvrir l'app ou de découvrir Wishy
- **Erreurs de chargement expliquées** : Les écrans qui ne chargent pas affichent la cause (réseau, serveur), un bouton « Réessayer » et un bouton retour, au lieu d'une liste vide ou d'un chargement sans fin
- **Nouvelles illustrations**, une par état vide
- **Noms de souhait plus longs** : jusqu'à 80 caractères (50 auparavant), avec un compteur qui apparaît à l'approche de la limite
- **Recherche d'amis** par pseudo (2 caractères au moins, pseudo exact en premier) ou par email complet ; la recherche par morceau d'email n'existe plus
- **Mises à jour signalées** : quand une version plus récente est recommandée, une popup le propose à l'ouverture ; quand la version installée n'est plus prise en charge, un écran demande de mettre à jour avant de continuer
- **Remontée des plantages** (Sentry) dans les builds de release

### Sécurité

- Accès aux données restreints côté serveur : wishlists privées, réservations, souhaits reçus, profils et amitiés ne sont lisibles ou modifiables que par les personnes concernées, et seul le propriétaire d'une image peut la modifier ou la supprimer
- Les adresses email ne sont plus exposées dans les profils ni dans la recherche d'amis, et un utilisateur déconnecté ne peut plus que se connecter
- Le serveur refuse une réservation au-delà de la quantité restante (souhaits reçus compris, même en cas de réservations simultanées) ou dans une wishlist archivée, et la quantité d'un souhait ne peut plus descendre sous le total réservé
- Le service d'aperçu des liens n'accepte plus que les utilisateurs connectés et les adresses publiques

### Corrections de bugs

- Une erreur réseau à la connexion n'est plus présentée comme un mauvais mot de passe
- Les mots de passe sont envoyés tels que saisis sur tous les écrans d'authentification
- Les données affichées restent cohérentes pendant les rechargements temps réel (plus de souhait supprimé qui réapparaît, plus de liste d'amis qui reste en chargement sur un second écran)
- Après une déconnexion puis une connexion avec un autre compte, plus aucune donnée du compte précédent (wishlists, réservations, amis, avatar) n'est affichée
- Une erreur n'affiche plus une série de messages à la suite (ajout d'ami, changement de pseudo)
- Le bouton d'ouverture du lien d'un souhait n'apparaît que si le lien est valide
- Les erreurs des actions sur les wishlists et les amitiés sont affichées
- Fond prolongé sous la barre système en bas de la fiche d'un souhait et de la wishlist
- Les mots longs d'un titre de wishlist ne sont plus coupés

### Performances

- Images réseau décodées une seule fois
- L'écran d'une wishlist ne se reconstruit que sur ce qu'il affiche
- Index sur les clés étrangères utilisées par les requêtes et les policies, canaux temps réel filtrés par utilisateur

### CI/CD

- Migrations Supabase versionnées, validées et rejouées en CI, déployées sur dev au merge et sur prod au tag ; Edge Functions déployées de la même façon
- La CD vérifie l'analyse, les tests et la version du tag avant de déployer
- Version de Flutter figée depuis `pubspec.yaml` dans tous les workflows
- Fichiers d'environnement chiffrés (transcrypt)

## [0.2.4] - 2026-09-12

### CI/CD

- Version de Flutter (3.41.4) réellement figée dans la CI et la CD

## [0.2.3] - 2026-05-17

### Nouvelles fonctionnalités

- **Partage de wishlist** : Bouton de partage d'une wishlist (wishlists publiques) par lien profond, avec redirection vers la wishlist après connexion
- **Tri des amis en commun** : Les amis en commun sont triés par pseudo

### CI/CD

- Mise à jour automatique des golden files dans la CI
- Build iOS avec le SDK iOS 26 (runner macOS 26)
- Tentative de mise à jour de Flutter en 3.41.4, non effective (voir 0.2.4), et mise à jour du plugin Gradle Android (8.9.1)

### Corrections de bugs

- Messages d'erreur plus précis (par exemple lorsqu'un texte saisi est trop long)
- Le bouton retour du système quitte désormais le mode sélection au lieu de fermer la wishlist

## [0.2.2] - 2026-02-09

### Nouvelles fonctionnalités

- **Déplacement de souhaits** : Possibilité de déplacer des souhaits entre wishlists avec tri alphabétique et présélection de la wishlist récente
- **Avatars sur les cartes de souhaits** : Affichage des avatars des utilisateurs ayant réservé un souhait
- **Badge de notifications** : Indicateur visuel pour les demandes d'amis en attente sur la barre de navigation
- **Tri alphabétique des amis**

### CI/CD

- Mise en place de l'intégration continue (CI) GitHub Actions
- Mise en place du déploiement continu (CD) vers Google Play et TestFlight
- Ajout de golden tests pour tous les écrans

### Corrections de bugs

- Gestion améliorée du SafeArea et du padding bottom sur iOS
- Correction du padding dans FriendDetailsScreen
- Tri des souhaits réservés par favoris puis alphabétiquement
- Suppression du snackbar de confirmation à la création de souhait
- Amélioration du padding sur les titres des cartes de souhaits