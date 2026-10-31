# Build environment (OpenDingux Buildroot 2023.11 does not build with GCC 15 hosts).
#   docker build -t opendingux-hc-build --build-arg UID=$(id -u) --build-arg GID=$(id -g) docker/
#   docker run --rm -v $PWD:/src -w /src opendingux-hc-build ./build.sh
FROM debian:12
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    build-essential gcc-multilib g++-multilib bc bison flex rsync cpio unzip file wget curl ca-certificates \
    git python3 python3-setuptools libncurses-dev perl patch xz-utils zstd squashfs-tools gettext texinfo \
    libssl-dev mercurial subversion mtools dosfstools e2fsprogs zip fdisk locales \
 && rm -rf /var/lib/apt/lists/* \
 && sed -i 's/# en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen && locale-gen
ARG UID=1000
ARG GID=1000
RUN groupadd -g $GID builder && useradd -m -u $UID -g $GID builder
ENV LANG=en_US.UTF-8
USER builder
