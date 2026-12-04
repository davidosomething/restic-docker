#!/bin/bash

set -e

source "$(dirname "$0")/util.bash"

__log "[INFO] Starting container ..."
__log "[INFO] Backup cron schedule is set to: ${BACKUP_CRON}"
{
  echo "PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
  echo "${BACKUP_CRON} /usr/local/bin/backup.bash >>/var/log/cron.log 2>&1"
} >/var/spool/cron/crontabs/root

if [ -n "${FORGET_CRON}" ]; then
  __log "[INFO] Forget cron schedule is set to: ${FORGET_CRON}"
  echo "${FORGET_CRON} /usr/local/bin/forget.bash >>/var/log/cron.log 2>&1" >>/var/spool/cron/crontabs/root
fi

if [ -n "${PRUNE_CRON}" ]; then
  __log "[INFO] Prune cron schedule is set to: ${PRUNE_CRON}"
  echo "${PRUNE_CRON} /usr/local/bin/prune.bash >>/var/log/cron.log 2>&1" >>/var/spool/cron/crontabs/root
fi

# The log file lives on a tmpfs when the container runs with a read-only
# root filesystem, so make sure it exists before tail starts reading it.
touch /var/log/cron.log

__log "[INFO] Timezone is set to: ${TZ}"
__log "[INFO] Starting cron service"
crond && __log "[INFO] Cron service started successfully"

__log "[INFO] Checking restic repository status ..."
restic snapshots || {
  __log "[INFO] Repository is not initialized"
  if ! res=$(restic init 2>&1); then
    __log "[ERROR] Failed to initialize repo"
    __log "[ERROR] ${res}"
    __notify "failed to init repo" "$res"
    exit 1
  fi
  __log "[INFO] Repo initialized"
}
__log "[INFO] Container started"
__notify "container started" "$(restic version)"

# run Dockerfile CMD, which should run indefinitely (container may restart on
# exit)
exec "$@"
