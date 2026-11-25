/** Ce que removeFiles utilise d'un bucket Storage (supabase.storage.from(...)). */
export interface RemovableBucket {
  remove(paths: string[]): Promise<{ error: { message: string } | null }>;
}

/** Limite de Supabase pour un appel à remove(). */
export const REMOVE_BATCH_SIZE = 100;

/**
 * Supprime des fichiers d'un bucket par lots, en parallèle, et renvoie le
 * nombre de fichiers dont la suppression a échoué.
 *
 * remove() ne lève pas d'exception en cas d'échec : il renvoie { error }. Les
 * deux cas sont journalisés avec l'identifiant de l'utilisateur (jamais son
 * email), et ne bloquent rien : la suppression du compte continue même si des
 * fichiers restent.
 */
export async function removeFiles(
  bucket: RemovableBucket,
  bucketName: string,
  paths: string[],
  userId: string,
): Promise<number> {
  const batches: string[][] = [];
  for (let i = 0; i < paths.length; i += REMOVE_BATCH_SIZE) {
    batches.push(paths.slice(i, i + REMOVE_BATCH_SIZE));
  }
  const failed = await Promise.all(batches.map(async (batch) => {
    let message: string | null;
    try {
      message = (await bucket.remove(batch)).error?.message ?? null;
    } catch (error) {
      message = error instanceof Error ? error.message : String(error);
    }
    if (message === null) return 0;
    console.error("Storage files left after account deletion", {
      userId,
      bucket: bucketName,
      files: batch.length,
      error: message,
    });
    return batch.length;
  }));
  return failed.reduce((sum, count) => sum + count, 0);
}
