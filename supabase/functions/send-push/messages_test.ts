import { assert, assertEquals } from "jsr:@std/assert@1";
import {
  channelFor,
  type NotificationType,
  notificationTypes,
  renderNotification,
  routeFor,
} from "./messages.ts";

const sample: Record<string, unknown> = {
  actor_id: "a1",
  actor_pseudo: "Léa",
  friend_id: "f1",
  friend_pseudo: "Tom",
  owner_pseudo: "Sam",
  booker_pseudo: "Ana",
  wish_id: "w1",
  wishlist_id: "l1",
  wish_name: "Lego",
  wishlist_name: "Noël",
  count: 1,
  has_wishlist: true,
};

Deno.test("collab_wishes_added names the wish for one, counts for several", () => {
  const one = { ...sample, count: 1 };
  const many = { ...sample, count: 4 };
  assertEquals(renderNotification("collab_wishes_added", one, "fr").body, "Léa a ajouté Lego à Noël");
  assertEquals(
    renderNotification("collab_wishes_added", many, "fr").body,
    "Léa a ajouté 4 wishs à Noël",
  );
});

for (const type of ["own_birthday_reminder", "christmas_reminder"] as const) {
  Deno.test(`${type} depends on has_wishlist`, () => {
    const without = renderNotification(type, { has_wishlist: false }, "fr").body;
    const withList = renderNotification(type, { has_wishlist: true }, "fr").body;
    assert(without.includes("crée ta liste"), without);
    assert(withList.includes("tes wishlists sont à jour ?"), withList);
  });
}

Deno.test("unknown locale falls back to en", () => {
  assertEquals(
    renderNotification("friend_request", sample, "de"),
    renderNotification("friend_request", sample, "en"),
  );
  assertEquals(
    renderNotification("friend_request", sample, ""),
    renderNotification("friend_request", sample, "en"),
  );
});

Deno.test("a regional locale uses its language", () => {
  assertEquals(
    renderNotification("friend_request", sample, "fr-FR"),
    renderNotification("friend_request", sample, "fr"),
  );
});

Deno.test("an empty pseudo reads as someone", () => {
  const data = { ...sample, actor_pseudo: "", owner_pseudo: "", booker_pseudo: "", friend_pseudo: "" };
  assert(renderNotification("friend_request", data, "fr").body.includes("Quelqu'un"));
  assert(renderNotification("friend_request", data, "en").body.includes("Someone"));
  assert(!renderNotification("collab_wishes_added", data, "fr").body.startsWith(" "));
  for (const type of notificationTypes) {
    for (const locale of ["fr", "en", "hy"]) {
      const { title, body } = renderNotification(type, data, locale);
      assert(!/\s{2}|undefined|\{|\}/.test(`${title} ${body}`), `${type} ${locale}: ${body}`);
    }
  }
});

Deno.test("twelve types, each rendered in fr, en and hy", () => {
  assertEquals(notificationTypes.length, 12);
  for (const type of notificationTypes) {
    for (const locale of ["fr", "en", "hy"]) {
      const { title, body } = renderNotification(type, sample, locale);
      assert(title.length > 0, `${type} ${locale} title`);
      assert(body.length > 0, `${type} ${locale} body`);
      assert(!/undefined|\{|\}/.test(`${title} ${body}`), `${type} ${locale}`);
    }
  }
});

Deno.test("channelFor", () => {
  const expected: Record<NotificationType, string> = {
    friend_request: "friends",
    friend_accepted: "friends",
    friend_birthday: "friend_birthdays",
    booked_wish_updated: "bookings",
    booked_wish_removed: "bookings",
    receipt_confirmed: "bookings",
    collab_invited: "shared_lists",
    collab_invitation_accepted: "shared_lists",
    collab_wishes_added: "shared_lists",
    receipt_requested: "receipt_requests",
    own_birthday_reminder: "reminders",
    christmas_reminder: "reminders",
  };
  for (const type of notificationTypes) assertEquals(channelFor(type), expected[type], type);
});

Deno.test("routeFor", () => {
  const expected: Record<NotificationType, string> = {
    friend_request: "/?tab=1",
    friend_accepted: "/friend/a1",
    friend_birthday: "/friend/f1",
    booked_wish_updated: "/wishlist/l1/wish/w1",
    receipt_requested: "/wishlist/l1/wish/w1",
    receipt_confirmed: "/wishlist/l1/wish/w1",
    booked_wish_removed: "/?tab=2",
    collab_invited: "/",
    own_birthday_reminder: "/",
    christmas_reminder: "/",
    collab_invitation_accepted: "/wishlist/l1",
    collab_wishes_added: "/wishlist/l1",
  };
  for (const type of notificationTypes) assertEquals(routeFor(type, sample), expected[type], type);
});
