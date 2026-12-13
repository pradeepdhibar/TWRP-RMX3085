#!/bin/bash

RAMDISK="$1"
CALL="$2"

if [ "$CALL" = "--first-call" ] && [ -n "$RAMDISK" ] && [ -d "$RAMDISK/twres/themes" ]; then
	if [ -f "$RAMDISK/twres/themes/styles/Dark.xml" ]; then
		cp -f "$RAMDISK/twres/themes/styles/Dark.xml" "$RAMDISK/twres/themes/style.xml"
	fi

	if [ -f "$RAMDISK/twres/themes/sed/accent.xml" ]; then
		sed -e "s/#ACCENT_NAME#/Black/g" \
			-e "s/#COLOR#/#ED6F02/g" \
			-e "s/#COLOR_LIGHT#/#D86100/g" \
			-e "s/#COLOR_DARK#/#ED6F02/g" \
			"$RAMDISK/twres/themes/sed/accent.xml" > "$RAMDISK/twres/themes/accent.xml"
	fi

	if [ -f "$RAMDISK/twres/credits.txt" ] && ! grep -q "RipperHybrid" "$RAMDISK/twres/credits.txt"; then
		cat <<'EOF' >> "$RAMDISK/twres/credits.txt"

== Device Tree & Contributors (nashc / RMX3085) ==
* RipperHybrid - Original device tree (github.com/RipperHybrid/TWRP-RMX3085)
* Pradeep Dhibar - Maintainer & updates
EOF
	fi

	if [ -f "$RAMDISK/twres/pages/settings.xml" ] && grep -q '{@abt_maintainer}' "$RAMDISK/twres/pages/settings.xml"; then
		sed -i 's/{@abt_maintainer}/{@abt_maintainer} | Tree: RipperHybrid/' "$RAMDISK/twres/pages/settings.xml"
	fi
fi
