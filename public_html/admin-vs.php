<?php
declare(strict_types=1);
?>
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="robots" content="noindex,nofollow">
  <title>Vardayini Admin Desk</title>
  <style>
    :root{font-family:Inter,ui-sans-serif,system-ui,-apple-system,"Segoe UI",sans-serif;color:#17233b;background:#f5f6fa;font-synthesis:none}
    *{box-sizing:border-box}
    body{margin:0;min-height:100vh}
    .shell{max-width:1080px;margin:auto;padding:32px 20px}
    header{display:flex;align-items:center;justify-content:space-between;gap:16px;margin-bottom:32px}
    .brand{display:flex;align-items:center;gap:12px}
    .crest{display:grid;place-items:center;width:44px;height:44px;border-radius:14px;background:#142b52;color:#f5ce70;font-weight:800}
    h1{font-size:20px;margin:0}
    .subtitle{font-size:13px;color:#748098;margin-top:3px}
    .card{background:#fff;border:1px solid #e7eaf0;border-radius:18px;box-shadow:0 12px 32px #1e2b4610}
    .login{max-width:420px;margin:8vh auto;padding:28px}
    .login h2{margin:0 0 8px;font-size:22px}
    .login p{color:#748098;font-size:14px;line-height:1.5;margin:0 0 22px}
    label{display:block;font-size:13px;font-weight:650;margin:15px 0 7px}
    input{width:100%;padding:12px 13px;border:1px solid #d8deea;border-radius:10px;font:inherit}
    input:focus{outline:3px solid #dbe8ff;border-color:#4169a8}
    button{border:0;border-radius:10px;padding:12px 16px;font:inherit;font-weight:700;cursor:pointer}
    .primary{background:#17345f;color:#fff;width:100%;margin-top:20px}
    .primary:disabled{opacity:.65;cursor:wait}
    .quiet{background:#edf1f7;color:#273852}
    .message{min-height:20px;margin-top:12px;color:#a52e32;font-size:13px}
    .hidden{display:none!important}
    .welcome{display:flex;align-items:center;gap:14px}
    .welcome p{margin:4px 0 0;color:#748098;font-size:13px}
    .stats{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:16px}
    .stat{padding:21px}
    .stat span{display:block;color:#748098;font-size:13px}
    .stat strong{display:block;font-size:29px;margin-top:9px}
    .note{margin-top:18px;padding:15px 17px;color:#5a667b;font-size:13px;line-height:1.5}
    @media(max-width:650px){.shell{padding:22px 14px}.stats{grid-template-columns:repeat(2,minmax(0,1fr))}.stat{padding:16px}.stat strong{font-size:24px}header{align-items:flex-start}}
  </style>
</head>
<body>
  <main class="shell">
    <header>
      <div class="brand">
        <div class="crest" aria-hidden="true">V</div>
        <div>
          <h1>Vardayini Admin Desk</h1>
          <div class="subtitle">Authorized staff dashboard</div>
        </div>
      </div>
      <button id="logout" class="quiet hidden" type="button">Sign out</button>
    </header>

    <section id="loginPanel" class="card login">
      <h2>Sign in</h2>
      <p>Use your existing admin account. Your session is managed securely by the dashboard API.</p>
      <form id="loginForm">
        <label for="email">Email</label>
        <input id="email" name="email" type="email" autocomplete="username" required>
        <label for="password">Password</label>
        <input id="password" name="password" type="password" autocomplete="current-password" required>
        <button id="submit" class="primary" type="submit">Sign in</button>
        <div id="loginMessage" class="message" role="status" aria-live="polite"></div>
      </form>
    </section>

    <section id="dashboard" class="hidden" aria-live="polite">
      <div class="welcome" style="margin-bottom:20px">
        <div>
          <h2 id="greeting" style="margin:0;font-size:22px">Dashboard overview</h2>
          <p>Live totals from your existing admin API.</p>
        </div>
      </div>
      <div class="stats">
        <article class="card stat"><span>Total orders</span><strong id="totalOrders">—</strong></article>
        <article class="card stat"><span>Awaiting processing</span><strong id="awaitingProcessing">—</strong></article>
        <article class="card stat"><span>Published products</span><strong id="publishedProducts">—</strong></article>
        <article class="card stat"><span>Total customers</span><strong id="totalCustomers">—</strong></article>
      </div>
      <div id="dashboardMessage" class="card note">Loading dashboard data…</div>
    </section>
  </main>

  <script>
    (() => {
      const loginPanel = document.getElementById("loginPanel");
      const dashboard = document.getElementById("dashboard");
      const loginForm = document.getElementById("loginForm");
      const loginMessage = document.getElementById("loginMessage");
      const dashboardMessage = document.getElementById("dashboardMessage");
      const submit = document.getElementById("submit");
      const logout = document.getElementById("logout");

      async function request(url, options = {}) {
        const response = await fetch(url, {
          ...options,
          credentials: "same-origin",
          cache: "no-store",
          headers: { "Content-Type": "application/json", ...options.headers },
        });
        const data = await response.json().catch(() => ({}));
        if (!response.ok) {
          const error = new Error(data.error || data.message || "Request failed");
          error.status = response.status;
          throw error;
        }
        return data;
      }

      function showSignedOut(message = "") {
        loginPanel.classList.remove("hidden");
        dashboard.classList.add("hidden");
        logout.classList.add("hidden");
        loginMessage.textContent = message;
      }

      function showSignedIn(user) {
        loginPanel.classList.add("hidden");
        dashboard.classList.remove("hidden");
        logout.classList.remove("hidden");
        document.getElementById("greeting").textContent =
          `Welcome${user && user.name ? `, ${user.name}` : ""}`;
      }

      async function loadDashboard(user) {
        showSignedIn(user);
        dashboardMessage.textContent = "Loading dashboard data…";
        try {
          const stats = await request("/api/store/api/admin/stats");
          for (const key of ["totalOrders", "awaitingProcessing", "publishedProducts", "totalCustomers"]) {
            document.getElementById(key).textContent =
              Number.isFinite(Number(stats[key])) ? Number(stats[key]).toLocaleString() : "—";
          }
          dashboardMessage.textContent = "Read-only overview. Use the full admin dashboard for management actions.";
        } catch (error) {
          if (error.status === 401 || error.status === 403) {
            showSignedOut("Your session expired. Please sign in again.");
            return;
          }
          dashboardMessage.textContent = "Dashboard data is unavailable. Please try again later.";
        }
      }

      loginForm.addEventListener("submit", async (event) => {
        event.preventDefault();
        submit.disabled = true;
        loginMessage.textContent = "";
        const form = new FormData(loginForm);
        try {
          await request("/api/auth/login", {
            method: "POST",
            body: JSON.stringify({
              email: form.get("email"),
              password: form.get("password"),
            }),
          });
          const session = await request("/api/auth/me");
          await loadDashboard(session.user);
          loginForm.reset();
        } catch {
          loginMessage.textContent = "Sign-in failed. Check your account and try again.";
        } finally {
          submit.disabled = false;
        }
      });

      logout.addEventListener("click", async () => {
        try {
          await request("/api/auth/logout", { method: "POST" });
          showSignedOut();
        } catch {
          dashboardMessage.textContent = "Could not end the session. Please retry signing out.";
        }
      });

      request("/api/auth/me")
        .then((session) => loadDashboard(session.user))
        .catch((error) => {
          if (error.status === 401) showSignedOut();
          else showSignedOut("Unable to verify your session. Please try again.");
        });
    })();
  </script>
</body>
</html>
