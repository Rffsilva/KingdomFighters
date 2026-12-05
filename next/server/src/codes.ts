import { randomBytes, randomInt } from "node:crypto";

export const CODE_LETTERS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
export const CODE_LENGTH = 5;

/** A room code: five letters (NetTransport.random_code). */
export function randomCode(): string {
  let out = "";
  for (let i = 0; i < CODE_LENGTH; i++) out += CODE_LETTERS[randomInt(CODE_LETTERS.length)];
  return out;
}

/** Letters a player typed, tidied up: upper case, only valid letters, at most five. */
export function cleanCode(text: string): string {
  let out = "";
  for (const c of text.toUpperCase()) if (CODE_LETTERS.includes(c)) out += c;
  return out.slice(0, CODE_LENGTH);
}

/** `n` letters of the code alphabet from random bytes (bytes % 32, like the Godot server). */
export function randomLetters(n: number): string {
  const bytes = randomBytes(n);
  let out = "";
  for (const b of bytes) out += CODE_LETTERS[b % CODE_LETTERS.length];
  return out;
}

/** A recovery key: 16 letters and digits in groups of four. */
export function newRecoveryKey(): string {
  const raw = randomLetters(16);
  return raw.match(/.{4}/g)!.join("-");
}

/** A Kingdom invite code: 8 letters and digits (stored without the dash). */
export function newInviteCode(): string {
  return randomLetters(8);
}

export function newToken(): string {
  return randomBytes(16).toString("hex");
}

/** Keys and codes are compared in capitals without dashes or spaces. */
export function cleanSecret(text: string): string {
  return text.toUpperCase().replaceAll("-", "").replaceAll(" ", "");
}
