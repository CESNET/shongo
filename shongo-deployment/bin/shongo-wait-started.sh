#!/bin/bash
#
# Readiness check for the systemd units (replaces BIN_STARTED waiting of the init scripts).
#
#   shongo-wait-started.sh record <log-file>
#       ExecStartPre: remember the current size of the log file.
#   shongo-wait-started.sh wait <log-file> <marker>
#       ExecStartPost: wait until <marker> appears in the log file after the
#       remembered offset. Fails when the main process exits first.
#       The overall time limit is the unit's TimeoutStartSec.
#
# Only lines written by the current start are searched, so a marker left in the
# (append-only) log by a previous start is not matched.
#

MODE="$1"
LOG_FILE="$2"
MARKER="$3"

if [[ -z "$RUNTIME_DIRECTORY" ]]; then
    echo "RUNTIME_DIRECTORY is not set (RuntimeDirectory= missing in the unit?)" >&2
    exit 1
fi
OFFSET_FILE="$RUNTIME_DIRECTORY/log.offset"

file_size()
{
    stat -c %s "$1" 2>/dev/null || echo 0
}

case "$MODE" in
    record)
        file_size "$LOG_FILE" > "$OFFSET_FILE"
        ;;
    wait)
        if [[ -z "$MARKER" ]]; then
            echo "Usage: $0 wait <log-file> <marker>" >&2
            exit 2
        fi
        OFFSET=$(cat "$OFFSET_FILE" 2>/dev/null || echo 0)
        while true; do
            # The log was truncated (e.g., logrotate copytruncate): search it whole
            if (( $(file_size "$LOG_FILE") < OFFSET )); then
                OFFSET=0
            fi
            if tail -c +$((OFFSET + 1)) "$LOG_FILE" 2>/dev/null | grep -qF "$MARKER"; then
                exit 0
            fi
            if [[ -n "$MAINPID" ]] && ! kill -0 "$MAINPID" 2>/dev/null; then
                echo "Process $MAINPID exited before '$MARKER' was logged." >&2
                exit 1
            fi
            sleep 1
        done
        ;;
    *)
        echo "Usage: $0 <record|wait> <log-file> [marker]" >&2
        exit 2
        ;;
esac
