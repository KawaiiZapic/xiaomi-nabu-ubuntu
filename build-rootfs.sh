#!/bin/bash
set -e

if [ "$(id -u)" -ne 0 ]; then
  echo "root fs can only be built as root"
  exit 1
fi

source ./rootfs-function.sh

VERSION="24.04.3"

mkdir rootfs-dist

pushd rootfs-dist

setup_device

setup_rootfs

setup_apt_cache

if [ "${APT_USE_MIRROR}" = "1" ]; then
  echo "Replacing ubuntu mirror to ustc"
  chroot rootfs sed -i 's@//ports.ubuntu.com@//mirrors.ustc.edu.cn@g' /etc/apt/sources.list.d/ubuntu.sources
fi

setup_dns_hosts

setup_qemu

# Set environment for non-interactive install
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:\$PATH
export DEBIAN_FRONTEND=noninteractive

# Upgrade packages first
chroot rootfs apt-get update
chroot rootfs apt-get upgrade -y

# Install self-built packages
cp ../packages-dist/*.deb rootfs/tmp/
for package in $(ls rootfs/tmp/*.deb); do
  chroot rootfs apt-get install -y /tmp/$(basename $package)
done
rm rootfs/tmp/*.deb

# Unminimize
chroot rootfs apt-get install -y unminimize
chroot rootfs sh -c 'yes | unminimize'

# Install required packages for desktop
chroot rootfs apt-get install -y \
  rmtfs protection-domain-mapper tqftpserv \
  bash-completion command-not-found sudo ssh nano \
  language-pack-en ubuntu-desktop \
  btrfs-progs systemd-zram-generator

modify_files

clean_qemu

copy_boot

clean_device

popd