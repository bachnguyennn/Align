# Deploying the sync server

**Status: proposed, owner to confirm (D-025, issue 14).** Nothing is deployed. This page holds the
choices and the steps to start a **test instance** using only this file. Do not point real users
at an instance before every row in "Before real users" is done.

Checked so far (2026-12-22): steps 1 to 3 write valid files, and `pg_dump` and `pg_restore` with
these options bring sessions back on a local PostgreSQL. The full steps have not been run on a
host yet.

## Choices

| Point | Proposed choice | Decided by |
|---|---|---|
| Host | One small Linux server (VPS) that runs Docker Compose: this server, PostgreSQL 16 and Caddy. No provider is picked yet | Owner |
| TLS and HSTS | Caddy gets and renews the certificate and sends the HSTS header. The server and the database are not reachable from outside | Backend |
| Secrets | One file, `server/.env`, on the host, readable only by its owner. Never in git | Whoever runs the host |
| Backups | `pg_dump` every night, kept 14 days, then deleted | Owner |
| Monitoring | An outside uptime check on `/api/v1/health` every 5 minutes that sends a mail | Owner |
| Logs | Docker keeps at most 3 files of 10 MB per service. Caddy writes no access log. Server logs can hold session ids in request paths | Backend |
| Privacy policy | Not written yet. Needed before real users | Owner |
| App Store privacy label | Changes when the app's sync ships, not before (privacy review, section 9) | Owner |

Why one server: rate limits are counted in memory, so the server must run as **one instance**
anyway, and the same steps work at any provider.

## What you need

- A Linux server with Docker and the Compose plugin, at least 2 GB of memory, ports 80 and 443
  open and every other port except SSH closed.
- A domain name whose DNS record points at that server.

## Steps

Run everything from the `server/` folder of a clone of this repository.

1. Write the settings file. Replace `sync.example.org` with your domain.

   ```sh
   umask 077
   cat > .env <<EOF
   ALIGN_DOMAIN=sync.example.org
   DATABASE_PASSWORD=$(openssl rand -hex 24)
   EOF
   ```

2. Write the proxy settings.

   ```sh
   cat > Caddyfile <<'EOF'
   {$ALIGN_DOMAIN} {
       header Strict-Transport-Security "max-age=31536000"
       reverse_proxy server:8080
   }
   EOF
   chmod 644 Caddyfile
   ```

3. Write the Compose file. Do not use `docker-compose.yml` here: it is for development and has a
   known password.

   ```sh
   cat > compose.deploy.yml <<'EOF'
   name: align-deploy
   x-logging: &logging
     driver: json-file
     options: { max-size: "10m", max-file: "3" }
   services:
     db:
       image: postgres:16
       restart: unless-stopped
       logging: *logging
       environment:
         POSTGRES_DB: align
         POSTGRES_USER: align
         POSTGRES_PASSWORD: ${DATABASE_PASSWORD:?}
       volumes: ["db:/var/lib/postgresql/data"]
       healthcheck:
         test: ["CMD-SHELL", "pg_isready -U align -d align"]
         interval: 5s
         retries: 10
     server:
       build: .
       restart: unless-stopped
       logging: *logging
       depends_on: { db: { condition: service_healthy } }
       environment:
         DATABASE_URL: jdbc:postgresql://db:5432/align
         DATABASE_USERNAME: align
         DATABASE_PASSWORD: ${DATABASE_PASSWORD:?}
         ALIGN_TRUST_FORWARDED_FOR: "true"
       read_only: true
       tmpfs: ["/tmp"]
       security_opt: ["no-new-privileges:true"]
     proxy:
       image: caddy:2
       restart: unless-stopped
       logging: *logging
       depends_on: [server]
       environment:
         ALIGN_DOMAIN: ${ALIGN_DOMAIN:?}
       ports: ["80:80", "443:443"]
       volumes: ["./Caddyfile:/etc/caddy/Caddyfile:ro", "caddy:/data"]
   volumes: { db: {}, caddy: {} }
   EOF
   ```

   `ALIGN_TRUST_FORWARDED_FOR` is safe here only because the server has no public port and Caddy
   replaces the header that a client sends.

4. Check that `dig +short sync.example.org` prints the address of the server. Without that, Caddy
   cannot get a certificate. Then start it. The first build takes a few minutes.

   ```sh
   docker compose -f compose.deploy.yml up --build -d
   ```

5. Check it from another computer. Expect `{"status":"UP"}` and a `strict-transport-security` line.
   That line makes browsers insist on HTTPS for this domain for a year, so use a domain you can keep on HTTPS.

   ```sh
   curl -si https://sync.example.org/api/v1/health
   ```

## Backups

Make one by hand first:

```sh
umask 077
mkdir -p -m 700 backups
docker compose -f compose.deploy.yml exec -T db pg_dump -U align -Fc align > "backups/align-$(date +%F).dump"
```

Then run it every night with `crontab -e` (replace `/srv/align` with the path of your clone):

```
15 3 * * * cd /srv/align/server && umask 077 && docker compose -f compose.deploy.yml exec -T db pg_dump -U align -Fc align > backups/align-$(date +\%F).dump && find backups -name '*.dump' -mtime +13 -delete
```

The user who owns this cron job must be allowed to run Docker, which is as powerful as root. If
`pg_dump` fails, old backups are kept, but nobody is told: see "Before real users".

Restore one (use the name of the newest file). This replaces the current data:

```sh
docker compose -f compose.deploy.yml stop server
docker compose -f compose.deploy.yml exec -T db pg_restore -U align -d align --clean --if-exists < backups/align-2026-12-22.dump
docker compose -f compose.deploy.yml start server
```

- A restore brings back data that a user deleted after that backup was made. Restore only after a
  real loss, and only the newest backup.
- These files sit on the same server, so they do not survive losing it. An off-site copy also has
  to follow the 14 days. The same goes for snapshots made by the provider.

## Update

```sh
git pull
docker compose -f compose.deploy.yml up --build -d
```

Make a backup first. Flyway changes the database when the server starts and does not undo a change,
so going back to an older version needs the backup.

## Before real users

- [ ] The owner has confirmed D-025 and picked a provider and a region
- [ ] A restore was tried on a second server
- [ ] The uptime check has sent a test alert to a person
- [ ] Someone is told when the newest backup is older than a day or empty
- [ ] Backups are copied off the server and are encrypted there
- [ ] A privacy policy is published
- [ ] A rate limit at the proxy or the provider, as a second layer
