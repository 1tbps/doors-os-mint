# Doors OS base Mint: ambiente de build (o mesmo no computador e no GitHub Actions).
FROM ubuntu:26.04
ENV DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8
RUN apt-get update && apt-get install -y --no-install-recommends \
      squashfs-tools xorriso initramfs-tools-core cpio zstd xz-utils lz4 \
      ca-certificates wget gnupg gnu-coreutils \
    && rm -rf /var/lib/apt/lists/*
# o chroot do rust-coreutils quebra sem o /proc montado: usamos o do GNU (gnuchroot), antes no PATH
RUN ln -s /usr/sbin/gnuchroot /usr/local/sbin/chroot && command -v chroot | grep -q /usr/local/sbin/chroot
WORKDIR /doors
