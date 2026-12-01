#!/bin/bash -e

CONFIG_TXT="${ROOTFS_DIR}/boot/firmware/config.txt"
CMDLINE_TXT="${ROOTFS_DIR}/boot/firmware/cmdline.txt"

# Device tree overlays that are not part of the Raspberry Pi kernel.
# Sources are kept in the image so they can be rebuilt with dtc.
install -d "${ROOTFS_DIR}/usr/share/navio2/overlays"
install -m 644 files/overlays/*.dts "${ROOTFS_DIR}/usr/share/navio2/overlays/"
on_chroot << EOF2
for src in /usr/share/navio2/overlays/*-overlay.dts; do
	name="\$(basename "\${src}" -overlay.dts)"
	dtc -@ -q -I dts -O dtb -o "/boot/firmware/overlays/\${name}.dtbo" "\${src}"
done
EOF2

if ! grep -q "^# --- Emlid Navio2 ---" "${CONFIG_TXT}"; then
	cat files/config.txt >> "${CONFIG_TXT}"
	if [ "${NAVIO_RT_KERNEL}" = "1" ]; then
		printf "\n# PREEMPT_RT kernel (linux-image-rpi-v8-rt)\nkernel=kernel8_rt.img\n" >> "${CONFIG_TXT}"
	fi
fi

# Onboard audio is not used on Navio2
sed -i 's/^dtparam=audio=on/#dtparam=audio=on/' "${CONFIG_TXT}"

# The UART carries MAVLink telemetry, not a login console
sed -i 's/console=serial0,[0-9]* //' "${CMDLINE_TXT}"
