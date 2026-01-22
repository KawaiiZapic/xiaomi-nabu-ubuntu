## Ubuntu on Xiaomi Pad 5 (nabu)

### Build instructions
1. Ubuntu 24.04 host is required
2. Build device package: `./build-packages.sh`
3. Build rootfs: `sudo ./build-rootfs.sh`
4. result will be placed in rootfs-dist, `boot/` includes Unified Kernel Image `ubuntu-xxxx.efi`, regular kernel and initrd; rootfs.btrfs.raw is the rootfs

### Install instructions
1. Partition the device
2. Setup bootloader & boot manager, rEFInd is recommended [nabu-alarm/installation-guide](https://github.com/nabu-alarm/installation-guide/blob/main/guide/English/install.md)
3. Flash `rootfs.btrfs.raw` with fastboot: `fastboot flash linux rootfs.btrfs.raw`

### Boot with rEFInd
When rEFInd is installed, just copy `ubuntu-xxxx.efi` to `/EFI/ubuntu/`