#!/bin/ksh
# Audi AdBlue screen mod, rescue: takes adblue_values.jar off a unit whose MMI no longer
# starts. Replaces Launcher/stuff.sh of the M.I.B. SD card for one run; put M.I.B.'s own
# file back afterwards. With Swdlautorun.txt in the card root the unit's software update
# runs M.I.B.'s Launcher/final/finalScript.sh, which runs this as: stuff.sh <hw> <card>.
# This has never run on a car. See the README next to it in the rescue zip.

echo "[stuffScript] AdBlue rescue: removing adblue_values.jar"

# First thing, no checks, errors ignored: over the network path, directly, then on MMX itself.
AJ=/mnt/app/eso/hmi/lsd/jars
AF="adblue_values.jar ._adblue_values.jar adblue_values.jar.tmp"
mount -uw /net/mmx/mnt/app 2>/dev/null
for f in $AF; do rm -f /net/mmx$AJ/$f 2>/dev/null; done
mount -uw /mnt/app 2>/dev/null
for f in $AF; do rm -f $AJ/$f 2>/dev/null; done
on -f mmx /bin/sh -c "mount -uw /mnt/app; cd $AJ && rm -f $AF; sync" 2>/dev/null
sync 2>/dev/null

# evidence on the card: echo only reaches the serial log
mount -uw ${2} 2>/dev/null
mkdir -p ${2}/mod 2>/dev/null
{ echo "adblue rescue ran; jars folder now:"; ls -l /net/mmx$AJ; } >> ${2}/mod/adblue-rescue.log 2>&1

# disarm: with Swdlautorun.txt on the card every boot goes into the software update
[ -f ${2}/Swdlautorun.txt ] && mv -f ${2}/Swdlautorun.txt ${2}/_Swdlautorun.txt 2>/dev/null
sync 2>/dev/null

# then what M.I.B.'s own stuff.sh ends with, so the software update finishes the way it
# does after an M.I.B. install
if [ -f ${2}/apps/launcher ]; then
    export GEM=1
    export SWDLAUTORUN=1
    ${2}/apps/launcher -all
fi

echo "[stuffScript] AdBlue rescue DONE"
