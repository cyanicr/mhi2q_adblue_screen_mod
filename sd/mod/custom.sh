#!/bin/sh
# Audi AdBlue screen mod for MIB2 High (MHI2Q, MHI2), installed with M.I.B. (More Incredible Bash):
# GEM -> M.I.B. -> Advanced Settings -> "Run individual script" (or "Run Custom Script").
# Copy this file, command.sh and the three jars into the mod folder of the M.I.B. SD card.
#
# Install does two things, then reboots the unit:
#  1. Shows the stock entry Car -> Service & checks -> Clean Diesel (AdBlue). Stock hides
#     it because byte 53 (AD_BLUE) of the 5F adaptation dataset
#     Car_Function_Adaptations_Gen2 (persistence 0:4098 = 0x1002) is 00. This sets it to
#     05 (display + show while driving), the value oil level uses. The whole blob is
#     written, the way the factory's own coding scripts do it
#     (eso/hmi/engdefs/scripts/*_Car_Codierung.sh: pc b:0:0x1002 <blob>).
#  2. Copies the jar for the firmware to the unit, as adblue_values.jar. The stock screen stays on "Initialising AdBlue
#     level display" while the car reports status 0; the jar holds that one screen class,
#     changed to show the received values anyway (source: src/ in the repository).
#
# The jar is one stock class, which differs between firmware families, so there are three:
# adblue_values.jar (MHI2Q EU, US), adblue_values_cn.jar (MHI2Q China) and
# adblue_values_mhi2.jar (MHI2, not Q: MU1438). It ran on one car only
# (MU1329). Install runs on MHI2Q firmware, with a warning on a train that is not listed in
# pick_jar below (there the MMI may not start: rescue zip), and on the one listed MHI2
# train. It refuses every other train, and a train it cannot read. Uninstall runs anywhere.
#
# Uninstall: the uninstall package of a release holds this same script with MODE set to
# off. Copied over this one and run, it removes the jar and sets byte 53 back to the value
# in adblue-original.txt, which the first install saved next to this script.
# If the MMI no longer starts, use the rescue zip of the release.
#
# QNX 6.5 /bin/sh is pdksh: no ${var:off:len}.
set -u
# tool environment, as M.I.B.'s own coding scripts (apps/navon) set it
export PATH=:/proc/boot:/sbin:/bin:/usr/bin:/usr/sbin:/net/mmx/bin:/net/mmx/usr/bin:/net/mmx/usr/sbin:/net/mmx/sbin:/net/mmx/mnt/app/armle/bin:/net/mmx/mnt/app/armle/sbin:/net/mmx/mnt/app/armle/usr/bin:/net/mmx/mnt/app/armle/usr/sbin
PATH=${ADBLUE_TEST_BIN:+$ADBLUE_TEST_BIN:}$PATH    # tests/run.sh puts its stand-ins first
[ -z "${ADBLUE_TEST_BIN:-}" ] || sleep() { "$ADBLUE_TEST_BIN/sleep"; }    # ksh93 has sleep built in
export LD_LIBRARY_PATH=/net/mmx/mnt/app/root/lib-target:/net/mmx/mnt/eso/lib:/net/mmx/eso/lib:/net/mmx/mnt/app/usr/lib:/net/mmx/mnt/app/armle/lib:/net/mmx/mnt/app/armle/lib/dll:/net/mmx/mnt/app/armle/usr/lib
export IPL_CONFIG_DIR=/etc/eso/production
unset LD_PRELOAD

