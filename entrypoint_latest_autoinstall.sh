#!/bin/sh
set -e

# install nfqws
if [ ! -d /opt/zapret ]; then
  echo "Installing NFQWS"
  sleep 1
  cd /opt
  RELEASE_URL=$(
      wget -qO- https://api.github.com/repos/bol-van/zapret/releases/latest |
      grep '"browser_download_url"' |
      grep -E 'zapret-v[0-9.]+\.zip"' |
      sed -E 's/.*"browser_download_url": *"([^"]+)".*/\1/' |
      head -n 1
    )
  [ -n "$RELEASE_URL" ] || { echo "Failed to get release URL"; exit 1; }
  FILE_NAME=$(basename "$RELEASE_URL")
  wget -O "$FILE_NAME" "$RELEASE_URL"
  ZIP_FILE=$(ls zapret-v*.zip | head -n 1)
  unzip "$ZIP_FILE" > /dev/null 2>&1
  EXTRACTED_DIR=$(unzip -l "$ZIP_FILE" | awk '{print $4}' | grep '/$' | head -n 1 | cut -d/ -f1)
  rm -rf "$ZIP_FILE"
  mv "$EXTRACTED_DIR" zapret
  cd zapret
  chmod +x *.sh
  ./install_bin.sh
  BIN_DIR="/opt/zapret/binaries"
  LINK="/opt/zapret/nfq/nfqws"
  TARGET=$(readlink "$LINK")
  KEEP_DIR=$(basename "$(dirname "$TARGET")")
  echo "Keeping binaries directory: $KEEP_DIR"
  cd "$BIN_DIR"
  for dir in *; do \
      [ "$dir" = "$KEEP_DIR" ] && continue; \
      [ -d "$dir" ] || continue; \
      echo "Removing unused binaries: $dir"; \
      rm -rf "$dir"; \
  done
fi

# set default config
if [ ! -f /opt/zapret/config ]; then
    echo "Set default config NFQWS"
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
