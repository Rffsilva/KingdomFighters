export interface Mailer {
  enabled(): boolean;
  send(to: string, subject: string, body: string): Promise<boolean>;
}

export class NoMailer implements Mailer {
  enabled() { return false; }
  async send() { return false; }
}

/** Brevo's transactional mail API (BREVO_API_KEY, MAIL_FROM, MAIL_FROM_NAME). */
export class BrevoMailer implements Mailer {
  constructor(private key: string, private from: string, private fromName = "Kingdom Fighters") {}
  enabled() { return this.key !== "" && this.from !== ""; }
  payload(to: string, subject: string, body: string) {
    return JSON.stringify({ sender: { name: this.fromName, email: this.from }, to: [{ email: to }], subject, textContent: body });
  }
  async send(to: string, subject: string, body: string): Promise<boolean> {
    if (!this.enabled()) return false;
    try {
      const r = await fetch("https://api.brevo.com/v3/smtp/email", {
        method: "POST",
        headers: { accept: "application/json", "content-type": "application/json", "api-key": this.key },
        body: this.payload(to, subject, body),
        signal: AbortSignal.timeout(15000),
      });
      if (!r.ok) console.error(`mail to a player failed: http ${r.status}`);
      return r.ok;
    } catch (e) {
      console.error("mail to a player failed:", (e as Error).message);
      return false;
    }
  }
}
