#!/bin/bash -e

# Debian trixie forbids system-wide pip installs (PEP 668), so the Navio2
# Python packages go into a venv that can also see the apt-installed modules
# (spidev, smbus, lxml, coloredlogs...).
install -d "${ROOTFS_DIR}/opt/navio2"
install -m 644 files/requirements.txt "${ROOTFS_DIR}/opt/navio2/requirements.txt"
install -m 644 files/navio2-venv.sh "${ROOTFS_DIR}/etc/profile.d/navio2-venv.sh"

on_chroot << EOF
python3 -m venv --system-site-packages /opt/navio2/venv
/opt/navio2/venv/bin/pip install --no-cache-dir -r /opt/navio2/requirements.txt
EOF
