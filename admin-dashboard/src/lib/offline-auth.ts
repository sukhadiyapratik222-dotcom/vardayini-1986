import { createHmac, timingSafeEqual } from "node:crypto";

export const OFFLINE_ADMIN_SESSION_PREFIX = "vsm_offline_v1";

const SESSION_TTL_MS = 7 * 24 * 60 * 60 * 1000;
const MIN_SECRET_LENGTH = 32;

export interface OfflineAdminUser {
  id: number;
  name: string;
  email: string;
  phone?: string;
  role: "admin" | "super_admin";
  status: "active";
  accessType: string;
  permissions: string[];
}

export interface OfflineAdminSession {
  user: OfflineAdminUser;
  expiresAt: number;
}

type Environment = Readonly<Record<string, string | undefined>>;

export function getConfiguredOfflineAdmin(
  email: unknown,
  password: unknown,
  env: Environment = process.env
): OfflineAdminUser | null {
  if (typeof email !== "string" || typeof password !== "string") return null;

  const cleanEmail = email.trim().toLowerCase();
  const accounts = [
    {
      email: env.OFFLINE_SUPER_ADMIN_EMAIL,
      password: env.OFFLINE_SUPER_ADMIN_PASSWORD,
      role: "super_admin" as const,
      id: 1,
      name: "Offline Super Admin",
    },
    {
      email: env.OFFLINE_ADMIN_EMAIL,
      password: env.OFFLINE_ADMIN_PASSWORD,
      role: "admin" as const,
      id: 35,
      name: "Offline Admin",
    },
  ];

  for (const account of accounts) {
    const configuredEmail = account.email?.trim().toLowerCase();
    if (!configuredEmail || !account.password?.trim() || cleanEmail !== configuredEmail) continue;

    const providedPassword = Buffer.from(password);
    const configuredPassword = Buffer.from(account.password);
    if (
      providedPassword.length !== configuredPassword.length ||
      !timingSafeEqual(providedPassword, configuredPassword)
    ) {
      continue;
    }

    return {
      id: account.id,
      name: account.name,
      email: configuredEmail,
      role: account.role,
      status: "active",
      accessType: "full",
      permissions: ["*"],
    };
  }

  return null;
}

export function getOfflineAdminSessionSecret(env: Environment = process.env): string | null {
  const secret = env.OFFLINE_ADMIN_SESSION_SECRET?.trim();
  return secret && secret.length >= MIN_SECRET_LENGTH ? secret : null;
}

export function createOfflineAdminSession(
  user: OfflineAdminUser,
  secret: string
): string {
  const signingSecret = secret.trim();
  if (signingSecret.length < MIN_SECRET_LENGTH) {
    throw new Error("OFFLINE_ADMIN_SESSION_SECRET must be at least 32 characters");
  }

  const payload = Buffer.from(
    JSON.stringify({ user, expiresAt: Date.now() + SESSION_TTL_MS })
  ).toString("base64url");
  const signature = createHmac("sha256", signingSecret).update(payload).digest("base64url");
  return `${OFFLINE_ADMIN_SESSION_PREFIX}.${payload}.${signature}`;
}

export function verifyOfflineAdminSession(
  token: string,
  secret: string | undefined
): OfflineAdminSession | null {
  const signingSecret = secret?.trim();
  if (!signingSecret || signingSecret.length < MIN_SECRET_LENGTH || token.length > 8192) {
    return null;
  }

  const [prefix, payload, signature, extra] = token.split(".");
  if (prefix !== OFFLINE_ADMIN_SESSION_PREFIX || !payload || !signature || extra) {
    return null;
  }

  const expected = createHmac("sha256", signingSecret).update(payload).digest();
  const provided = Buffer.from(signature, "base64url");
  if (provided.length !== expected.length || !timingSafeEqual(provided, expected)) {
    return null;
  }

  try {
    const session = JSON.parse(Buffer.from(payload, "base64url").toString("utf8")) as OfflineAdminSession;
    const user = session?.user;
    if (
      !user ||
      !Number.isInteger(user.id) ||
      user.id <= 0 ||
      typeof user.name !== "string" ||
      typeof user.email !== "string" ||
      (user.phone !== undefined && typeof user.phone !== "string") ||
      (user.role !== "admin" && user.role !== "super_admin") ||
      user.status !== "active" ||
      typeof user.accessType !== "string" ||
      !Array.isArray(user.permissions) ||
      !user.permissions.every((permission) => typeof permission === "string") ||
      !Number.isFinite(session.expiresAt) ||
      session.expiresAt <= Date.now()
    ) {
      return null;
    }
    return session;
  } catch {
    return null;
  }
}
