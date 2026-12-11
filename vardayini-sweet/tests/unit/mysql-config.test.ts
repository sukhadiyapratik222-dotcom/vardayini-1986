import { describe, expect, it } from "vitest";
import { getMysqlConfigurationError } from "../../src/lib/mysql";

describe("Hostinger MySQL configuration", () => {
  it("accepts the documented DB_* variables", () => {
    expect(
      getMysqlConfigurationError({
        DB_HOST: "127.0.0.1",
        DB_PORT: "3306",
        DB_NAME: "account_store",
        DB_USER: "account_user",
        DB_PASSWORD: "configured-secret",
      })
    ).toBeNull();
  });

  it("preserves compatibility with MYSQL_* variables", () => {
    expect(
      getMysqlConfigurationError({
        MYSQL_HOST: "127.0.0.1",
        MYSQL_PORT: "3306",
        MYSQL_DATABASE: "account_store",
        MYSQL_USER: "account_user",
        MYSQL_PASSWORD: "",
      })
    ).toBeNull();
  });

  it("rejects incomplete or invalid settings without exposing values", () => {
    expect(getMysqlConfigurationError({ DB_HOST: "127.0.0.1" })).toContain(
      "configuration is incomplete"
    );
    expect(
      getMysqlConfigurationError({
        DB_HOST: "127.0.0.1",
        DB_PORT: "70000",
        DB_NAME: "account_store",
        DB_USER: "account_user",
        DB_PASSWORD: "configured-secret",
      })
    ).toContain("valid TCP port");
  });
});
