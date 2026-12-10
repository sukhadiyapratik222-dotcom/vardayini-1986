import { afterEach, describe, expect, it, vi } from "vitest";
import {
  createOfflineAdminSession,
  getConfiguredOfflineAdmin,
  getOfflineAdminSessionSecret,
  verifyOfflineAdminSession,
  type OfflineAdminUser,
} from "../../../admin-dashboard/src/lib/offline-auth";

const secret = "test-offline-admin-session-secret-123456";
const user: OfflineAdminUser = {
  id: 1,
  name: "Offline Super Admin",
  email: "owner@example.com",
  role: "super_admin",
  status: "active",
  accessType: "full",
  permissions: ["*"],
};

afterEach(() => {
  vi.useRealTimers();
});

describe("offline admin authentication", () => {
  it("accepts only configured credentials and normalizes email", () => {
    const env = {
      OFFLINE_SUPER_ADMIN_EMAIL: "Owner@Example.com",
      OFFLINE_SUPER_ADMIN_PASSWORD: "a-strong-password",
    };

    expect(getConfiguredOfflineAdmin(" owner@example.com ", "a-strong-password", env)).toMatchObject({
      email: "owner@example.com",
      role: "super_admin",
    });
    expect(getConfiguredOfflineAdmin("owner@example.com", "wrong-password", env)).toBeNull();
    expect(getConfiguredOfflineAdmin("owner@example.com", "a-strong-password", {})).toBeNull();
  });

  it("signs and verifies an offline session, rejecting tampering and expired sessions", () => {
    const token = createOfflineAdminSession(user, secret);
    expect(verifyOfflineAdminSession(token, secret)?.user).toEqual(user);
    expect(verifyOfflineAdminSession(`${token}x`, secret)).toBeNull();
    expect(verifyOfflineAdminSession(token, "short")).toBeNull();

    vi.useFakeTimers();
    vi.setSystemTime(new Date("2026-01-01T00:00:00Z"));
    const expiringToken = createOfflineAdminSession(user, secret);
    vi.setSystemTime(new Date("2026-01-09T00:00:00Z"));
    expect(verifyOfflineAdminSession(expiringToken, secret)).toBeNull();
  });

  it("requires a 32-character session secret", () => {
    expect(getOfflineAdminSessionSecret({ OFFLINE_ADMIN_SESSION_SECRET: "short" })).toBeNull();
    expect(getOfflineAdminSessionSecret({ OFFLINE_ADMIN_SESSION_SECRET: secret })).toBe(secret);
    expect(() => createOfflineAdminSession(user, "short")).toThrow(
      "OFFLINE_ADMIN_SESSION_SECRET must be at least 32 characters"
    );
  });
});
