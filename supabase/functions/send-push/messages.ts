export type Locale = 'fr' | 'en' | 'hy';

export const notificationTypes = [
  'friend_request',
  'friend_accepted',
  'friend_birthday',
  'booked_wish_updated',
  'booked_wish_removed',
  'collab_invited',
  'collab_invitation_accepted',
  'collab_wishes_added',
  'receipt_requested',
  'receipt_confirmed',
  'own_birthday_reminder',
  'christmas_reminder',
] as const;

export type NotificationType = typeof notificationTypes[number];

export type Channel =
  | 'friends'
  | 'friend_birthdays'
  | 'bookings'
  | 'shared_lists'
  | 'receipt_requests'
  | 'reminders';

type Data = Record<string, unknown>;

/** A string field of data, trimmed; '' when absent or not a string. */
function str(data: Data, key: string): string {
  const value = data[key];
  return typeof value === 'string' ? value.trim() : '';
}

/** An id of data: a string (uuid) or a JSON number (bigint); '' when absent or anything else. */
function id(data: Data, key: string): string {
  const value = data[key];
  if (typeof value === 'string') return value.trim();
  if (typeof value === 'number' && Number.isFinite(value)) return String(value);
  return '';
}

interface Words {
  someone: string;
  aWish: string;
  aWishlist: string;
  /** Wraps a name the user wrote. */
  quote: (name: string) => string;
}

interface Templates {
  words: Words;
  render: (type: NotificationType, v: Vars) => { title: string; body: string };
}

/** The values of data a text can use, with fallbacks already applied. */
interface Vars {
  actor: string;
  friend: string;
  owner: string;
  booker: string;
  wish: string;
  wishlist: string;
  count: number;
  hasWishlist: boolean;
}

const fr: Templates = {
  words: { someone: "Quelqu'un", aWish: 'un wish', aWishlist: 'une wishlist', quote: (n) => `« ${n} »` },
  render: (type, v) => {
    const q = fr.words.quote;
    switch (type) {
      case 'friend_request':
        return { title: "Demande d'ami", body: `${v.actor} veut devenir ton ami` };
      case 'friend_accepted':
        return { title: 'Nouvel ami', body: `${v.actor} a accepté ta demande d'ami` };
      case 'friend_birthday':
        return {
          title: 'Anniversaire en vue',
          body: `L'anniversaire de ${v.friend} est dans 7 jours, jette un œil à ses wishs`,
        };
      case 'booked_wish_updated':
        return { title: 'Wish modifié', body: `${v.actor} a modifié ${q(v.wish)}, que tu as réservé` };
      case 'booked_wish_removed':
        return {
          title: 'Wish supprimé',
          body: `${v.owner} a supprimé ${q(v.wish)} de ${q(v.wishlist)}, que tu avais réservé`,
        };
      case 'collab_invited':
        return { title: 'Invitation', body: `${v.actor} t'invite à rejoindre ${q(v.wishlist)}` };
      case 'collab_invitation_accepted':
        return { title: 'Invitation acceptée', body: `${v.actor} a rejoint ${q(v.wishlist)}` };
      case 'collab_wishes_added':
        return {
          title: v.count > 1 ? 'Nouveaux wishs' : 'Nouveau wish',
          body: `${v.actor} a ajouté ${v.count > 1 ? `${v.count} wishs` : q(v.wish)} à ${q(v.wishlist)}`,
        };
      case 'receipt_requested':
        return { title: 'Bien reçu ?', body: `${v.booker} demande si tu as reçu ${q(v.wish)}` };
      case 'receipt_confirmed':
        return { title: 'Cadeau reçu', body: `${v.owner} confirme avoir reçu ${q(v.wish)}` };
      case 'own_birthday_reminder':
        return {
          title: 'Ton anniversaire approche',
          body: v.hasWishlist
            ? "C'est dans 30 jours : tes wishlists sont à jour ?"
            : "C'est dans 30 jours : crée ta liste pour que tes amis sachent quoi t'offrir",
        };
      case 'christmas_reminder':
        return {
          title: 'Noël approche',
          body: v.hasWishlist
            ? 'Les fêtes arrivent : tes wishlists sont à jour ?'
            : "Les fêtes arrivent : crée ta liste pour que tes proches sachent quoi t'offrir",
        };
    }
  },
};

