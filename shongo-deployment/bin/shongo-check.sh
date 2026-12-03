#!/bin/bash
#
# Check Shongo applications. Can be used in nagios NRPE plugin.
#
#   shongo-check.sh [-c <controller-host>] [-s] [shongo-controller|shongo-connector <agents>|shongo-client-web]
#
#   -c <host>   controller host (default: 127.0.0.1, with -s the fully qualified hostname,
#               so it matches the controller's SSL certificate, as shongo-client-cli does)
#   -s          connect to the controller over SSL (when <rpc> has <ssl-key-store> configured)
#

BIN=$(dirname $0)

CONTROLLER=""
SSL=""

function check_controller
{
    RESULT=$($BIN/shongo-client-cli.sh $SSL --connect $CONTROLLER --scripting --cmd "status" 2>&1)
    if echo $RESULT | grep -s '"status"\s*:\s*"AVAILABLE"' > /dev/null; then
        echo "OK (controller available at '$CONTROLLER' for domain '`echo $RESULT | sed -s 's/^.\+"name" : "\([^"]\+\)".\+$/\1/'`')"
        exit 0
    else
        echo "FAILED (controller not available at '$CONTROLLER')"
        echo $RESULT
        exit 2
    fi
}

function check_connector
{
    AGENTS=$(echo $1 | sed -s 's/,/ /g')
    RESULT=$($BIN/shongo-client-cli.sh $SSL --connect $CONTROLLER --scripting --cmd "list-connectors" 2>&1)
    if [[ $RESULT != *[* ]]; then
        echo "FAILED (controller not available at '$CONTROLLER')"
        echo $RESULT
        exit 2
    fi
    AGENTS_NOT_EXIST=""
    AGENTS_NOT_AVAILABLE=""
    AGENTS_AVAILABLE=""
    for AGENT in $AGENTS
    do
        if echo $RESULT | sed -s 's/}, {/\n/g' | grep "\"agent\" : \"$AGENT\"" > /dev/null; then
            STATUS=$(echo $RESULT | sed -s 's/}, {/\n/g' | grep "\"agent\" : \"$AGENT\""  | sed 's/^.*"status" : "\([^"]\+\)".*$/\1/g')
            if [ "$STATUS" = "AVAILABLE" ]; then
                if [ -n "$AGENTS_AVAILABLE" ]; then
                    AGENTS_AVAILABLE="$AGENTS_AVAILABLE, "
                fi
                AGENTS_AVAILABLE="$AGENTS_AVAILABLE$AGENT"
            else
                if [ -n "$AGENTS_NOT_AVAILABLE" ]; then
                    AGENTS_NOT_AVAILABLE="$AGENTS_NOT_AVAILABLE, "
                fi
                AGENTS_NOT_AVAILABLE="$AGENTS_NOT_AVAILABLE$AGENT"
            fi
        else
            if [ -n "$AGENTS_NOT_EXIST" ]; then
                AGENTS_NOT_EXIST="$AGENTS_NOT_EXIST, "
            fi
            AGENTS_NOT_EXIST="$AGENTS_NOT_EXIST$AGENT"
        fi
    done
    if [ -z "$AGENTS_NOT_EXIST" ] && [ -z "$AGENTS_NOT_AVAILABLE" ]; then
        echo "OK (available: [$AGENTS_AVAILABLE])"
        exit 0
    else
        echo "FAILED (available: [$AGENTS_AVAILABLE]; not-available: [$AGENTS_NOT_AVAILABLE]; not-exist: [$AGENTS_NOT_EXIST])"
        exit 2
    fi
}

function check_client_web
{
    echo TODO: check client web
    exit 3
}

OPTIND=0
while getopts "c:s" option; do
case $option in
    c)
        CONTROLLER=$OPTARG
        ;;
    s)
        SSL="-ssl"
        ;;
    esac
done
shift $(($OPTIND - 1))
if [[ -z "$CONTROLLER" ]]; then
    if [[ -n "$SSL" ]]; then
        CONTROLLER=$(hostname -f)
    else
        CONTROLLER=127.0.0.1
    fi
fi

case $1 in
    shongo-connector)
        check_connector $2
        ;;
    shongo-client-web)
        check_client_web
        ;;
    *)
        check_controller
        ;;
esac
