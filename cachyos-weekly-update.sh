#!/usr/bin/env bash
# cachyos-weekly-update.sh
# Run CachyOS' updater with a 7-day cooldown to reduce accidental too-frequent updates.

set -euo pipefail

COOLDOWN_SECONDS=$((7 * 24 * 60 * 60))
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/cachyos-weekly-update"
STAMP_FILE="$STATE_DIR/last-success"
UPDATER_CMD=(cachyos-update)

usage() {
  cat <<'USAGE'
Usage: cachyos-weekly-update.sh [--force] [--status] [--reset] [--dry-run] [--] [extra updater args...]

Runs `cachyos-update` only if the last successful run was at least 7 days ago.

Options:
  --force    ignore cooldown and run now
  --status   show last successful update and remaining cooldown, then exit
  --reset    forget the last successful update timestamp, then exit
  --dry-run  print what would happen without running the updater
  --help     show this help

Any arguments after `--` are passed to `cachyos-update`.
Examples:
  cachyos-weekly-update.sh
  cachyos-weekly-update.sh --status
  cachyos-weekly-update.sh --force
  cachyos-weekly-update.sh -- --noconfirm
USAGE
}

force=0
status=0
reset=0
dry_run=0
extra_args=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --force) force=1; shift ;;
    --status) status=1; shift ;;
    --reset) reset=1; shift ;;
    --dry-run) dry_run=1; shift ;;
    --help|-h) usage; exit 0 ;;
    --) shift; extra_args+=("$@"); break ;;
    *) extra_args+=("$1"); shift ;;
  esac
done

now=$(date +%s)

format_duration() {
  local seconds=$1
  local days=$((seconds / 86400))
  local hours=$(((seconds % 86400) / 3600))
  local mins=$(((seconds % 3600) / 60))
  printf '%dd %dh %dm' "$days" "$hours" "$mins"
}

read_last_success() {
  if [[ -f "$STAMP_FILE" ]]; then
    local ts
    ts=$(<"$STAMP_FILE")
    if [[ "$ts" =~ ^[0-9]+$ ]]; then
      printf '%s\n' "$ts"
      return 0
    fi
    printf 'Warning: ignoring invalid timestamp in %s\n' "$STAMP_FILE" >&2
  fi
  printf '0\n'
}

print_status() {
  local last=$1
  if (( last == 0 )); then
    printf 'No previous successful run recorded. Update is allowed.\n'
    return
  fi

  local elapsed=$((now - last))
  if (( elapsed < 0 )); then
    printf 'Last successful run timestamp is in the future; update is blocked unless --force is used.\n'
    return
  fi

  printf 'Last successful run: %s\n' "$(date -d "@$last" '+%Y-%m-%d %H:%M:%S %Z' 2>/dev/null || date -r "$last" '+%Y-%m-%d %H:%M:%S %Z')"
  printf 'Elapsed: %s\n' "$(format_duration "$elapsed")"

  if (( elapsed >= COOLDOWN_SECONDS )); then
    printf 'Cooldown complete. Update is allowed.\n'
  else
    printf 'Cooldown remaining: %s\n' "$(format_duration $((COOLDOWN_SECONDS - elapsed)))"
  fi
}

mkdir -p "$STATE_DIR"

if (( reset )); then
  rm -f "$STAMP_FILE"
  printf 'Reset complete: forgot last successful update timestamp.\n'
  exit 0
fi

last_success=$(read_last_success)
elapsed=$((now - last_success))

if (( status )); then
  print_status "$last_success"
  exit 0
fi

if (( ! force && last_success > 0 && elapsed < COOLDOWN_SECONDS )); then
  printf 'Skipping CachyOS update: one-week cooldown is still active.\n'
  print_status "$last_success"
  printf 'Use --force to update anyway, or --reset to forget the timestamp.\n'
  exit 0
fi

if ! command -v "${UPDATER_CMD[0]}" >/dev/null 2>&1; then
  printf 'Error: %s was not found in PATH. This script is intended for CachyOS.\n' "${UPDATER_CMD[0]}" >&2
  exit 127
fi

printf 'Cooldown OK. Running: %q' "${UPDATER_CMD[@]}"
for arg in "${extra_args[@]}"; do
  printf ' %q' "$arg"
done
printf '\n'

if (( dry_run )); then
  printf 'Dry run only: updater not executed and timestamp not changed.\n'
  exit 0
fi

if "${UPDATER_CMD[@]}" "${extra_args[@]}"; then
  date +%s > "$STAMP_FILE"
  printf 'CachyOS update completed. Cooldown timestamp saved at %s.\n' "$STAMP_FILE"
else
  rc=$?
  printf 'CachyOS update failed with exit code %d. Timestamp was not changed, so you can retry.\n' "$rc" >&2
  exit "$rc"
fi
