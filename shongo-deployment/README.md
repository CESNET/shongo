# Runtime directory of Shongo

This directory can contain runtime files for Shongo components.

## Installation (systemd)

Install systemd units for an instance (run as root from the instance's checkout):

    service/shongo-install-systemd.sh --instance NAME shongo-controller shongo-connector shongo-client-web

Optional JVM settings. They are stored on the server in `/etc/default/NAME` as `JAVA=...` and
`JAVA_OPTS=...`. To change them later, edit `/etc/default/NAME` directly and run `systemctl restart NAME.target`
(re-running the installer does not overwrite an existing file):

* `--java <path to java binary>` (default: `java` found in `PATH` at install time)
* `--java-opts "<JVM options>"` (default: `-Dfile.encoding=UTF-8`; when set, it replaces
  the default, so include `-Dfile.encoding=UTF-8` yourself)

For instance `NAME` (default `shongo`) this creates:

* `/etc/systemd/system/NAME-{controller,connector,client-web}.service`
* `/etc/systemd/system/NAME.target` to start/stop/restart the whole instance
* `/etc/default/NAME` with `JAVA` and `JAVA_OPTS` (kept if it already exists)

Console output of each component is appended to `/var/log/NAME/NAME-<component>.log`
(as with the init.d scripts); log4j logs stay in `log/` of this directory.
systemd's own messages (start, stop, exit codes, restarts) are in `journalctl -u NAME-<component>`.
A unit is started once its "... successfully started" line is logged; a crashed component
is restarted after 10 seconds.

Usage:

    systemctl enable --now NAME.target      # start now and on boot
    systemctl restart NAME.target           # restart all components of the instance
    systemctl restart NAME-controller       # restart one component
    systemctl kill -s KILL NAME-controller  # former "force-stop"

Enable or disable only `NAME.target`, never the individual services: while an init.d script
with the same name exists, `systemctl enable/disable NAME-controller` also runs `update-rc.d`
on that old script.

### Migration from init.d scripts

The units have the same names as the init.d scripts, so systemd prefers them and the
scripts can stay in place for rollback. For each instance:

1. `service/shongo-install-systemd.sh --instance NAME ...` (nothing is started yet)
2. Stop the instance the old way, e.g. `/etc/init.d/NAME stop` (must be done before step 3)
3. `systemctl enable --now NAME.target` and check `systemctl status 'NAME-*'`, `bin/shongo-check.sh`
4. `chmod -x /etc/init.d/NAME*` so the old scripts cannot start a second copy outside systemd

Rollback: `service/shongo-uninstall-systemd.sh --instance NAME`, `chmod +x /etc/init.d/NAME*`,
`systemctl daemon-reload` and start the old scripts.

## Installation (init.d, deprecated)

To install Shongo use the following command:

    service/shongo-install.sh shongo-controller shongo-connector shongo-client-web

To uninstall Shongo use the following command:

    service/shongo-uninstall.sh

## Configuration

Create the following configuration files to configure Shongo components:

* <code>shongo-client-cli.cfg.xml</code> to configure Command-Line Client
* <code>shongo-client-web.cfg.xml</code> to configure Web Interface
* <code>shongo-client-connector.cfg.xml</code> to configure connectors
* <code>shongo-client-connector.auth.xml</code> to configure authentication of connectors
* <code>shongo-client-controller.auth.xml</code> to configure Controller

## Tools

Use the following command to run Command-Line Client:

    bin/shongo-client-cli.sh

Use the following command to check status of Shongo component (useful for Nagios NRPE plugin):

    bin/shongo-check.sh [shongo-connector|shongo-controller|shongo-client-web]
