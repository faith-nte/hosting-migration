# WordPress hosting migration: Namecheap to AWS Lightsail

A practical engineering case study, 22–23 December 2026. Four WordPress installations were selected from a full cPanel backup before shared hosting expired.

## Architecture

```mermaid
flowchart LR
  U[Visitors] --> C[Cloudflare DNS / optional proxy]
  C --> N[Nginx on Lightsail]
  N --> P[Separate PHP-FPM pools]
  P --> D[(MariaDB: separate databases)]
  N -. planned backup .-> S[(Private S3 bucket)]
  D -. planned backup .-> S
```

- Ubuntu 24.04 LTS, 1 GB plan, 2 vCPUs, 40 GB SSD, 2 GB swap.
- Selected files and database exports staged separately from the original archive.
- Dedicated SSH key and verified host fingerprint; rsync checksum verification.
- Separate database users, site accounts and PHP-FPM pools.
- Nginx virtual hosts; Let's Encrypt DNS-01 certificates; Cloudflare DNS maintained independently.
- Private S3 bucket with seven-day expiration for daily objects. Upload automation and restore testing are **pending**, not delivered.

## Recorded evidence

| Milestone | Result |
|---|---|
| Full cPanel archive | 2.4 GB; readable archive manifest |
| Selected SQL dumps | Four, approximately 169 MB |
| Transfer checksum dry run | 81,723 regular files; zero needing transfer |
| Database imports | Four; 322 tables in total |
| Private origin HTTPS | Four homepages returned HTTP 200; www alias returned 301 |
| External forced-origin checks | User reported success after Nginx restart |
| DNS cutover | First three A-record changes confirmed; remaining two reported complete |

HTTP status alone is not a functional acceptance test. Public DNS/origin verification, admin and forms testing, SSL renewal dry run and automated off-site backups remain open.

## Repository contents

- [Migration runbook](docs/migration-runbook.md)
- [Origin and public verification script](scripts/check-sites.sh)
- [Acceptance checklist](docs/acceptance-checklist.md)

The runbook is a redacted reconstruction from the dated migration journal and terminal evidence, not an unattended deployment package. No production URLs, IP addresses, account identifiers, SQL dumps, WordPress content, secrets or private screenshots are included. The original evidence remains in the private journal.

**Never commit production backup archives, database dumps, credentials, tokens or private keys.**
