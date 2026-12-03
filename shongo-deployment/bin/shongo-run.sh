#!/bin/bash
#
# Run a Shongo component in the foreground (used as ExecStart of the systemd units).
#
#   shongo-run.sh <shongo-controller|shongo-connector|shongo-client-web>
#
# The version of the jar is read from the root pom.xml, so a rebuild after
# "git pull" is picked up on the next restart without reinstalling the units.
#
# Environment (normally from /etc/default/<instance>):
#   JAVA        java binary (default: java from PATH)
#   JAVA_OPTS   extra JVM options (default: -Dfile.encoding=UTF-8)
#

COMPONENT="$1"
case "$COMPONENT" in
    shongo-controller|shongo-connector|shongo-client-web)
        ;;
    *)
        echo "Usage: $0 <shongo-controller|shongo-connector|shongo-client-web>" >&2
        exit 2
        ;;
esac

# Run from the deployment directory: configuration files and log4j "log/" are relative to it
cd "$(dirname "$0")/.." || exit 1
DEPLOYMENT_DIR="$(pwd)"

VERSION=$(sed -n 's/.*<shongo.version>\(.*\)<\/shongo.version>.*/\1/p' "$DEPLOYMENT_DIR/../pom.xml" | head -n 1)
if [[ -z "$VERSION" ]]; then
    echo "Cannot determine shongo.version from $DEPLOYMENT_DIR/../pom.xml" >&2
    exit 1
fi

JAR="$DEPLOYMENT_DIR/../$COMPONENT/target/$COMPONENT-$VERSION.jar"
if [[ ! -f "$JAR" ]]; then
    echo "Jar $JAR does not exist (was the project built?)" >&2
    exit 1
fi

JAVA="${JAVA:-java}"
JAVA_OPTS="${JAVA_OPTS:--Dfile.encoding=UTF-8}"

echo "Starting $COMPONENT $VERSION ($(date +%Y-%m-%dT%H:%M:%S))..."

# exec keeps the PID, so systemd supervises the java process directly
# shellcheck disable=SC2086
exec "$JAVA" $JAVA_OPTS -jar "$JAR" --daemon
