# Runtime directory of Shongo

This directory can contain runtime files for Shongo components.

## Installation (systemd)

Install systemd units for an instance (run as root from the instance's checkout):

    service/shongo-install-systemd.sh --instance NAME shongo-controller shongo-connector shongo-client-web

Optional JVM settings. They are stored on the server in `/etc/default/NAME` as `JAVA=...` and
`JAVA_OPTS=...`. To change them later, edit `/etc/default/NAME` directly and run `service NAME restart`
(re-running the installer does not overwrite an existing file):

* `--java <path to java binary>` (default: `java` found in `PATH` at install time)
* `--java-opts "<JVM options>"` (default: `-Dfile.encoding=UTF-8`; when set, it replaces
  the default, so include `-Dfile.encoding=UTF-8` yourself)

For instance `NAME` (default `shongo`) this creates:

* `/etc/systemd/system/NAME-{controller,connector,client-web}.service`, one per component
* `/etc/systemd/system/NAME.service` for the whole instance (like the old `/etc/init.d/NAME`),
  enabled for boot
* `/etc/default/NAME` with `JAVA` and `JAVA_OPTS` (kept if it already exists)

Console output of each component is appended to `/var/log/NAME/NAME-<component>.log`
(as with the init.d scripts); log4j logs stay in `log/` of this directory.
systemd's own messages (start, stop, exit codes, restarts) are in `journalctl -u NAME-<component>`.
A unit is started once its "... successfully started" line is logged; a crashed component
is restarted after 10 seconds.

Usage (`service X ...` and `systemctl ... X` are equivalent):

    service NAME start|stop|restart|status            # whole instance
    service NAME-controller start|stop|restart|status # one component
    systemctl kill -s KILL NAME-controller            # former "force-stop"

The unit names are the same as the init.d scripts, so while those scripts exist, run
`systemctl enable/disable` only with `SYSTEMCTL_SKIP_SYSV=1`; otherwise systemctl also runs
`update-rc.d` on the old scripts.

### Migration from init.d scripts

The old scripts stay in place for rollback; systemd prefers the units with the same names.
For each instance:

1. Stop it the old way: `service NAME stop` (the installer refuses to run while it is running)
2. `service/shongo-install-systemd.sh --instance NAME ...`
3. `service NAME start`, then check `systemctl status NAME NAME-controller ...` and `bin/shongo-check.sh`
4. `chmod -x /etc/init.d/NAME /etc/init.d/NAME-controller ...` so the old scripts cannot be run
   directly and start a second copy outside systemd (list the files explicitly: `NAME*` for
   `shongo` would also match `shongo-ceitec*`)

Rollback: `service/shongo-uninstall-systemd.sh --instance NAME`, `chmod +x` the old scripts,
`systemctl daemon-reload` and `service NAME start`.

systemd 258 and newer (check `systemctl --version`) no longer runs init.d scripts at all, so
there the units are the only way to run Shongo as a service and there is no rollback to init.d.
Migrate before upgrading a server to such a systemd version, otherwise Shongo does not start
after the upgrade.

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

    bin/shongo-check.sh [-c <controller-host>] [-s] [shongo-connector <agents>|shongo-controller|shongo-client-web]

Use `-s` when the controller's XML-RPC uses SSL (`<ssl-key-store>` in `<rpc>` of `shongo-controller.cfg.xml`).
