# State Five Roleplay — Staff Interview & Evaluation Console

A full-stack web app for reviewing **Discord admin applications** on the FiveM roleplay
server **State Five Roleplay**: a shared question bank, live 1–5 scoring, a candidate
pipeline, analytics and a full audit trail.

- **Frontend:** React 18 + Vite 5 (plain CSS design system, light/dark themes)
- **Backend:** Node.js + Express REST API (JWT auth)
- **Database:** MySQL 8 on `localhost` (no cloud services — fully local)

---

## 1. Requirements

| Tool | Version used | Notes |
|------|--------------|-------|
| Node.js | 20+ | includes `npm` |
| MySQL | 8.4 (`C:\Program Files\MySQL\MySQL Server 8.4`) | runs on port `3306` |
| Windows | 10/11 | launcher is a `.bat` file |

Dependencies are already installed in `backend\` and `frontend\`. If you ever delete
`node_modules`, run `npm install` inside each of those folders once.

---

## 2. Starting the app

### Option A — One click (recommended)
Double-click **`start.bat`** in the project root. It will:

1. Start MySQL if it is not already running.
2. Start the backend API (port `4000`).
3. Start the frontend (port `5173`) and open your browser.

Two extra console windows open (“State Five - API” and “State Five - Web”).
**Leave them open** — closing them stops the servers.

Open **http://localhost:5173**.

### Option B — Manual (3 terminals)
Run these in order. MySQL first, or the API will exit on boot.

```powershell
# 1) MySQL
Start-Process "C:\Program Files\MySQL\MySQL Server 8.4\bin\mysqld.exe" `
  -ArgumentList "--datadir=C:\Users\Tusha\mysql-data","--port=3306"

# 2) Backend
cd "c:\Users\Tusha\Downloads\Interview full site\backend"
npm start            # -> API listening on http://localhost:4000

# 3) Frontend
cd "c:\Users\Tusha\Downloads\Interview full site\frontend"
npm run dev          # -> http://localhost:5173
```

### Stopping the app
Close the two server windows, then stop MySQL:

```powershell
Stop-Process -Name mysqld
```

### First-time setup only (already done on this machine)
Creates the `interview_app` database, all tables, the 50-question bank and the admin user.

```powershell
cd "c:\Users\Tusha\Downloads\Interview full site\backend"
npm run db:setup
```

### Put it online for free
Host this for your team on the internet at **$0/month**. Two guides:

- **[DEPLOY-GUI.md](DEPLOY-GUI.md)** — **recommended**: no terminal, no SSH. Deploy
  the API + website on **Render** with a free **TiDB Cloud** MySQL database, using
  only website dashboards. Tables and questions are created automatically on first
  boot (`AUTO_MIGRATE`).
- **[DEPLOY.md](DEPLOY.md)** — alternative: an Oracle Cloud always-free VM with
  local MySQL, the API, the website and HTTPS (requires SSH commands).

---

## 3. Sign in

| Role | Email | Password |
|------|-------|----------|
| Admin | `admin@statefive.local` | `Admin@123` |

New sign-ups created from the login screen join as **interviewer**. An admin can
change a role later under **Team & Roles**.

> Change the admin password (and `JWT_SECRET`) in `backend\.env` before using this
> beyond a local demo.

---

## 4. How to use

### Roles at a glance
| Capability | Interviewer | Admin |
|------------|:-----------:|:-----:|
| Run & score interviews | ✅ | ✅ |
| Manage candidates / pipeline | ✅ | ✅ |
| View reports & exports | ✅ | ✅ |
| Analytics dashboard | — | ✅ |
| Question bank (create/edit/reorder) | — | ✅ |
| Team & roles | — | ✅ |
| Audit log | — | ✅ |

### Typical workflow

**Add a candidate**
1. Open **Candidates** → **Add candidate**.
2. Enter name, role/track and a status. It lands in the *Applied* column.

**Run an interview**
1. Click **Start interview** (Dashboard) or open **Interview Console**.
2. Pick an existing candidate, or type a **new** candidate name and begin.
3. For each question:
   - Give a **1–5 rating** (saved instantly).
   - Tap **Flag** to mark an answer for review.
   - Tap **Comment** to add notes on the answer.
   - Tap **Show notes** to reveal the interviewer hint / model answer for that question,
     or use **Show all notes / Hide all notes** in the toolbar to toggle every
     question's hint and model answer at once.
4. Use the **timer** (start/pause) and the **search / All · Unrated · Rated · Flagged**
   filters to navigate the bank.
5. Click **Complete** → you land on the report. Unrated questions stay blank.
6. Drafts can be paused and resumed any time from the console or dashboard.

**Read & export a report**
- Open **Report**: overall average, score %, tier averages, rating distribution,
  flagged answers and a full per-question breakdown.
- **PDF** (formatted report card), **CSV** (raw data) and **Print** buttons are in the header.

**Move candidates through the pipeline**
- Open **Candidates**. Drag a card between columns
  (*Applied → Interviewed → Passed / On hold / Rejected*), or use the table view
  and open a candidate to change the status from the detail page.

**Review analytics (admin)**
- **Analytics**: activity trend (14/30/60 days), rating distribution, pipeline
  status, hardest questions, interviewer leaderboard and most-flagged questions.

**Manage the question bank (admin)**
- **Question Bank**: search/filter, add or edit questions, set tier/tag/hint/answer,
  reorder with the up/down arrows, and deactivate/reactivate (existing scores kept).
- Export the bank to CSV.

**Manage people & audit (admin)**
- **Team & Roles**: add members, change roles, reset passwords, enable/disable, delete.
  You cannot disable or delete your own account.
