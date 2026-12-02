import { POST } from "@/app/api/auth/login/route";

async function main() {
  try {
    const req = new Request("http://localhost:9449/api/auth/login", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ email: "admin@vardayini.com", password: "admin" }),
    });
    const res = await POST(req);
    console.log("Status:", res.status);
    const json = await res.json();
    console.log("Body:", json);
  } catch (err) {
    console.error("Direct catch in script:", err);
  }
}

main();
