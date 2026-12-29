# Migrating docker-oscar from OSCAR 1.7.1 (VNC) to OSCAR 2.x (Selkies/WebRTC)

This release moves `docker-oscar` from OSCAR 1.7.1 on LinuxServer.io's
KasmVNC base image to **OSCAR 2.2.0** on their newer **Selkies** base image.
See [issue #43](https://github.com/rogerrum/docker-oscar/issues/43) for the
original request and [CHANGELOG.md](CHANGELOG.md) for the full
list of changes.

This is a breaking change. Read this document before upgrading an existing
container if you want to keep your CPAP history.

Official upstream reference for OSCAR's own 1.x -> 2.x migration process:
https://www.sleepfiles.com/OSCAR/ReferenceGuide/installing.html

## What's changing and why you can't just reuse your old volume

- OSCAR 2 is a different application binary (`OSCAR20`, Qt6) with its own
  on-disk format (an SQLite database), not just a new version of the old
  one.
- Per OSCAR's own docs: **"Do not choose the `OSCAR_Data` folder OSCAR 1.x
  uses. OSCAR 2 needs a separate folder."** OSCAR 2 always keeps its data in
  a folder named `OSCAR20_Data`, and migration/import is something *OSCAR 2
  itself* does interactively on first start (or later via its menu) -- it is
  not a file you can rename or a format you can convert with a script.
- Because of this, upgrading in place by simply pointing OSCAR 2 at your
  renamed `OSCAR_Data` folder will **not** work. You need to keep your old
  data folder mounted (even if just temporarily) and let OSCAR 2's own
  migration wizard read from it.
- The container also now serves the UI over HTTPS/WebRTC on port `3001`
  instead of VNC on `3000` (see README for details).

## Migration path

The `docker run` / `docker-compose` examples in the [README](README.md)
already mount **both** data folders by default:

```yaml
volumes:
  - ./oscar-data:/config/Documents/OSCAR_Data:rw     # your old v1.x data, if any
  - ./oscar-data-20:/config/Documents/OSCAR20_Data:rw # new OSCAR 2.x data
  - ./SDCARD:/config/SDCARD:rw
```

If you're upgrading an existing install, just point `./oscar-data` at the
same host folder your old container used for `OSCAR_Data` -- no renaming or
copying needed. No script is required; OSCAR 2 does the migration itself
from inside the app:

1. **Start the new container** with both volumes mounted as above.

2. **Open `https://<host>:3001`** in your browser and accept the
   self-signed certificate warning.

3. **Let OSCAR 2 migrate your data.** On first start with an empty
   `OSCAR20_Data` folder, OSCAR 2 should prompt to import your OSCAR 1.x
   data. Click **OK**, then browse to `/config/Documents/OSCAR_Data` (the
   old folder you mounted) and confirm. Wait for the progress bar -- with
   years of CPAP data this can take a while.

   If you don't see the prompt, or want to bring in profiles one at a time
   instead, use OSCAR 2's menu: **File -> Profiles -> Import from OSCAR...**,
   then pick the relevant folder under
   `/config/Documents/OSCAR_Data/Profiles`.

4. **Verify your data** (device history, profiles, settings) looks correct
   inside OSCAR 2. All of it now lives under `OSCAR20_Data`
   (`./oscar-data-20` on the host).

5. **Clean up (optional).** Once you're confident the migration worked, you
   can remove the `./oscar-data:/config/Documents/OSCAR_Data` mount from
   your `docker run`/compose config -- it's not needed at runtime once your
   data has been imported into `OSCAR20_Data`. Keep the folder itself around
   for a while as a backup of your original v1.x data if you'd like.

If you don't have any existing OSCAR 1.x data, just drop the
`OSCAR_Data` volume line entirely -- OSCAR 2 will start fresh in
`OSCAR20_Data`.

## Backing up after migration

OSCAR 2 stores everything in a single SQLite database
(`OSCAR20_Data/oscar.db`, plus `-wal`/`-shm` work files). Don't copy the
`OSCAR20_Data` folder while the container is running -- stop the container
first, or use OSCAR's own **File -> Profiles -> Backup Profile** (choose
**Everything, including SD card backups**) to create a portable `.oscar`
backup file instead.

## ezShare SD card cron job

No changes needed here -- `CRON_HOUR`/`CRON_MIN` and the
`/config/SDCARD` volume work exactly as before; they're independent of the
OSCAR 1.x -> 2.x migration above.

## Troubleshooting

- **Migration prompt didn't appear on first start:** this only happens the
  very first time OSCAR 2 starts with an empty `OSCAR20_Data` folder. If
  you already clicked through it (even accidentally choosing "No"), use
  **File -> Profiles -> Import from OSCAR...** instead, pointed at
  `/config/Documents/OSCAR_Data/Profiles/<YourProfileName>`.
- **Can't find your OSCAR 1.x data folder:** in OSCAR 1.x, check
  **Help -> Troubleshooting -> System Information** for the exact path it
  used, and mount that host path as the `OSCAR_Data` volume above.
- **Permission errors writing to `OSCAR20_Data`:** make sure the folder is
  owned by the same `PUID`/`PGID` the container runs as (default `911`),
  e.g. `sudo chown -R <uid>:<gid> ./oscar-data-20`.
