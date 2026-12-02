#!/bin/bash -e

# ArduPilot for Navio2, compiled natively inside the arm64 rootfs.
# Emlid's prebuilt ardupilot packages exist only for armhf/buster.
# NOTE: on an x86_64 build host this runs under qemu-user emulation and
# takes a long time; an arm64 build host is much faster.

if [ -z "${ARDUPILOT_VEHICLES}" ]; then
	log "ARDUPILOT_VEHICLES is empty, skipping ArduPilot"
	exit 0
fi

BUILD_DIR="/var/tmp/ardupilot"
BIN_DIR="${ROOTFS_DIR}${BUILD_DIR}/build/navio2/bin"

# Clone on the host (fast), build in the target (native arm64 toolchain and libraries)
rm -rf "${ROOTFS_DIR}${BUILD_DIR}"
git -c advice.detachedHead=false clone --quiet --depth 1 --branch "${ARDUPILOT_REF}" \
	--recurse-submodules --shallow-submodules --jobs 4 \
	"${ARDUPILOT_REPO}" "${ROOTFS_DIR}${BUILD_DIR}"

on_chroot << EOF
cd "${BUILD_DIR}"
./waf configure --board=navio2 --toolchain=native
./waf ${ARDUPILOT_VEHICLES}
EOF

BINARIES=()
for bin in "${BIN_DIR}"/*; do
	[ -x "${bin}" ] || continue
	BINARIES+=("$(basename "${bin}")")
	install -m 755 "${bin}" "${ROOTFS_DIR}/usr/bin/"
done

if [ "${#BINARIES[@]}" -eq 0 ]; then
	echo "ArduPilot build produced no binaries in ${BIN_DIR}"
	false
fi

# One service per vehicle, Emlid style: /etc/default/<binary> + <binary>.service,
# installed disabled. The services conflict with each other.
for binary in "${BINARIES[@]}"; do
	conflicts=""
	for other in "${BINARIES[@]}"; do
		[ "${other}" = "${binary}" ] || conflicts="${conflicts:+${conflicts} }${other}.service"
	done
	sed -e "s|@BINARY@|${binary}|g" -e "s|@VEHICLE@|${binary}|g" -e "s|@CONFLICTS@|${conflicts}|g" \
		files/ardupilot.service.in > "${ROOTFS_DIR}/etc/systemd/system/${binary}.service"
	chmod 644 "${ROOTFS_DIR}/etc/systemd/system/${binary}.service"
	if [ ! -e "${ROOTFS_DIR}/etc/default/${binary}" ]; then
		sed -e "s|@BINARY@|${binary}|g" files/ardupilot.default.in > "${ROOTFS_DIR}/etc/default/${binary}"
		chmod 644 "${ROOTFS_DIR}/etc/default/${binary}"
	fi
done

rm -rf "${ROOTFS_DIR}${BUILD_DIR}"
