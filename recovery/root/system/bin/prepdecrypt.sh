#!/system/bin/sh

SCRIPTNAME="prepdecrypt"
LOGFILE=/tmp/recovery.log
DEFAULTPROP=prop.default

log_print()
{
	case "$1" in
		0|error) LOG_LEVEL="E" ;;
		1|info)  LOG_LEVEL="I" ;;
		2|debug) LOG_LEVEL="DEBUG" ;;
		*)       LOG_LEVEL="UNKNOWN" ;;
	esac
	echo "$LOG_LEVEL:$SCRIPTNAME::$2" >> "$LOGFILE"
}

set_prop_val()
{
	prop_name="$1"
	prop_val="$2"
	[ -z "$prop_val" ] && return 1

	if [ -x /system/bin/resetprop ]; then
		/system/bin/resetprop "$prop_name" "$prop_val"
	elif [ -x /sbin/resetprop ]; then
		/sbin/resetprop "$prop_name" "$prop_val"
	else
		setprop "$prop_name" "$prop_val"
	fi

	if [ -f "/$DEFAULTPROP" ]; then
		if grep -q "^${prop_name}=" "/$DEFAULTPROP"; then
			sed -i "s|^${prop_name}=.*|${prop_name}=${prop_val}|g" "/$DEFAULTPROP"
		else
			echo "${prop_name}=${prop_val}" >> "/$DEFAULTPROP"
		fi
	fi
}

mount_ro_auto()
{
	blk_dev="$1"
	mnt_dir="$2"
	mkdir -p "$mnt_dir"
	mount -o ro "$blk_dev" "$mnt_dir" 2>/dev/null || \
	mount -t erofs -o ro "$blk_dev" "$mnt_dir" 2>/dev/null || \
	mount -t ext4 -o ro "$blk_dev" "$mnt_dir" 2>/dev/null
}

resolve_block_dev()
{
	part_name="$1"
	RESOLVED_DEV=""
	if [ -e "/dev/block/mapper/$part_name" ]; then
		RESOLVED_DEV="/dev/block/mapper/$part_name"
		return 0
	fi
	if [ -x /system/bin/lptools ] && [ -e "/dev/block/by-name/super" ]; then
		/system/bin/lptools map "$part_name" >> "$LOGFILE" 2>&1
		if [ -e "/dev/block/mapper/$part_name" ]; then
			eval "mapped_${part_name}=1"
			RESOLVED_DEV="/dev/block/mapper/$part_name"
			return 0
		fi
	fi
	for p in "/dev/block/by-name/$part_name" "/dev/block/bootdevice/by-name/$part_name"; do
		if [ -e "$p" ]; then
			RESOLVED_DEV="$p"
			return 0
		fi
	done
	return 1
}

cleanup_part()
{
	part_name="$1"
	mnt_dir="$2"
	if grep -q " $mnt_dir " /proc/mounts; then
		umount "$mnt_dir" 2>/dev/null
	fi
	rmdir "$mnt_dir" 2>/dev/null
	eval "was_mapped=\${mapped_${part_name}:-0}"
	if [ "$was_mapped" = "1" ] && [ -x /system/bin/lptools ]; then
		/system/bin/lptools unmap "$part_name" >> "$LOGFILE" 2>&1
	fi
}

log_print 1 "Running $SCRIPTNAME script for OrangeFox..."

# Wait briefly for ueventd to populate /dev/block/by-name/super on early boot
i=0
while [ $i -lt 25 ]; do
	if [ -e /dev/block/by-name/super ] || [ -e /dev/block/by-name/system ]; then
		break
	fi
	sleep 0.2
	i=$((i + 1))
done

TEMPVEN="/v"
TEMPSYS="/s"
mapped_vendor=0
mapped_system=0

resolve_block_dev "vendor"
venpath="$RESOLVED_DEV"
if [ -n "$venpath" ] && mount_ro_auto "$venpath" "$TEMPVEN"; then
	log_print 2 "Mounted vendor ($venpath) at $TEMPVEN"
	if [ -f "$TEMPVEN/build.prop" ]; then
		venpatchlevel=$(grep -i -m 1 '^ro\.vendor\.build\.security_patch=' "$TEMPVEN/build.prop" | cut -f2 -d'=' -s | tr -d '\r')
		if [ -n "$venpatchlevel" ]; then
			set_prop_val "ro.vendor.build.security_patch" "$venpatchlevel"
			log_print 1 "Set ro.vendor.build.security_patch=$venpatchlevel"
		fi
	fi
else
	log_print 0 "Unable to mount vendor for prepdecrypt"
fi
cleanup_part "vendor" "$TEMPVEN"

resolve_block_dev "system"
syspath="$RESOLVED_DEV"
if [ -n "$syspath" ] && mount_ro_auto "$syspath" "$TEMPSYS"; then
	log_print 2 "Mounted system ($syspath) at $TEMPSYS"
	BUILDPROP=""
	if [ -f "$TEMPSYS/system/build.prop" ]; then
		BUILDPROP="$TEMPSYS/system/build.prop"
	elif [ -f "$TEMPSYS/build.prop" ]; then
		BUILDPROP="$TEMPSYS/build.prop"
	fi
	if [ -n "$BUILDPROP" ]; then
		osver=$(grep -i -m 1 '^ro\.build\.version\.release=' "$BUILDPROP" | cut -f2 -d'=' -s | tr -d '\r')
		patchlevel=$(grep -i -m 1 '^ro\.build\.version\.security_patch=' "$BUILDPROP" | cut -f2 -d'=' -s | tr -d '\r')
		if [ -n "$osver" ]; then
			set_prop_val "ro.build.version.release" "$osver"
			log_print 1 "Set ro.build.version.release=$osver"
		fi
		if [ -n "$patchlevel" ]; then
			set_prop_val "ro.build.version.security_patch" "$patchlevel"
			log_print 1 "Set ro.build.version.security_patch=$patchlevel"
		fi
	else
		log_print 0 "build.prop not found in system"
	fi
else
	log_print 0 "Unable to mount system for prepdecrypt"
fi
cleanup_part "system" "$TEMPSYS"

setprop crypto.ready 1
log_print 1 "crypto.ready=$(getprop crypto.ready)"
exit 0