const en: Templates = {
  words: { someone: 'Someone', aWish: 'a wish', aWishlist: 'a wishlist', quote: (n) => `“${n}”` },
  render: (type, v) => {
    const q = en.words.quote;
    switch (type) {
      case 'friend_request':
        return { title: 'Friend request', body: `${v.actor} wants to be your friend` };
      case 'friend_accepted':
        return { title: 'New friend', body: `${v.actor} accepted your friend request` };
      case 'friend_birthday':
        return {
          title: 'Birthday coming up',
          body: `${v.friend}'s birthday is in 7 days, have a look at their wishes`,
        };
      case 'booked_wish_updated':
        return { title: 'Wish updated', body: `${v.actor} updated ${q(v.wish)}, which you booked` };
      case 'booked_wish_removed':
        return {
          title: 'Wish removed',
          body: `${v.owner} removed ${q(v.wish)} from ${q(v.wishlist)}, which you had booked`,
        };
      case 'collab_invited':
        return { title: 'Invitation', body: `${v.actor} invites you to join ${q(v.wishlist)}` };
      case 'collab_invitation_accepted':
        return { title: 'Invitation accepted', body: `${v.actor} joined ${q(v.wishlist)}` };
      case 'collab_wishes_added':
        return {
          title: v.count > 1 ? 'New wishes' : 'New wish',
          body: `${v.actor} added ${v.count > 1 ? `${v.count} wishes` : q(v.wish)} to ${q(v.wishlist)}`,
        };
      case 'receipt_requested':
        return { title: 'Got it?', body: `${v.booker} asks if you received ${q(v.wish)}` };
      case 'receipt_confirmed':
        return { title: 'Gift received', body: `${v.owner} confirms receiving ${q(v.wish)}` };
      case 'own_birthday_reminder':
        return {
          title: 'Your birthday is coming up',
          body: v.hasWishlist
            ? "It's in 30 days: are your wishlists up to date?"
            : "It's in 30 days: create your list so your friends know what to get you",
        };
      case 'christmas_reminder':
        return {
          title: 'Christmas is coming',
          body: v.hasWishlist
            ? 'Are your wishlists up to date?'
            : 'Create your list so your loved ones know what to get you',
        };
    }
  },
};

const hy: Templates = {
  words: { someone: 'Ինչ-որ մեկը', aWish: 'ցանկություն', aWishlist: 'ցուցակ', quote: (n) => `«${n}»` },
  render: (type, v) => {
    const q = hy.words.quote;
    switch (type) {
      case 'friend_request':
        return { title: 'Ընկերության հարցում', body: `${v.actor}-ը ուզում է քո ընկերը դառնալ` };
      case 'friend_accepted':
        return { title: 'Նոր ընկեր', body: `${v.actor}-ը ընդունեց քո ընկերության հարցումը` };
      case 'friend_birthday':
        return {
          title: 'Ծննդյան օրը մոտենում է',
          body: `${v.friend}-ի ծննդյան օրը 7 օրից է, նայիր նրա ցանկություններին`,
        };
      case 'booked_wish_updated':
        return { title: 'Ցանկությունը փոխվեց', body: `${v.actor}-ը փոխեց ${q(v.wish)}-ը, որ դու ամրագրել էիր` };
      case 'booked_wish_removed':
        return {
          title: 'Ցանկությունը ջնջվեց',
          body: `${v.owner}-ը ${q(v.wishlist)} ցուցակից ջնջեց ${q(v.wish)}-ը, որ դու ամրագրել էիր`,
        };
      case 'collab_invited':
        return { title: 'Հրավեր', body: `${v.actor}-ը քեզ հրավիրում է միանալու ${q(v.wishlist)} ցուցակին` };
      case 'collab_invitation_accepted':
        return { title: 'Հրավերն ընդունվեց', body: `${v.actor}-ը միացավ ${q(v.wishlist)} ցուցակին` };
      case 'collab_wishes_added':
        return {
          title: v.count > 1 ? 'Նոր ցանկություններ' : 'Նոր ցանկություն',
          body: `${v.actor}-ը ${q(v.wishlist)} ցուցակում ավելացրեց ${
            v.count > 1 ? `${v.count} ցանկություն` : `${q(v.wish)}-ը`
          }`,
        };
      case 'receipt_requested':
        return { title: 'Ստացա՞ր', body: `${v.booker}-ը հարցնում է՝ ստացե՞լ ես ${q(v.wish)}-ը` };
      case 'receipt_confirmed':
        return { title: 'Նվերը ստացվեց', body: `${v.owner}-ը հաստատում է, որ ստացել է ${q(v.wish)}-ը` };
      case 'own_birthday_reminder':
        return {
          title: 'Քո ծննդյան օրը մոտենում է',
          body: v.hasWishlist
            ? '30 օրից է. ցուցակներդ թարմացվա՞ծ են'
            : '30 օրից է. ստեղծիր քո ցուցակը, որ ընկերներդ իմանան՝ ինչ նվիրել',
        };
      case 'christmas_reminder':
        return {
          title: 'Սուրբ Ծնունդը մոտենում է',
          body: v.hasWishlist
            ? 'Ցուցակներդ թարմացվա՞ծ են'
            : 'Ստեղծիր քո ցուցակը, որ սիրելիներդ իմանան՝ ինչ նվիրել',
        };
    }
  },
};