case $0 in */*) D=${0%/*} ;; *) D=. ;; esac
D=$(cd "$D" && pwd) || exit 1
SD=${D%/mod}
PC=$SD/apps/sbin/pc
PERSR=$SD/apps/sbin/dumb_persistence_reader
LOG=$D/adblue-coding.log
ORIG=$D/adblue-original.txt
BYTE=53
# <namespace>:<key>:<hex digits>:<value when off>:<value when on>
SETS="0:4098:120:00:05"
JAR=adblue_values.jar    # its name on the unit, whichever jar of the card it is
# the ADBLUE_TEST_* variables are set by tests/run.sh only
JARS=${ADBLUE_TEST_JARS:-/net/mmx/mnt/app/eso/hmi/lsd/jars}
E2P_READ=${ADBLUE_TEST_E2P_READ:-"on -f rcc /usr/apps/modifyE2P r 3A0 19"}
REBOOT=${ADBLUE_TEST_REBOOT:-"on -f rcc /usr/apps/mib2_ioc_flash reboot"}    # as M.I.B.'s apps/reboot
MODE=${ADBLUE_TEST_MODE:-on}    # release.sh turns "on" into "off" for the uninstall package
CHANGED=

# Sets SRC, the jar on the card for the firmware train, and KNOWN:
#   car      ran on a car
#   checked  the jar differs from that firmware's stock class in the one changed line
#            only (CONTRIBUTING.md); it never ran on a car
#   empty    neither, but MHI2Q: a guess by region
#   refuse   not MHI2Q and not listed, or unreadable: no jar is known to fit
pick_jar() {
    SRC=$JAR; KNOWN=
    case $TRAIN in
        MHI2Q_ER_AUG22_P5092) KNOWN=car ;;        # MU1329
        MHI2Q_US_AUG22_P5087) KNOWN=checked ;;    # MU1316
        MHI2Q_CN_AUG22_K1004|MHI2Q_CN_AUG22_P1404) KNOWN=checked; SRC=adblue_values_cn.jar ;;    # MU1003, MU1404
        MHI2_ER_AUG22_K3344) KNOWN=checked; SRC=adblue_values_mhi2.jar ;;    # MU1438
        MHI2Q_CN_*) SRC=adblue_values_cn.jar ;;
        MHI2Q_*) ;;
        *) KNOWN=refuse ;;
    esac
}

# The launcher leaves the card read-only; M.I.B.'s own scripts remount it (apps/mounts).
mount -uw "$SD" 2> /dev/null
sleep 1
# subshell: a failed redirect on ":" would end the script before the message
if ! ( : >> "$LOG" ) 2> /dev/null; then
    echo "ERROR: cannot write to the SD card ($LOG)."
    echo "Nothing was read or changed. Check the card's write-protect switch."
    exit 1
fi

say() { echo "$*"; echo "$*" >> "$LOG"; }
die() { say "ERROR: $*"; say "stopped here, no reboot; see $LOG"; exit 1; }

# e2p_bytes and read_train are taken from the installer of the mib2q-carplay-rgi project,
# Copyright (c) 2026 LuKa (@LuKa_dev), GPL-3.0-or-later.
# RCC EEPROM reads go through modifyE2P, which prints "0x<addr> <hex>" lines (bytes spaced
# or not) and can block until the RCC E2P service is up, so the read gets a 10 s limit.
# e2p_bytes <command>: the data bytes as two-digit hex, one per line.
e2p_bytes() {
    out=/tmp/adblue_e2p.$$
    $1 > "$out" 2> /dev/null &
    p=$!; i=0
    while kill -0 $p 2> /dev/null && [ $i -lt 10 ]; do sleep 1; i=$((i + 1)); done
    kill $p 2> /dev/null
    while read -r addr rest; do
        case $addr in 0x*|0X*) ;; *) continue ;; esac
        for tok in $rest; do
            while [ -n "$tok" ]; do
                b=${tok%"${tok#??}"}; tok=${tok#??}
                case $b in [0-9a-fA-F][0-9a-fA-F]) echo "$b" ;; *) break ;; esac
            done
        done
    done < "$out"
    rm -f "$out"
}
# Firmware train, read like M.I.B. (config/GLOBALS), e.g. MHI2Q_ER_AUG22_P5092.
# Sets TRAIN (empty if unreadable); it ends at the first byte that is not a letter,
# digit or '_'.
read_train() {
    TRAIN=
    for b in $(e2p_bytes "$E2P_READ"); do
        d=$((16#$b))
        c=$(printf "\\$((d / 64))$((d / 8 % 8))$((d % 8))")
        case $c in
            [A-Za-z0-9_]) TRAIN=$TRAIN$c ;;
            *) [ -z "$TRAIN" ] || break ;;
        esac
    done
}

say "--- AdBlue screen mod: $MODE"

# Undo takes the jar off first: it must not wait on the coding restore below, which can stop.
if [ $MODE = off ] && [ -f "$JARS/$JAR" ]; then
    mount -uw /net/mmx/mnt/app 2>> "$LOG"
    rm -f "$JARS/$JAR"
    [ -f "$JARS/$JAR" ] && die "could not remove $JARS/$JAR"
    on -f mmx sync 2> /dev/null; sync
    say "removed $JARS/$JAR"
    CHANGED=1
fi

[ -f "$PC" ] && [ -f "$PERSR" ] || die "M.I.B. tools not found under $SD/apps/sbin"

# Everything install needs is checked before anything is changed.
if [ $MODE = on ]; then
    read_train
    say "firmware train: ${TRAIN:-unreadable}"
    pick_jar
    case $KNOWN in
        car) ;;
        refuse) die "this firmware is not supported (only MHI2Q, and MHI2 MU1438 MHI2_ER_AUG22_K3344); nothing was changed" ;;
        checked) say "NOTE: $SRC was checked against the classes of this firmware, but never ran on a car with it. If the MMI does not start after the reboot, use the rescue zip of the release" ;;
        *) say "WARNING: unknown firmware, trying $SRC. If the MMI does not start after the reboot, use the rescue zip of the release" ;;
    esac
    [ -f "$D/$SRC" ] || die "$SRC is missing next to this script, nothing was changed"
    [ -d "$JARS" ] || die "$JARS not found, nothing was changed"
fi

# fields of one SETS entry
f() { _n=$2; _o=$IFS; IFS=:; set -- $1; IFS=$_o; eval "echo \"\${$_n}\""; }
read_blob() { on -f mmx "$PERSR" "$(f "$1" 1)" "$(f "$1" 2)" -t blob 2>> "$LOG"; }
# is_blob <hex> <digits>
is_blob() {
    case $1 in ''|*[!0-9a-fA-F]*) return 1 ;; esac
    [ ${#1} -eq "$2" ]
}
# split <hex>: sets PRE (bytes before BYTE), CUR (the byte), POST (bytes after)
split() {
    POST=$1; i=0
    while [ $i -lt $((BYTE * 2)) ]; do POST=${POST#?}; i=$((i + 1)); done
    PRE=${1%"$POST"}
    CUR=${POST%"${POST#??}"}
    POST=${POST#??}
}
key() { echo "$(f "$1" 1):$(f "$1" 2)"; }
orig_of() { while read k v; do [ "$k" = "$1" ] && echo "$v"; done < "$ORIG"; }

# the HMI reads its own copy of the dataset; logged to see that it follows
say "HMI copy 28442848:101 = $(on -f mmx "$PERSR" 28442848 101 -t blob 2>> "$LOG")"

# Pass 1: read and check every dataset before touching any.
for s in $SETS; do
    blob=$(read_blob "$s")
    say "before $s = $blob"
    is_blob "$blob" "$(f "$s" 3)" || die "$s is not a readable blob of $(f "$s" 3) hex digits (got ${#blob})"
    split "$blob"
    case $CUR in "$(f "$s" 4)"|"$(f "$s" 5)") ;; *) die "$s byte $BYTE is $CUR, expected $(f "$s" 4) or $(f "$s" 5)" ;; esac
done

# Keep the untouched originals; never overwrite a saved line, and no write without one.
if [ $MODE = on ]; then
    for s in $SETS; do
        k=$(key "$s")
        if ! { [ -f "$ORIG" ] && is_blob "$(orig_of "$k")" "$(f "$s" 3)"; }; then
            echo "$k $(read_blob "$s")" >> "$ORIG"
            say "original of $k saved to $ORIG"
        fi
        is_blob "$(orig_of "$k")" "$(f "$s" 3)" || die "could not save the original of $k; nothing was written"
    done
fi

# Pass 2: write each dataset that differs, then check it reads back as wanted.
for s in $SETS; do
    cur=$(read_blob "$s")
    is_blob "$cur" "$(f "$s" 3)" || die "$s is no longer readable"
    split "$cur"
    want=$PRE$(f "$s" 5)$POST
    if [ $MODE = off ]; then
        # Only byte 53 goes back, to its saved value (00 without a saved line). The rest
        # of the saved dataset is not written: the file may be from another car, or older
        # than later coding changes.
        b=$(f "$s" 4)
        o=; [ -f "$ORIG" ] && o=$(orig_of "$(key "$s")")
        is_blob "$o" "$(f "$s" 3)" && { split "$o"; b=$CUR; split "$cur"; }
        want=$PRE$b$POST
    fi
    [ "$cur" = "$want" ] && { say "$s already as wanted"; continue; }
    say "write  $s = $want"
    on -f mmx "$PC" "b:$(f "$s" 1):$(f "$s" 2)" "$want" >> "$LOG" 2>&1
    on -f mmx "$PC" b:0:1 0 >> "$LOG" 2>&1      # flush
    sleep 1
    got=$(read_blob "$s")
    say "after  $s = $got"
    [ "$got" = "$want" ] || die "$s did not read back as expected. To undo, run the uninstall package of the release"
    CHANGED=1
done
say "HMI copy 28442848:101 = $(on -f mmx "$PERSR" 28442848 101 -t blob 2>> "$LOG")"

# The screen fix: one HMI class in its own jar. lsd.sh puts every jar in this folder on the
# boot class path, so removing the file (done above, in off mode) undoes it.
if [ $MODE = on ]; then
    if cmp -s "$D/$SRC" "$JARS/$JAR"; then
        say "$SRC already installed as $JARS/$JAR"
    else
        mount -uw /net/mmx/mnt/app 2>> "$LOG"
        # copied under a name lsd.sh ignores, checked, then renamed: never a half-written jar
        cp "$D/$SRC" "$JARS/$JAR.tmp" 2>> "$LOG" && cmp -s "$D/$SRC" "$JARS/$JAR.tmp" ||
            { rm -f "$JARS/$JAR.tmp"; die "could not copy $SRC to $JARS; the jar is not installed"; }
        mv -f "$JARS/$JAR.tmp" "$JARS/$JAR" || die "could not rename $JARS/$JAR.tmp"
        say "installed $SRC as $JARS/$JAR"
        CHANGED=1
    fi
fi

if [ -z "$CHANGED" ]; then
    say "done ($MODE): nothing had to change, no reboot."
    exit 0
fi
say "done ($MODE). The unit reboots in 5 seconds."
on -f mmx sync 2> /dev/null; sync
sleep 5
$REBOOT 2>> "$LOG"
