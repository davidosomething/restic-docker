# restic-docker

This is a fork of @csumpter's [restic-docker](https://github.com/csumpter/restic-docker).
I'll be maintaining this version for my own use.

## Usage

### Docker Compose

A hardened example is provided in [`docker-compose.yaml`](docker-compose.yaml),
following the
[OWASP Docker Security](https://cheatsheetseries.owasp.org/cheatsheets/Docker_Security_Cheat_Sheet.html)
guidelines: the container runs as root so it can read every file you point
it at (including root-owned files), but all capabilities are dropped and
the root filesystem is read-only.

To use it:

1. Create a `.env` file next to the compose file with at least
   `RESTIC_REPOSITORY` and `RESTIC_PASSWORD` (plus `B2_ACCOUNT_ID` /
   `B2_ACCOUNT_KEY` if using Backblaze B2).
2. `docker compose up -d`

> **Note for rootless podman users:** even running as root, a rootless
> container can only read files owned by your user on the host (the kernel
> maps container root to your host user). Backing up host-root-owned files
> requires rootful docker.

### Environment Variables

- [REQUIRED] `RESTIC_REPOSITORY` - the location of your restic repository. For
  [BackBlaze B2](https://www.backblaze.com/b2/cloud-storage.html) that would
  be `b2:<bucket-name>:/`
- [REQUIRED] `RESTIC_PASSWORD` - repository password
- [OPTIONAL] `BACKUP_CRON` - default value is `0 1 * * *`
- [OPTIONAL] `RESTIC_BACKUP_ARGS` - example: `-o b2.connections=20`
    - See the full list of options in the restic docs.
- [OPTIONAL] `FORGET_CRON` - example: `1 3 * * 0`
- [OPTIONAL] `RESTIC_FORGET_ARGS` - example: `--keep-last 7` or `--keep-last
  7 --prune` if you wish to perform a prune operation at the same time.
- [OPTIONAL] `PRUNE_CRON` - example: `1 3 * * 1`
- [OPTIONAL] `RESTIC_TAG` - default value is `latest`
- [OPTIONAL] `TZ`
  [timezone](https://en.wikipedia.org/wiki/List_of_tz_database_time_zones),
  default is `America/New_York`. Set this value if you want your log entries
  to have the relevant time in them.
- [OPTIONAL] `GOTIFY` - URL with token, e.g.
  `http://mygotify/message?token=abc123`. Will POST to this URL with a message
  on successful backups.
- [OPTIONAL] `WEBHOOK_SUCCESS` - Webhook URL endpoint for backup notifications.
  When configured along with `WEBHOOK_TOKEN`, a POST request will be sent after
  each backup operation with URL parameters: `?success={true|false}&error={error_message}&duration={duration}`.
- [OPTIONAL] `WEBHOOK_TOKEN` - Bearer token for webhook authentication. Used in
  the `Authorization: Bearer <token>` header when calling `WEBHOOK_SUCCESS`.

#### Backblaze B2 Setup

- [REQUIRED] `B2_ACCOUNT_ID`
- [REQUIRED] `B2_ACCOUNT_KEY`

### Mounting your data

- Mount all folders to the `/data` folder on the container.
- The container runs as root so it can read files regardless of their
  permissions (subject to the rootless podman limitation above). Mounting
  `/data` read-only is recommended since restic only reads from it.
- If some files cannot be read, the backup is still saved, but reported as
  failed: a warning is logged and the webhook receives
  `success=false` with the error `backup incomplete: some files could not
  be read`.

## Credit

Based off work in:

- [csumpter/restic-docker](https://github.com/csumpter/restic-docker)
- [lobaro/restic-backup-docker](https://github.com/lobaro/restic-backup-docker)
