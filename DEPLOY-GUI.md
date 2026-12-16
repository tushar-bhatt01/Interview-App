# Host State Five online — website clicks only (no commands)

This guide puts the whole app online **using only websites/dashboards**. You never
open a terminal, and you never SSH into a server. Your own PC can stay off.

## What gets created

| Piece | Where | Cost |
| --- | --- | --- |
| Website + API (one service) | **Render** web service | Free |
| MySQL database | **TiDB Cloud Serverless** | Free |
| Source code | **GitHub** repository | Free |

One Render service serves **both** the REST API (`/api/...`) and the React website,
so the browser talks to the same address and there is nothing extra to configure.

```
Browser  ──►  https://statefive-interview.onrender.com   (Render)
                 ├── /            → the React website
                 └── /api/...     → the Express API  ──►  TiDB Cloud (MySQL)
```

---

## Part 1 — Put the code on GitHub

You already have GitHub. Do this once.

1. Go to <https://github.com/new>.
2. Repository name: `statefive-interview`. Keep it **Private**. Click **Create repository**.
3. On the next page click **uploading an existing file**.
4. In File Explorer open this project folder: `C:\Users\Tusha\Downloads\Interview full site`.
5. Select **everything inside** the folder except `node_modules` folders and `dist`
   folders (they are large and get rebuilt automatically). Drag the selection onto
   the GitHub upload page.
6. Scroll down, click **Commit changes**.

> Prefer no dragging? Install **GitHub Desktop** (<https://desktop.github.com>),
> choose *Add local repository*, pick the folder, then click **Publish repository**.
> It is all buttons.

Your repo must now contain at least: `backend/`, `frontend/`, `database/`,
`render.yaml`.

---

## Part 2 — Create the free MySQL database (TiDB Cloud)

1. Go to <https://tidbcloud.com> and click **Sign in / Sign up** (Google or GitHub
   login works). Choose the **Serverless** plan.
2. Create a cluster. Name: `statefive`. Pick the region closest to you
   (e.g. *Singapore (ap-southeast-1)* or *Frankfurt*). Click **Create**.
3. When it is ready click **Connect**.
   - **Connect With:** `MySQL CLI` (just to reveal the details).
   - **Username / Password:** click **Create Password** and **copy the password**
     somewhere safe — it is shown only once.
   - Note these values (TiDB shows them on that screen):
     - **Host** — looks like `gateway01.ap-southeast-1.prod.aws.tidbcloud.com`
     - **Port** — `4000`
     - **User** — looks like `3XxYyZz.root`
     - **Password** — the one you just saved
4. **Create a database for the app** (optional but recommended):
   - Open the **SQL Editor** (left menu → *SQL Editor*, or the cluster's **Chat/Query** tab).
   - Run this single line and click ▶:

     ```sql
     CREATE DATABASE interview_app;
     ```

   - If you skip this, use the default database name **`test`** as `DB_NAME` in Part 3.

That is everything the app needs from the database side — **tables and the 50
questions are created automatically** by the app on first start (this is what
`AUTO_MIGRATE` does, no commands involved).

---

## Part 3 — Deploy on Render

1. Go to <https://render.com> and sign up with **GitHub**.
2. When asked for repository access, allow the private repo you created in Part 1.
3. In the Render dashboard click **New +** → **Blueprint**.
4. Pick the `statefive-interview` repository → **Connect**.
5. Render reads `render.yaml` and shows a service named `statefive-interview`.
   It asks you to fill the **environment variables** marked “sync:false”. Use the
   TiDB values from Part 2:

   | Key | Value |
   | --- | --- |
   | `DB_HOST` | TiDB **Host** (e.g. `gateway01.ap-southeast-1.prod.aws.tidbcloud.com`) |
   | `DB_PORT` | `4000` |
   | `DB_USER` | TiDB **User** (e.g. `3XxYyZz.root`) |
   | `DB_PASSWORD` | the TiDB password you saved |
   | `DB_NAME` | `interview_app` (or `test` if you skipped the CREATE DATABASE step) |

   `DB_SSL`, `AUTO_MIGRATE`, `SERVE_FRONTEND`, `JWT_SECRET` and the admin account
   are already set by `render.yaml` — leave them as they are.
6. Click **Apply**. Render installs the code, builds the website, and starts the
   server. Watch the **Logs** tab; the first deploy takes a few minutes.

   You are looking for lines like:

   ```
   [db] connected to gateway01...:4000/interview_app
   [migrate] empty database detected — creating tables + seeding questions
   [migrate] created admin account: admin@statefive.local
   [migrate] ready — 50 questions in the bank
   [api] listening on http://localhost:10000
   [web] serving built frontend from frontend/dist
   ```

7. At the top of the service page Render shows your public URL, e.g.
   `https://statefive-interview.onrender.com`. Open it in a browser.

> **Note on the free plan:** Render’s free web service goes to sleep after ~15
> minutes of no traffic. The first visit afterwards takes ~30–60 seconds to wake
> up, then it is fast. For a small team this is usually fine.

---

## Part 4 — Log in

Open your Render URL and sign in with the seeded admin account:

```
Email:    admin@statefive.local
Password: Admin@123
```

Then go to **Users** and create real accounts for your interviewing staff, and
change the admin password under your profile. (You can also set
`SEED_ADMIN_EMAIL` / `SEED_ADMIN_PASSWORD` in Render → Environment before the very
first deploy if you want different starting credentials.)

---

## Part 5 — Updating the app later

1. Edit files on GitHub (the pencil ✏️ icon on any file) or re-upload via **Add file → Upload files**.
2. Click **Commit changes**.
3. Render detects the change and redeploys automatically (`autoDeploy: true`).
   Nothing else to do — your data in TiDB stays intact.

---

## Troubleshooting

**The site does not load / “Cannot reach the server”.**
Open Render → your service → **Logs**. If you see `[db] connection failed`, the
`DB_*` values are wrong. Double-check Host/Port/User/Password and that
`DB_SSL=true`. TiDB passwords are shown only once — if lost, click **Reset
Password** in TiDB and update `DB_PASSWORD` in Render.

**First load is slow.**
Normal on the free plan (the service was asleep). Wait a minute.

**Login says invalid credentials.**
The admin account is only seeded into an **empty** database. If your TiDB database
already had tables, no admin was created. Either use a fresh database name
(change `DB_NAME`), or register the first account from the app if registration is
enabled.

**I see a blank page.**
Confirm the build succeeded (Render → Logs) — `frontend/dist/index.html` must have
been produced. The build command in `render.yaml` already does that; if you changed
folder names, update `buildCommand` in `render.yaml` and redeploy.

**I want to change the database later.**
Render → your service → **Environment** → edit `DB_*` values → **Save** (it
redeploys). No code changes needed.

---

## Optional: custom domain

Render → your service → **Settings** → **Custom Domains** → **Add Custom Domain**,
then follow the shown DNS instructions at your domain registrar. Render issues a
free HTTPS certificate automatically.

## Alternatives to Render (also GUI-only)

- **Railway** (<https://railway.app>) — GitHub login, *New Project → Deploy from
  GitHub repo*, same env vars, same single-service idea.
- **Koyeb / Fly.io web UI** — similar “deploy from GitHub” flows.

All of them work with this project unchanged because it is a single Node service
plus a MySQL connection string.
