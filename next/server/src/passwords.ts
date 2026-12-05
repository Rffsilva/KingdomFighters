import { createHmac, randomBytes, timingSafeEqual } from "node:crypto";

export interface PasswordRecord {
  salt: string;
  hash: string;
  rounds: number;
}

/**
 * Passwords and recovery keys as the Godot server keeps them: a salted chain of
 * HMAC-SHA256 rounds, so existing accounts still sign in. digest = utf8("kf:" + secret);
 * each round digest = HMAC(key = utf8(salt), digest); the record keeps the hex of the last.
 */
export function chain(secret: string, salt: string, rounds: number): string {
  const key = Buffer.from(salt, "utf8");
  let digest: Buffer = Buffer.from("kf:" + secret, "utf8");
  for (let i = 0; i < Math.max(rounds, 1); i++) {
    digest = createHmac("sha256", key).update(digest).digest();
  }
  return digest.toString("hex");
}

export function make(secret: string, rounds: number): PasswordRecord {
  const salt = randomBytes(16).toString("hex");
  return { salt, hash: chain(secret, salt, rounds), rounds };
}

export function check(secret: string, record: Partial<PasswordRecord> | undefined): boolean {
  if (!record || !record.salt || !record.hash) return false;
  const got = Buffer.from(chain(secret, String(record.salt), Number(record.rounds)));
  const want = Buffer.from(String(record.hash));
  return got.length === want.length && timingSafeEqual(got, want);
}
