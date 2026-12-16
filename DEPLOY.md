# Deploy for free — Oracle Cloud "Always Free" VM

This puts the whole app online for **$0/month** on a single always-free Linux VM:
MySQL + the Express API + the built React site all run on one machine.

```
        Internet
           │   HTTPS (443) / HTTP (80)
           ▼
     ┌───────────┐
     │   Caddy   │  automatic HTTPS (free Let's Encrypt certificate)
     └─────┬─────┘
           │  reverse proxy → 127.0.0.1:4000
           ▼
     ┌───────────┐
     │  Node.js  │  Express API (/api/*)  +  serves the built React app
     └─────┬─────┘
           ▼
     ┌───────────┐
     │  MySQL 8  │  database: interview_app
     └───────────┘
        one Oracle Cloud VM (always free)
```

> **Why Oracle Cloud?** It is the only major cloud with a genuinely *always-free*
> VM (no 12-month expiry). Google/AWS/Azure free tiers expire or need a card.

---

## 0. What you need

- A GitHub account (you have one) — the VM will `git clone` your repo.
- The project pushed to a GitHub repository.
- ~20 minutes.

---

## 1. Push the project to GitHub (once, from your PC)

In the project folder:

```powershell
git init
git add .
git commit -m "State Five interview console"
git branch -M main
git remote add origin https://github.com/<your-user>/<your-repo>.git
git push -u origin main
```

`.gitignore` already excludes `node_modules`, `dist` and `.env`, so **no secrets are
uploaded** — the VM gets its own `.env` in step 7.

---

## 2. Create the free VM

1. Sign up at <https://cloud.oracle.com> (choose a home region close to you).
2. **Compute → Instances → Create instance**.
3. **Image:** Canonical Ubuntu 22.04.
4. **Shape:** pick *one* of these always-free shapes:
   - `VM.Standard.E2.1.Micro` — 1 CPU / 1 GB RAM (always available, always free).
   - `VM.Standard.A1.Flex` — ARM, 1–4 CPU / up to 24 GB (always free, but often
     "out of capacity"; keep retrying or use the Micro).
5. **Add SSH keys:** choose *Generate a key pair* and **download the private key**
   (`ssh-key.key`) — you cannot retrieve it later.
6. **Networking:** leave the defaults (creates a VCN + public subnet + public IPv4).
7. Create. Note the **Public IP address** shown on the instance page.

> Tip: after it is created, go to the instance's **Attached VNICs → the VNIC →
> IP addresses** and turn the *ephemeral* public IP into a **Reserved** public IP.
> Reserved IPs stay the same across reboots (and are free while attached), which
> keeps your URL and HTTPS certificate stable.

---

## 3. Open the firewall — BOTH layers (the #1 gotcha)

Traffic must pass **two** firewalls. Miss either and the site won't load.

**A) Cloud firewall (Oracle console)**
Networking → Virtual Cloud Networks → your VCN → **Security Lists** → *Default Security List*
→ **Add Ingress Rules** twice:

| Source CIDR | IP Protocol | Destination Port Range |
|-------------|-------------|------------------------|
| `0.0.0.0/0` | TCP | `80` |
| `0.0.0.0/0` | TCP | `443` |

(Port 22/SSH is already open.)

**B) OS firewall (on the instance, after you SSH in — do this in step 4)**

```bash
sudo iptables -I INPUT 6 -m state --state NEW -p tcp --dport 80  -j ACCEPT
sudo iptables -I INPUT 6 -m state --state NEW -p tcp --dport 443 -j ACCEPT
sudo netfilter-persistent save
```

If `netfilter-persistent` is missing: `sudo apt install -y iptables-persistent` then re-run `save`.
(If `sudo ufw status` says *active*, also run `sudo ufw allow 80,443/tcp`.)

---

## 4. Connect to the VM and open the OS firewall

```bash
ssh -i "ssh-key.key" ubuntu@<YOUR_PUBLIC_IP>
```

Then run the iptables commands from step 3B.

---

## 5. Install the software

```bash
sudo apt update && sudo apt upgrade -y

# Node.js 20 (includes npm)
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt install -y nodejs git mysql-server

sudo systemctl enable --now mysql
node -v && npm -v      # should print Node 20.x and npm 10.x
```

**Low-RAM tip (1 GB Micro shape):** add swap so builds don't run out of memory.

```bash
sudo fallocate -l 2G /swapfile && sudo chmod 600 /swapfile
sudo mkswap /swapfile && sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
```

---

## 6. Create the database

```bash
sudo mysql -e "CREATE DATABASE IF NOT EXISTS interview_app CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci; CREATE USER IF NOT EXISTS 'sfuser'@'localhost' IDENTIFIED BY 'ChangeThisStrongPass1!'; GRANT ALL PRIVILEGES ON interview_app.* TO 'sfuser'@'localhost'; FLUSH PRIVILEGES;"
```

Replace the password with your own and remember it — it goes into `.env` next.

---

## 7. Get the code and configure it

```bash
cd ~
git clone https://github.com/<your-user>/<your-repo>.git statefive
cd statefive/backend

cp .env.example .env
# generate a strong JWT secret (copy the output)
node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"

nano .env
```

Set these values in `backend/.env`:

