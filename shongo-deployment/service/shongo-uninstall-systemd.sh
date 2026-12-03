#!/bin/bash
#
# Remove systemd units of one Shongo instance (rollback of shongo-install-systemd.sh).
#
#   shongo-uninstall-systemd.sh [--instance NAME] [--root DIR]
#
# Stops and disables the instance, removes its units and reloads systemd.
# /etc/default/NAME and the logs are kept. Old init.d scripts (if any) are
# used by systemd again; make them executable if they were disabled by chmod -x.
#

set -e

INSTANCE="shongo"
ROOT=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --instance) INSTANCE="$2"; shift 2 ;;
        --root)     ROOT="${2%/}"; shift 2 ;;
        *) echo "Unknown argument '$1'." >&2; exit 2 ;;
    esac
done
if [[ ! "$INSTANCE" =~ ^[a-zA-Z0-9_-]+$ ]]; then
    echo "Invalid instance name '$INSTANCE'." >&2; exit 2
fi

UNIT_DIR="$ROOT/etc/systemd/system"
SERVICES=()
for NAME in controller connector client-web; do
    if [[ -f "$UNIT_DIR/$INSTANCE-$NAME.service" ]]; then
        SERVICES+=("$INSTANCE-$NAME.service")
    fi
done
TARGET="$INSTANCE.target"
if [[ ${#SERVICES[@]} -eq 0 ]] && [[ ! -f "$UNIT_DIR/$TARGET" ]]; then
    echo "No systemd units of instance '$INSTANCE' found in $UNIT_DIR."
    exit 0
fi

if [[ -z "$ROOT" ]]; then
    # Only the target is enabled (it pulls in the services). Never "systemctl disable" the
    # services: they have the names of the init.d scripts, so systemd would also run
    # "update-rc.d disable" on the old scripts and break the rollback.
    if [[ -f "$UNIT_DIR/$TARGET" ]]; then
        systemctl disable "$TARGET"
    fi
    systemctl stop "$TARGET" "${SERVICES[@]}"
fi
UNITS=("${SERVICES[@]}")
if [[ -f "$UNIT_DIR/$TARGET" ]]; then
    UNITS+=("$TARGET")
fi
for UNIT in "${UNITS[@]}"; do
    rm -f "$UNIT_DIR/$UNIT"
    echo "Removed $UNIT_DIR/$UNIT."
done
if [[ -z "$ROOT" ]]; then
    systemctl daemon-reload
fi

cat <<EOF

To go back to the init.d scripts (if they exist):
    chmod +x /etc/init.d/<old-scripts>
    systemctl daemon-reload
    /etc/init.d/<old-script> start
EOF