const templates: Record<Locale, Templates> = { fr, en, hy };

/** 'fr-FR' -> 'fr'; anything unsupported -> 'en'. */
function resolveLocale(locale: string): Locale {
  const language = locale.toLowerCase().split(/[-_]/)[0];
  return language === 'fr' || language === 'hy' ? language : 'en';
}

/** The title and body of a notification, in the locale of the device (en as fallback). */
export function renderNotification(
  type: NotificationType,
  data: Data,
  locale: string,
): { title: string; body: string } {
  const t = templates[resolveLocale(locale)];
  const { someone, aWish, aWishlist } = t.words;
  const count = Number(data.count);
  const vars: Vars = {
    // The *_pseudo keys hold the name the recipient sees, not always the
    // pseudo: claim_notifications puts in the private name of a friend
    // (notification_data_for, 20261213110000_friend_names_in_server_texts).
    actor: str(data, 'actor_pseudo') || someone,
    friend: str(data, 'friend_pseudo') || someone,
    owner: str(data, 'owner_pseudo') || someone,
    booker: str(data, 'booker_pseudo') || someone,
    wish: str(data, 'wish_name') || aWish,
    wishlist: str(data, 'wishlist_name') || aWishlist,
    count: Number.isFinite(count) ? count : 1,
    hasWishlist: data.has_wishlist === true,
  };
  return t.render(type, vars);
}

/** Android channel ids, fixed and shared with the app. */
export function channelFor(type: NotificationType): Channel {
  switch (type) {
    case 'friend_request':
    case 'friend_accepted':
      return 'friends';
    case 'friend_birthday':
      return 'friend_birthdays';
    case 'booked_wish_updated':
    case 'booked_wish_removed':
    case 'receipt_confirmed':
      return 'bookings';
    case 'collab_invited':
    case 'collab_invitation_accepted':
    case 'collab_wishes_added':
      return 'shared_lists';
    case 'receipt_requested':
      return 'receipt_requests';
    case 'own_birthday_reminder':
    case 'christmas_reminder':
      return 'reminders';
  }
}

/**
 * The go_router location opened when the notification is tapped. A missing id
 * falls back to the parent screen, never to a broken path.
 */
export function routeFor(type: NotificationType, data: Data): string {
  const wishlistId = id(data, 'wishlist_id');
  const wishId = id(data, 'wish_id');
  switch (type) {
    case 'friend_request':
      return '/?tab=1';
    case 'friend_accepted':
      return friendRoute(id(data, 'actor_id'));
    case 'friend_birthday':
      return friendRoute(id(data, 'friend_id'));
    case 'booked_wish_updated':
    case 'receipt_requested':
    case 'receipt_confirmed':
      if (!wishlistId) return '/';
      return wishId ? `/wishlist/${wishlistId}/wish/${wishId}` : `/wishlist/${wishlistId}`;
    case 'booked_wish_removed':
      return '/?tab=2';
    case 'collab_invitation_accepted':
    case 'collab_wishes_added':
      return wishlistId ? `/wishlist/${wishlistId}` : '/';
    case 'collab_invited':
    case 'own_birthday_reminder':
    case 'christmas_reminder':
      return '/';
  }
}

function friendRoute(friendId: string): string {
  return friendId ? `/friend/${friendId}` : '/';
}
