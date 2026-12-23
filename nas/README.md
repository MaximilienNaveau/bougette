# The server as a Synology package

`nix build .#server-spk` builds `bougette-VERSION.spk`, a package for
Synology NAS running DSM 7 on 64-bit ARM (the user's DS418). Install it
with *Package Center → Manual Install*: DSM warns that it doesn't come
from Synology, which is expected.

- DSM runs it as its own unprivileged user (`conf/privilege`), with no
  access to the users' files.
- `scripts/start-stop-status` starts the server at boot on UDP port
  20299 (inside 16385-24575, the only ports the box forwards on its
  shared IPv4 address); its database and log are in `/var/packages/bougette/var`.
- To let someone in, on the NAS, as the package's user:

      sudo -u bougette /var/packages/bougette/target/bin/bougette-server \
        --db /var/packages/bougette/var/server.sqlite invite USERNAME
