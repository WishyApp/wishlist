import { assertEquals } from "https://deno.land/std@0.168.0/testing/asserts.ts";
import { type RemovableBucket, removeFiles } from "./storage_cleanup.ts";

/** Bucket factice : chaque appel à remove() est noté, et fail décide de l'échec d'un lot. */
function fakeBucket(fail: (batch: string[], call: number) => "error" | "throw" | null) {
  const calls: string[][] = [];
  const bucket: RemovableBucket = {
    remove(paths) {
      calls.push(paths);
      const outcome = fail(paths, calls.length);
      if (outcome === "throw") return Promise.reject(new Error("network down"));
      return Promise.resolve({ error: outcome === "error" ? { message: "storage error" } : null });
    },
  };
  return { bucket, calls };
}

/** Capture console.error pendant fn. */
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

const paths = (n: number) => Array.from({ length: n }, (_, i) => `user-1/${i}/image.webp`);

Deno.test("removeFiles : lots de 100, aucun échec, rien journalisé", async () => {
  const { bucket, calls } = fakeBucket(() => null);
  let failed = -1;
  const logged = await captureErrors(async () => {
    failed = await removeFiles(bucket, "wish-images", paths(250), "user-1");
  });
  assertEquals(failed, 0);
  assertEquals(calls.map((c) => c.length), [100, 100, 50]);
  assertEquals(logged.length, 0);
});

Deno.test("removeFiles : { error } renvoyé par remove() compté et journalisé avec l'identifiant", async () => {
  const { bucket } = fakeBucket((_, call) => (call === 2 ? "error" : null));
  let failed = -1;
  const logged = await captureErrors(async () => {
    failed = await removeFiles(bucket, "wish-images", paths(150), "user-1");
  });
  assertEquals(failed, 50);
  assertEquals(logged.length, 1);
  assertEquals(logged[0][1], { userId: "user-1", bucket: "wish-images", files: 50, error: "storage error" });
});

Deno.test("removeFiles : exception de remove() comptée sans interrompre les autres lots", async () => {
  const { bucket, calls } = fakeBucket((_, call) => (call === 1 ? "throw" : null));
  let failed = -1;
  const logged = await captureErrors(async () => {
    failed = await removeFiles(bucket, "avatars", ["user-1/avatar.webp"], "user-1");
  });
  assertEquals(failed, 1);
  assertEquals(calls.length, 1);
  assertEquals(logged[0][1], { userId: "user-1", bucket: "avatars", files: 1, error: "network down" });
});

Deno.test("removeFiles : aucun fichier, aucun appel", async () => {
  const { bucket, calls } = fakeBucket(() => null);
  assertEquals(await removeFiles(bucket, "wish-images", [], "user-1"), 0);
  assertEquals(calls.length, 0);
});
