#!/bin/sh

if [ ! -f /opt/zapret/.installed ]; then
    cd /srv
    ZIP_FILE=$(ls zapret-v*.zip | head -n 1)
    unzip "$ZIP_FILE" > /dev/null 2>&1
    EXTRACTED_DIR=$(unzip -l "$ZIP_FILE" | awk '{print $4}' | grep '/$' | head -n 1 | cut -d/ -f1)
    rm -rf "$ZIP_FILE"
    cd "$EXTRACTED_DIR"
    chmod +x install_bin.sh install_easy.sh
    ./install_bin.sh
    # Опции автоматизации (можно переопределить через переменные окружения)
    # Y/N ответы: Y = да, N = нет; пустая строка = нажатие Enter (выбор по умолчанию)
    ANSWER_CONTINUE="${ANSWER_CONTINUE:-Y}"
    ANSWER_COPY="${ANSWER_COPY:-Y}"
    ANSWER_FIREWALL="${ANSWER_FIREWALL:-}"
    ANSWER_IPV6="${ANSWER_IPV6:-N}"
    ANSWER_OFFLOAD="${ANSWER_OFFLOAD:-}"
    ANSWER_FILTERING="${ANSWER_FILTERING:-}"
    ANSWER_TPWS_SOCKS="${ANSWER_TPWS_SOCKS:-N}"
    ANSWER_TPWS_TRANS="${ANSWER_TPWS_TRANS:-N}"
    ANSWER_NFQWS="${ANSWER_NFQWS:-Y}"
    ANSWER_EDIT_OPTS="${ANSWER_EDIT_OPTS:-N}"
    ANSWER_LAN="${ANSWER_LAN:-}"
    ANSWER_WAN="${ANSWER_WAN:-}"

    export ANSWER_CONTINUE ANSWER_COPY ANSWER_FIREWALL ANSWER_IPV6 ANSWER_OFFLOAD ANSWER_FILTERING ANSWER_TPWS_SOCKS ANSWER_TPWS_TRANS ANSWER_NFQWS ANSWER_EDIT_OPTS ANSWER_LAN ANSWER_WAN

    EXPECT_SCRIPT="./zapret_install.exp"
    cat > "$EXPECT_SCRIPT" <<EOF
#!/usr/bin/expect -f
set timeout -1

spawn /srv/$EXTRACTED_DIR/install_easy.sh

expect {
    -re ".*do you want to continue.*\\(Y/N\\).*" {
        send "$::env(ANSWER_CONTINUE)\r"
        exp_continue
    }
    -re ".*do you want the installer to copy it for you.*\\(Y/N\\).*" {
        send "$::env(ANSWER_COPY)\r"
        exp_continue
    }
    -re ".*select firewall type.*" {
        send "$::env(ANSWER_FIREWALL)\r"
        exp_continue
    }
    -re ".*enable ipv6 support.*\\(Y/N\\).*" {
        send "$::env(ANSWER_IPV6)\r"
        exp_continue
    }
    -re ".*select flow offloading.*" {
        send "$::env(ANSWER_OFFLOAD)\r"
        exp_continue
    }
    -re ".*select filtering.*" {
        send "$::env(ANSWER_FILTERING)\r"
        exp_continue
    }
    -re ".*enable tpws socks mode.*\\(Y/N\\).*" {
        send "$::env(ANSWER_TPWS_SOCKS)\r"
        exp_continue
    }
    -re ".*enable tpws transparent mode.*\\(Y/N\\).*" {
        send "$::env(ANSWER_TPWS_TRANS)\r"
        exp_continue
    }
    -re ".*enable nfqws.*\\(Y/N\\).*" {
        send "$::env(ANSWER_NFQWS)\r"
        exp_continue
    }
    -re ".*do you want to edit the options.*\\(Y/N\\).*" {
        send "$::env(ANSWER_EDIT_OPTS)\r"
        exp_continue
    }
    -re ".*LAN interface.*" {
        send "$::env(ANSWER_LAN)\r"
        exp_continue
    }
    -re ".*WAN interface.*" {
        send "$::env(ANSWER_WAN)\r"
        exp_continue
    }
    -re ".*press enter to continue.*" {
        send "\r"
        exp_continue
    }
    eof {
        # завершение
    }
    timeout {
        puts "ОШИБКА: ожидание таймаута"
        exit 1
    }
}
EOF

    chmod +x "$EXPECT_SCRIPT"
    echo "Start autoinstaller (expect)..."
    ./"$EXPECT_SCRIPT"

    rm -rf /srv/*
    touch /opt/zapret/.installed
fi

ETH_IFACE=$(ip -o link show | awk -F': ' '/link\/ether/ {print $2}' | cut -d'@' -f1 | head -n1)

nft add table ip nat
nft add chain ip nat postrouting { type nat hook postrouting priority 100 \; }
nft add rule ip nat postrouting oifname "$ETH_IFACE" masquerade

if [ $# -gt 0 ]; then
  exec "$@"
else
  /opt/zapret/init.d/sysv/zapret start
  sleep infinity
fi
