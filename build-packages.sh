#!/bin/bash

mkdir -p packages-dist

for package in $(ls packages); do
  if [ -f packages-dist/$package.deb ]; then
    echo "Warning: $package already exists, skipping..."
    continue
  fi
  echo "Building $package"
  mkdir packages-dist/$package
  cp -a packages/$package/* packages-dist/$package
  if [ -f packages-dist/$package/DEBIAN/build ]; then
    echo "Executing build script of $package"
    chmod +x packages-dist/$package/DEBIAN/build
    packages-dist/$package/DEBIAN/build
    if [ $? -ne 0 ]; then
      echo "Failed to build $package"
      exit 1
    fi
    rm packages-dist/$package/DEBIAN/build
  fi
  dpkg-deb --build --root-owner-group packages-dist/$package
done;