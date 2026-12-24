FROM ubuntu:26.04
RUN apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
    mmdebstrap ca-certificates ubuntu-keyring squashfs-tools xorriso mtools dosfstools librsvg2-bin \
    grub-pc-bin grub-efi-amd64-bin grub-efi-amd64-signed shim-signed grub-common fonts-unifont rsync zstd && rm -rf /var/lib/apt/lists/*
