# Migration runbook

## Scope and evidence (22–23 December 2026)

The host was due to expire on 23 December. Preserve the full account first; restore only the four approved WordPress sites. This is a retrospective guide, not a drop-in script. Replace example names with authorised values; inspect current configuration and test in staging before any change.

## 1. Preserve, inventory, select

In cPanel generate a full account backup (Home Directory), download it and keep it off the old host. The actual compressed archive was 2.4 GB. Verify readability and record a digest independently:

```bash
archive=/path/to/backup.tar.gz
tar -tzf "$archive" > backup-manifest.txt
sha256sum "$archive" > backup.sha256
```

Inspect the manifest for unsafe paths, symlinks and unexpected content; extract only approved site folders and matching SQL dumps to a private staging directory as an unprivileged user. Identify the actual WordPress installations by root wp-config.php, not copies inside plugins. Inspect DB_NAME without displaying credentials. The four selected dumps totalled about 169 MB; selected staging was about 2 GB. Keep the original unchanged, and assess data sensitivity before transferring anything.

## 2. Prepare an isolated destination

Provision a separate Ubuntu 24.04 Lightsail instance, attach static IPv4, install Nginx, MariaDB, PHP-FPM with required extensions and Certbot. A 1 GB plan with 2 GB swap was used. Monitor resources; this is not a sizing recommendation for high traffic. Verify host key via trusted console before connecting with a dedicated SSH key. Keep SSH access while applying the operating system firewall, then inspect the separate Lightsail firewall. Permit only required web and administrative access; restrict SSH sources where feasible. Apply security updates and retest services.

## 3. Transfer and restore

Use rsync over SSH with host-key checking enabled and safe links. Example from local staging (replace paths and host):

```bash
rsync -aR --safe-links --partial --info=progress2 \
  -e 'ssh -i ~/.ssh/migration-key -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes' \
  ./selected-site/ ./selected-db.sql ubuntu@192.0.2.10:~/migration/
rsync -aRnc --safe-links --stats \
  -e 'ssh -i ~/.ssh/migration-key -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes' \
  ./selected-site/ ./selected-db.sql ubuntu@192.0.2.10:~/migration/
```

The real checksum dry run found zero files needing transfer. Restore each SQL dump into its matching database using a separate localhost-only account, with unique random passwords stored outside web roots and restricted to their owner. Review SQL before import. The four imports returned 168, 47, 46 and 61 tables (322 total). Copy site files to separate deployment roots, retaining the staging copies. Update DB_NAME, DB_USER, DB_PASSWORD and DB_HOST; never print secrets or commit wp-config.php. PHP-lint the updated config. Use separate PHP-FPM pools/accounts and restrictive site permissions; permit writes only where needed and deny script execution in writable upload areas. Inspect old .htaccess rules because Nginx does not interpret them.

## 4. Test privately and diagnose

Bind test virtual hosts to loopback before changing DNS. Validate PHP-FPM and Nginx configurations. Use host headers with HTTP requests, check page titles and inspect logs. Three sites initially returned 200 and one 500. The PHP fatal error traced to Elementor using a WordPress FTP filesystem method without a valid connection. Back up the affected config, choose the direct filesystem method only with appropriate ownership/permissions, lint and retest. Move obsolete hosting-specific MU plugins to a protected rollback directory rather than deleting them; retain unrelated plugins and verify each site again.

## 5. TLS before DNS cutover

Use a scoped Cloudflare API token to issue Let's Encrypt DNS-01 certificates for the four hosts and required aliases. Store the token in a root-only credentials file (0600); never include the value in command history or evidence. The first attempt failed because the actual API source was IPv6 instead of the allowed IPv4; correct the restriction to the verified source addresses and rotate exposed tokens. DNS-01 allows certificate issuance before routing production traffic to the new server.

Configure certificate paths and HTTPS virtual hosts privately; test using curl --resolve without disabling certificate validation. Four main hosts returned 200 and an alias 301. Check its redirect destination. Protect or remove backup archives from web roots, deny access to hidden files, sensitive extensions and backup/export directories, and block PHP in uploads. Verify rules and inspect potentially sensitive archive content privately.

## 6. Open public HTTPS and test

After Nginx syntax validation, allow TCP 443 at both firewall layers. Bind public TLS on IPv4 using site-specific virtual hosts, and reject unknown TLS hosts; preserve intended redirects on port 80. The first external HTTPS check failed because a graceful reload could not replace the existing loopback listener with the wildcard listener. The error log showed bind/address-in-use. A validated, controlled restart fixed the listener; user reported external checks succeeded. A service restart can interrupt traffic: plan a safe window and retain rollback config.

Read-only checks on the server:

```bash
sudo nginx -t
sudo ss -lntp | grep ':443'
sudo systemctl is-active nginx mariadb php8.3-fpm
```

Test from a separate machine, forcing the new origin IP with `scripts/check-sites.sh` before changing DNS.

## 7. Cut over in small batches

Inventory authoritative records and original origin addresses (proxied DNS queries return edge IPs). Save a private rollback record. Ensure static IP is attached, required A records are unique, and check conflicting AAAA/CNAME records and SSL mode. Change only approved website A records; keep proxy mode and unrelated records unchanged. Three DNS-only records were updated first, then two proxied blog records. SSL Full mode was observed on the blog zones; stricter origin certificate validation should be evaluated for compatibility rather than changing zone-wide settings blindly.

Repeat public DNS, public HTTPS, origin access-log correlation, content and user-flow checks. HTTP 200 does not prove the request reached the new origin: compare authoritative record contents and correlate a unique probe with the new server logs.

## 8. Recovery and ongoing operations (pending)

A private S3 Standard bucket with SSE-S3, blocked public access and a seven-day lifecycle for daily/ was created. No upload has been confirmed. Configure a narrowly scoped upload identity, regular consistent database dumps and site/config backups, unique dated object names, verification, monitoring and a restore drill. Keep the original full archive separately; seven-day daily retention is not sufficient for every recovery requirement. Verify Certbot renewal and Nginx certificate reload hook. Recheck security updates, WordPress admin, media, forms, internal links, and any changes made on the old host since the original backup. If needed freeze writes and perform a controlled final sync before retiring the old hosting.

## Publication boundaries

Original backup, client site identifiers, database names, real IPs, credential material and raw screenshots stay private. Metrics above are from the migration journal or user-reported tests; public end-to-end acceptance is not claimed.
