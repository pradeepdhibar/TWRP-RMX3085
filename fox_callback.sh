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
fi
