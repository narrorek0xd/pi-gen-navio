#!/bin/bash -e

install -m 644 files/navio.conf "${ROOTFS_DIR}/etc/modules-load.d/navio.conf"

rm -f "${ROOTFS_DIR}/etc/motd"
