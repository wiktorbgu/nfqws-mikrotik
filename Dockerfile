FROM alpine AS build

WORKDIR /tmp

RUN apk add --no-cache curl jq ca-certificates && \
    mkdir -p build/srv && \
    RELEASE_URL=$(curl -s https://api.github.com/repos/bol-van/zapret/releases/latest | \
    jq -r '.assets[] | select(.name | test("^zapret-v[0-9.]+\\.zip$")) | .browser_download_url') && \
    FILE_NAME=$(basename "$RELEASE_URL") && \
    curl -L "$RELEASE_URL" -o "build/srv/$FILE_NAME"

COPY entrypoint.sh build/

FROM alpine

COPY --from=build /tmp/build/ /

RUN apk add --no-cache nftables netcat-openbsd curl expect nano tzdata ca-certificates && \
    rm -vrf /var/cache/apk/* && \
    chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]