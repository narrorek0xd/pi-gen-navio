#!/bin/bash -e

if [ "${NAVIO_RT_KERNEL}" = "1" ]; then
	on_chroot <<- EOF2
		apt-get install -y linux-image-rpi-v8-rt linux-headers-rpi-v8-rt
	EOF2
fi