- **Audit Log**: every create/update/delete is recorded with actor, entity and time.
  Filter by type or export to CSV.

---

## 5. Project structure

```
Interview full site\
├─ start.bat               # one-click launcher
├─ README.md               # this document
├─ database\
│  ├─ schema.sql           # tables, keys, constraints
│  └─ seed_questions.sql   # 50-question bank
├─ backend\                # Express REST API
│  ├─ src\server.js        # app entry, mounts all routes
│  ├─ src\config.js        # env config
│  ├─ src\db.js            # MySQL pool + query helpers
│  ├─ src\routes\          # auth, users, questions, candidates, interviews, analytics, audit
│  ├─ scripts\setup-db.js  # create + seed database
│  └─ .env                 # local secrets (git-ignored)
├─ frontend\               # React app
│  ├─ src\pages\           # Dashboard, Console, Report, Candidates, Analytics, …
│  ├─ src\components\      # AppShell + shared UI primitives
│  ├─ src\lib\             # api client, auth, theme, toast, format, export
│  └─ src\styles\          # tokens.css + app.css
└─ legacy\console-legacy.html  # original HTML prototype (reference)
```

---

## 6. Configuration

All backend settings live in `backend\.env`:

| Variable | Purpose | Default |
|----------|---------|---------|
| `PORT` | API port | `4000` |
| `CORS_ORIGIN` | Allowed frontend origin | `http://localhost:5173` |
| `DB_HOST` / `DB_PORT` | MySQL host/port | `127.0.0.1` / `3306` |
| `DB_USER` / `DB_PASSWORD` | MySQL credentials | `root` / *(empty)* |
| `DB_NAME` | Database name | `interview_app` |
| `JWT_SECRET` | Token signing key — **change in production** | *(see .env)* |
| `JWT_EXPIRES_IN` | Token lifetime | `7d` |
| `SEED_ADMIN_*` | Admin created by `db:setup` | `admin@statefive.local` |

The frontend reads `frontend\.env` (`VITE_API_URL`), which defaults to `/api`
and is proxied to `http://localhost:4000` by `vite.config.js`.

---

## 7. API overview (all under `/api`)

| Method & path | Who | Purpose |
|---------------|-----|---------|
| `GET /health` | public | liveness check |
| `POST /auth/register` · `POST /auth/login` | public | sign up / sign in |
| `GET /auth/me` · `PATCH /auth/me` | user | current profile |
| `GET/POST /users` · `PATCH/DELETE /users/:id` | admin | manage team |
| `GET/POST /questions` · `PATCH/DELETE /questions/:id` · `POST /questions/reorder` | admin | question bank |
| `GET/POST /candidates` · `GET/PATCH/DELETE /candidates/:id` | user / admin | pipeline |
| `GET/POST /interviews` · `GET/PATCH/DELETE /interviews/:id` | user | sessions |
| `GET /interviews/:id/report` | user | report data |
| `PUT /interviews/:id/scores` · `/scores/bulk` | user | save ratings |
| `GET /analytics/overview|questions|interviewers|trend` | admin | analytics |
| `GET /audit` | admin | audit trail |

---

## 8. Frequently asked questions

**The page loads but says it can't reach the server / nothing loads.**
The backend or MySQL is not running. Make sure the “State Five - API” window shows
`API listening on http://localhost:4000`, and that MySQL is up on port 3306.
Re-run `start.bat`.

**“ECONNREFUSED 127.0.0.1:3306” in the API window.**
MySQL isn't running. Start it (step 1) or re-run `start.bat`.

**The API window closed immediately.**
It pings the database at boot and exits if MySQL is unreachable. Start MySQL first.

**MySQL keeps stopping / I must start it every time.**
MySQL is not installed as a Windows *service* here — it runs as a normal process, so it
only lives while the window that started it is open (or until Windows shuts down).
Run **`start.bat`** each session and leave its “MySQL Server” window open.

To make MySQL start automatically with Windows instead (so no window is needed), run
these in an **Administrator** PowerShell, one time:

```powershell
& 'C:\Program Files\MySQL\MySQL Server 8.4\bin\mysqld.exe' --install MySQL84 `
  --datadir='C:\Users\Tusha\mysql-data' --port=3306
net start MySQL84
```

After that, `start.bat` will detect that MySQL is already running and skip it.
To undo: `Stop-Service MySQL84` then `& 'C:\Program Files\MySQL\MySQL Server 8.4\bin\mysqld.exe' --remove MySQL84`.

**Port already in use (4000 / 5173 / 3306).**
Something else is using it. Close the other process, or change `PORT` in
`backend\.env` and the `target` in `frontend\vite.config.js` together.

**I forgot the admin password.**
Re-run `npm run db:setup` in `backend\` (it only creates the admin when the users
table is empty). To reset an existing account, update it via MySQL or delete the row
and re-run the setup.

**Where is my data stored?**
In MySQL database `interview_app`, data directory `C:\Users\Tusha\mysql-data`.
Deleting a candidate cascades to their interviews and scores.

**Is this using any cloud service (e.g. Supabase)?**
No. Everything is local: MySQL on `localhost`, Express API on `4000`, React on `5173`.

**How do I import my own questions?**
Add rows to `database\seed_questions.sql` (or via **Question Bank → New question**),
then re-run `npm run db:setup`, or insert them through the UI.

**Reset everything and start clean.**
```powershell
cd "c:\Users\Tusha\Downloads\Interview full site\backend"
npm run db:setup   # drops and recreates the database, then reseeds
```

---

## 9. Privacy note

`.env` files, `node_modules` and build output are excluded via `.gitignore`.
Keep `JWT_SECRET` and your database password out of version control.
