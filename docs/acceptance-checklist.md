# Acceptance checklist

The following reflect evidence recorded during the case study, not a new live inspection.

- [x] Full off-server archive downloaded and archive listing succeeded.
- [x] Four approved site folders and matching SQL dumps selected.
- [x] Transfer checksum dry run found no changes.
- [x] Four database imports completed; 322 tables.
- [x] Private homepage titles and HTTP statuses checked.
- [x] Hosting-specific plugin issues diagnosed and independently retested at origin.
- [x] Separate site and DB accounts; OS security updates and UFW enabled.
- [x] DNS-01 certificates issued; local verified HTTPS.
- [x] Public TLS listener opened and external origin checks reported successful.
- [x] Private S3 bucket and seven-day daily-prefix lifecycle created.
- [ ] Confirm all five intended Cloudflare A records and public origin log correlation (last two record writes reported by operator).
- [ ] Verify redirects, static assets, internal links, admin access, forms and application-specific flows.
- [ ] Check final source changes since original backup and reconcile safely.
- [ ] Confirm sensitive export archives are removed from web roots and inaccessible.
- [ ] Confirm certificate renewal dry run and deploy hook.
- [ ] Create automated S3 backup uploads, monitor job failures, verify checksums, and test a restore.
- [ ] Retain independent original backup before ending old hosting.
