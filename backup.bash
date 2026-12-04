#!/bin/bash

set -e

source "$(dirname "$0")/util.bash"

__log "[INFO] Starting backup"
[ -n "$RESTIC_BACKUP_ARGS" ] && __log "[INFO] RESTIC_BACKUP_ARGS: ${RESTIC_BACKUP_ARGS}"

start=$(date +%s)
# shellcheck disable=SC2086
restic backup /data \
  ${RESTIC_BACKUP_ARGS} \
  --tag="${RESTIC_TAG}"
rc=$?
end="$(date +%s)"
elapsed="$(__humantime "$((end-start))")"

if [[ $rc == 0 ]]; then
  __log "[INFO] Backup succeeded after ${elapsed}"
  __notify "backup complete" "succeeded after ${elapsed}"
  __webhook_notify "true" ""
elif [[ $rc == 3 ]]; then
  # restic exit 3: the snapshot was saved, but some files could not be read.
  # Report it as a failure so skipped files are never silently missed.
  __log "[WARN] Backup completed after ${elapsed}, but some files could not be read"
  __notify "backup incomplete" "completed with unreadable files after ${elapsed}"
  __webhook_notify "false" "backup incomplete: some files could not be read"
  exit 1
else
  __log "[ERROR] Backup failed after ${elapsed}"
  __notify "backup failed" "failed after ${elapsed}"
  __webhook_notify "false" "backup failed"
  # Only unlock if the repository appears to be locked
  if restic list locks &>/dev/null && [ "$(restic list locks 2>/dev/null | wc -l)" -gt 0 ]; then
    __log "[INFO] Attempting to unlock repository"
    restic unlock
  fi
  exit 1
fi
