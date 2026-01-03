#!/bin/sh
set -e

# set default config
if [ ! -f /opt/zapret/config ]; then
    cp /opt/zapret/config.default /opt/zapret/config
    sed -i 's/^NFQWS_ENABLE=.*/NFQWS_ENABLE=1/' /opt/zapret/config
    sed -i 's/^[#]*FWTYPE=.*/FWTYPE=nftables/' /opt/zapret/config
fi

nft add table ip nat
nft add chain ip nat postrouting { type nat hook postrouting priority 100 \; }
nft add rule ip nat postrouting masquerade

if [ $# -gt 0 ]; then
  exec "$@"
else
  echo "NFQWS $(/opt/zapret/nfq/nfqws --version)"
  /opt/zapret/init.d/sysv/zapret start
  exec sleep infinity
fi
