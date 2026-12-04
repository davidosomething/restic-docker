FROM alpine:3.21

LABEL org.opencontainers.image.title="restic-docker" \
      org.opencontainers.image.description="Automated restic backup container with scheduled backups, pruning, and forget operations" \
      org.opencontainers.image.source="https://github.com/davidosomething/restic-docker" \
      org.opencontainers.image.vendor="davidosomething"

# Every day at 01:00 by default
ENV TZ=America/New_York
ENV BACKUP_CRON="0 1 * * *"
ENV RESTIC_TAG=latest
ENV XDG_CACHE_HOME=/var/cache/restic

# WEBHOOK_SUCCESS and WEBHOOK_TOKEN are deliberately not declared as ENV:
# secret scanners (trivy DS-0031) flag secret-looking ENV names, and the
# scripts treat unset and empty identically.

# We're just using pre-built restic now
# Versions are unpinned because Alpine only serves the latest patch of each
# package in a release branch; pinned versions break on repo refreshes
# (hadolint DL3018). The alpine base image itself is pinned.
# hadolint ignore=DL3018
RUN apk add --no-cache bash ca-certificates curl restic tzdata

# Install the scripts.
COPY --chmod=0755 util.bash entrypoint.bash backup.bash prune.bash forget.bash /usr/local/bin/

# Writable runtime paths: cron log, backup source mount point, restic cache.
RUN mkdir -p /var/log /data /var/cache/restic \
    && touch /var/log/cron.log

# Runs as root by design: this is a backup container and must be able to
# read every file in the mounted data, including root-owned files
# (hadolint DL3002). Privileges are instead restricted at the container
# level (cap_drop ALL + only CAP_SETGID for crond, read-only rootfs) in
# docker-compose.yaml.
# hadolint ignore=DL3002
USER 0:0

# restic exits 0 on `snapshots` even when the repository has no snapshots,
# so the check greps the JSON output for a snapshot id instead.
HEALTHCHECK --interval=1h --timeout=10s --start-period=30s --retries=3 \
    CMD ["/bin/sh", "-c", "restic snapshots --json | grep -q '\"id\"'"]

ENTRYPOINT ["/bin/bash", "/usr/local/bin/entrypoint.bash"]
CMD ["tail", "-fn0", "/var/log/cron.log"]