```ini
NODE_ENV=production
PORT=4000
CORS_ORIGIN=https://<YOUR_PUBLIC_IP>.sslip.io
SERVE_FRONTEND=true

DB_HOST=127.0.0.1
DB_PORT=3306
DB_USER=sfuser
DB_PASSWORD=ChangeThisStrongPass1!
DB_NAME=interview_app

JWT_SECRET=<paste the random string from above>
JWT_EXPIRES_IN=7d

SEED_ADMIN_EMAIL=you@example.com
SEED_ADMIN_PASSWORD=<a strong password you'll actually use>
SEED_ADMIN_NAME=State Five Admin
```

Save with `Ctrl+O`, `Enter`, `Ctrl+X`.

---

## 8. Install, build and seed

```bash
cd ~/statefive/backend
npm ci

cd ~/statefive/frontend
npm ci && npm run build     # produces frontend/dist

cd ~/statefive/backend
npm run db:setup            # creates tables, the 50 questions and your admin account
```

> `db:setup` **drops and recreates the tables**. Run it once on a new deploy —
> **never again** unless you want to wipe all data.

---

## 9. Run it 24/7 with PM2

```bash
sudo npm install -g pm2
cd ~/statefive
pm2 start deploy/ecosystem.config.cjs
pm2 save
pm2 startup          # copy the printed 'sudo env ...' line and run it
```

Check it is alive:

```bash
pm2 status
pm2 logs statefive-interview --lines 30
curl -s http://127.0.0.1:4000/api/health   # {"ok":true,...}
```

---

## 10. HTTPS in one step with Caddy

Caddy serves port 80/443 and gets a free certificate automatically — no domain
purchase needed (we use the free `sslip.io` DNS: `<ip>.sslip.io` resolves to your IP).

```bash
sudo apt install -y debian-keyring debian-archive-keyring apt-transport-https curl
curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | sudo gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' | sudo tee /etc/apt/sources.list.d/caddy-stable.list
sudo apt update && sudo apt install -y caddy

# point Caddy at your hostname
sudo cp ~/statefive/deploy/Caddyfile /etc/caddy/Caddyfile
sudo nano /etc/caddy/Caddyfile      # replace 203.0.113.10.sslip.io with <YOUR_IP>.sslip.io

sudo systemctl restart caddy
sudo systemctl status caddy --no-pager
```

Open **https://<YOUR_IP>.sslip.io** — you should see the login screen with a valid
padlock. (First load takes a few seconds while the certificate is issued.)

> Have a real domain? Point an `A` record at your VM's IP and use that hostname in
> the Caddyfile instead — Caddy will issue the certificate for it too.

---

## 11. First login

- URL: **https://<YOUR_IP>.sslip.io**
- Email / password: the `SEED_ADMIN_EMAIL` / `SEED_ADMIN_PASSWORD` from step 7.

Then change the admin password: **Team & Roles → your account → Reset password**.
Share the URL with your few interviewers; they register from the login screen
(they join as *interviewer*) or you add them under **Team & Roles**.

---

## 12. Updating the app later

From your PC: commit and push. Then on the VM:

```bash
cd ~/statefive
git pull
cd backend  && npm ci
cd ../frontend && npm ci && npm run build
pm2 restart statefive-interview
```

Do **not** run `db:setup` again — it would erase your data.

---

## 13. Backups (free, 10 seconds)

```bash
mysqldump -u sfuser -p interview_app > ~/interview_app_$(date +%F).sql
```

Copy that file off the VM with `scp` now and then. To restore:
`mysql -u sfuser -p interview_app < ~/interview_app_2026-12-16.sql`

---

## 14. Troubleshooting

| Symptom | Fix |
|---------|-----|
| Site won't load at all | You missed one of the **two** firewalls in step 3. Check the Oracle *Security List* **and** `sudo iptables -L --line-numbers` (the ACCEPT lines must be above the `REJECT` line). |
| Caddy returns **502 Bad Gateway** | The Node app isn't running: `pm2 status`, then `pm2 logs statefive-interview`. |
| `curl 127.0.0.1:4000/api/health` fails | The app crashed. Check `backend/.env` (DB password) and `pm2 logs`. |
| Login works locally but not online | Confirm `CORS_ORIGIN` in `.env` exactly matches the URL you open, then `pm2 restart statefive-interview`. |
| Caddy can't get a certificate | Ports 80 **and** 443 must be open in both firewalls, and `<ip>.sslip.io` must resolve (`ping <ip>.sslip.io`). |
| Page loads but fonts/blank styling | Hard-refresh (Ctrl+F5). The CSP already allows Google Fonts. |
| `npm run build` killed / out of memory | Add the swap from step 5. |
| The public IP changed after a reboot | Convert the ephemeral public IP to a **Reserved** IP (step 2 tip). |
| "Database connection failed" after reboot | `sudo systemctl start mysql` (it is enabled, so it should autostart — check `systemctl status mysql`). |

---

## Cost recap

| Piece | Where | Cost |
|-------|-------|------|
| VM (MySQL + API + site) | Oracle Cloud Always Free | $0 |
| HTTPS certificate | Let's Encrypt via Caddy | $0 |
| Hostname | `sslip.io` | $0 |
| **Total** | | **$0 / month** |
