/** The limits of accounts and Kingdoms (data/server_rules.tres, same defaults). */
export interface ServerRules {
  max_owned_kingdoms: number;
  max_members: number;
  name_max: number;
  access_days: number;
  access_uses: number;
  invite_days: number;
  invite_uses: number;
  max_open_invites: number;
  /** Days a Kingdom's friend link lasts after it was last shown (it is renewed each time a member opens it). */
  friend_link_days: number;
  /** Guest accounts one address may make in a day through friend links. */
  guests_per_address: number;
  invites_per_day: number;
  feedback_max: number;
  feedback_text_max: number;
  feedback_where_max: number;
  feedback_per_account: number;
  session_days: number;
  slot_idle_minutes: number;
  password_min: number;
  email_max: number;
  password_rounds: number;
  login_tries: number;
  login_lock_seconds: number;
  address_tries: number;
  address_lock_seconds: number;
  reset_minutes: number;
  reset_resend_seconds: number;
  web_url: string;
  confirm_hours: number;
  vault_check: boolean;
  courtyard_sim: boolean;
  run_max_bytes: number;
}

export const DEFAULT_RULES: ServerRules = {
  max_owned_kingdoms: 5,
  max_members: 50,
  name_max: 24,
  access_days: 14,
  access_uses: 1,
  invite_days: 7,
  invite_uses: 1,
  max_open_invites: 20,
  friend_link_days: 30,
  guests_per_address: 10,
  invites_per_day: 20,
  feedback_max: 200,
  feedback_text_max: 400,
  feedback_where_max: 120,
  feedback_per_account: 30,
  session_days: 90,
  slot_idle_minutes: 30,
  password_min: 8,
  email_max: 120,
  password_rounds: 20000,
  login_tries: 5,
  login_lock_seconds: 600,
  address_tries: 20,
  address_lock_seconds: 600,
  reset_minutes: 30,
  reset_resend_seconds: 120,
  web_url: "https://play.kingdomfighters.dev/",
  confirm_hours: 72,
  vault_check: false,
  courtyard_sim: false,
  run_max_bytes: 400000,
};
