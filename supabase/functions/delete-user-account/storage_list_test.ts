import { assertEquals } from "https://deno.land/std@0.168.0/testing/asserts.ts";
import { LIST_PAGE_SIZE, type ListableBucket, listFolderFiles } from "./storage_cleanup.ts";

type Entry = { name: string; id: string | null };

/** Bucket factice : list() sert entries par pages, ou échoue à la page failAt. */
function fakeBucket(entries: Entry[], failAt?: { page: number; mode: "error" | "throw" }) {
  const calls: { path: string; limit: number; offset: number }[] = [];
  const bucket: ListableBucket = {
    list(path, { limit, offset }) {
      calls.push({ path, limit, offset });
      if (failAt && failAt.page === calls.length) {
        if (failAt.mode === "throw") return Promise.reject(new Error("network down"));
        return Promise.resolve({ data: null, error: { message: "storage error" } });
      }
      return Promise.resolve({ data: entries.slice(offset, offset + limit), error: null });
    },
  };
  return { bucket, calls };
}

async function captureErrors(fn: () => Promise<void>): Promise<unknown[][]> {
  const logged: unknown[][] = [];
  const original = console.error;
  console.error = (...args: unknown[]) => logged.push(args);
  try {
    await fn();
  } finally {
    console.error = original;
  }
  return logged;
}

const files = (n: number): Entry[] => Array.from({ length: n }, (_, i) => ({ name: `avatar_${i}.webp`, id: `id-${i}` }));

Deno.test("listFolderFiles : chemins complets des fichiers du dossier, sous-dossiers ignorés", async () => {
  const { bucket, calls } = fakeBucket([
    { name: "avatar_1.webp", id: "a" },
    { name: "sub", id: null },
    { name: "avatar_2.webp", id: "b" },
  ]);
  assertEquals(await listFolderFiles(bucket, "avatars", "user-1", "user-1"), [
    "user-1/avatar_1.webp",
    "user-1/avatar_2.webp",
  ]);
  assertEquals(calls, [{ path: "user-1", limit: LIST_PAGE_SIZE, offset: 0 }]);
});

Deno.test("listFolderFiles : lit toutes les pages", async () => {
  const { bucket, calls } = fakeBucket(files(LIST_PAGE_SIZE * 2 + 5));
  const listed = await listFolderFiles(bucket, "avatars", "user-1", "user-1");
  assertEquals(listed?.length, LIST_PAGE_SIZE * 2 + 5);
  assertEquals(calls.map((c) => c.offset), [0, LIST_PAGE_SIZE, LIST_PAGE_SIZE * 2]);
});

Deno.test("listFolderFiles : dossier vide", async () => {
  const { bucket } = fakeBucket([]);
  assertEquals(await listFolderFiles(bucket, "avatars", "user-1", "user-1"), []);
});

Deno.test("listFolderFiles : { error } renvoie null et journalise l'identifiant", async () => {
  const { bucket } = fakeBucket(files(LIST_PAGE_SIZE + 1), { page: 2, mode: "error" });
  let listed: string[] | null = [];
  const logged = await captureErrors(async () => {
    listed = await listFolderFiles(bucket, "avatars", "user-1", "user-1");
  });
  assertEquals(listed, null);
  assertEquals(logged.length, 1);
  assertEquals(logged[0][1], { userId: "user-1", bucket: "avatars", error: "storage error" });
});

Deno.test("listFolderFiles : exception de list() renvoie null", async () => {
  const { bucket } = fakeBucket(files(3), { page: 1, mode: "throw" });
  let listed: string[] | null = [];
  const logged = await captureErrors(async () => {
    listed = await listFolderFiles(bucket, "avatars", "user-1", "user-1");
  });
  assertEquals(listed, null);
  assertEquals(logged[0][1], { userId: "user-1", bucket: "avatars", error: "network down" });
});
