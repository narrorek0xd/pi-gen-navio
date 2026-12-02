#!/bin/bash -e

# RCIO co-processor driver (PWM outputs, RC input, ADC, GPIO).
# Emlid only ships it as an armhf/buster package, so build it with DKMS
# from source, patched for current kernels.

RCIO_VERSION="1.0.0"
SRC_DIR="${ROOTFS_DIR}/usr/src/rcio-${RCIO_VERSION}"

rm -rf "${SRC_DIR}"
git clone --quiet "${RCIO_DKMS_REPO}" "${SRC_DIR}"
git -C "${SRC_DIR}" -c advice.detachedHead=false checkout --quiet "${RCIO_DKMS_REF}"
rm -rf "${SRC_DIR}/.git"
patch -d "${SRC_DIR}" -p1 --no-backup-if-mismatch < files/0001-Port-to-Linux-6.x.patch

# Build for every kernel that has headers installed (rpi-v8, rpi-2712, rpi-v8-rt).
# dkms would otherwise target the build host's running kernel.
on_chroot << EOF
dkms remove "rcio/${RCIO_VERSION}" --all >/dev/null 2>&1 || true
dkms add "rcio/${RCIO_VERSION}"
for kdir in /lib/modules/*; do
	kver="\$(basename "\${kdir}")"
	if [ -e "\${kdir}/build" ]; then
		dkms install "rcio/${RCIO_VERSION}" -k "\${kver}"
	fi
done
EOF
