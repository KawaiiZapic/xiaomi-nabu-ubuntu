#!/bin/sh

function setup_device() {
  # Create rootfs & esp
  truncate -s 2560M rootfs.btrfs.raw
  truncate -s 128M esp.fat32.raw
  mkfs.btrfs rootfs.btrfs.raw
  mkfs.vfat -F32 esp.fat32.raw

  # Mount
  mkdir rootfs
  mount -o loop,compress,noatime rootfs.btrfs.raw rootfs
  mkdir -p rootfs/boot/efi
  mount -o loop esp.fat32.raw rootfs/boot/efi
}

function setup_rootfs() {
  curl https://cdimage.ubuntu.com/ubuntu-base/releases/$VERSION/release/ubuntu-base-$VERSION-base-arm64.tar.gz | tar -xzC rootfs
  mount --bind /dev rootfs/dev
  mount --bind /dev/pts rootfs/dev/pts
  mount --bind /proc rootfs/proc
  mount --bind /sys rootfs/sys
}

function setup_apt_cache() {
  mkdir -p ../apt-cache
  mkdir -p rootfs/var/cache/apt
  mount --bind ../apt-cache rootfs/var/cache/apt
}

function setup_dns_hosts() {
  echo "nameserver 1.1.1.1" > rootfs/etc/resolv.conf
  echo "xiaomi-nabu" > rootfs/etc/hostname
  echo "127.0.0.1 localhost
  127.0.1.1 xiaomi-nabu" > rootfs/etc/hosts
  echo "PARTLABEL=linux / btrfs defaults,compress,noatime,x-systemd.growfs 0 1
  PARTLABEL=esp /boot/efi vfat umask=0077 0 1" > rootfs/etc/fstab
}

function modify_files() {
  # run initial-setup
  mkdir -p rootfs/var/lib/gdm
  touch rootfs/var/lib/gdm/run-initial-setup

  # Disable pd-mapper check
  sed -i '/ConditionKernelVersion/d' rootfs/lib/systemd/system/pd-mapper.service
}

function setup_qemu() {
  if uname -m | grep -q aarch64; then
    echo "skip qemu install for arm64"
  else
    wget https://github.com/multiarch/qemu-user-static/releases/download/v7.2.0-1/qemu-aarch64-static
    install -m755 qemu-aarch64-static rootfs/

    echo ':aarch64:M::\x7fELF\x02\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\xb7:\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff\xfe\xff\xff:/qemu-aarch64-static:' | tee /proc/sys/fs/binfmt_misc/register
    #ldconfig.real abi=linux type=dynamic
    echo ':aarch64ld:M::\x7fELF\x02\x01\x01\x03\x00\x00\x00\x00\x00\x00\x00\x00\x03\x00\xb7:\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff\xff\xfe\xff\xff:/qemu-aarch64-static:' | tee /proc/sys/fs/binfmt_misc/register
  fi
}

function clean_qemu() {
  if uname -m | grep -q aarch64; then
    echo "skip qemu install for arm64"
  else
    echo -1 | tee /proc/sys/fs/binfmt_misc/aarch64
    echo -1 | tee /proc/sys/fs/binfmt_misc/aarch64ld
    rm rootfs/qemu-aarch64-static
    rm qemu-aarch64-static
  fi
}

function copy_boot() {
  mkdir boot
  cp rootfs/boot/efi/EFI/ubuntu/*.efi ./boot
  cp rootfs/boot/vmlinuz-* ./boot
  cp rootfs/boot/initrd.img-* ./boot
  cp rootfs/boot/config-* ./boot
}

function clean_device() {
  # Clean up
  umount rootfs/sys
  umount rootfs/proc
  umount rootfs/dev/pts
  umount rootfs/dev
  umount rootfs/boot/efi
  umount rootfs/var/cache/apt
  umount rootfs
  # 
  # rm -r ../apt-cache
  rm -d rootfs
}