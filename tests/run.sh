#!/bin/sh
# Runs sd/mod/custom.sh against a stand-in for the unit: a fake persistence store, a fake
# jars folder and stub tools. Needs a ksh (the unit's shell is pdksh); bash works too.
# usage: tests/run.sh [shell] [mod folder]
set -u
KSH=${1:-ksh}
MOD=${2:-$(cd "$(dirname "$0")/.." && pwd)/sd/mod}
R=$(mktemp -d)    # left behind for inspection
mkdir -p "$R/bin" "$R/db" "$R/unitjars" "$R/sd/mod" "$R/sd/apps/sbin"
cp "$MOD/custom.sh" "$MOD"/adblue_values*.jar "$R/sd/mod/"

stub() { printf '#!/bin/sh\n%s\n' "$2" > "$1"; chmod +x "$1"; }
stub "$R/bin/mount" 'exit 0'
stub "$R/bin/sleep" 'exec /bin/sleep 0.05'    # short, not none: the firmware read polls with it
stub "$R/bin/sync" 'exit 0'
stub "$R/bin/on" 'shift 2; exec "$@"'
stub "$R/bin/reboot-stub" "echo reboot >> $R/reboot.calls"
stub "$R/bin/train-stub" "cat $R/train"
stub "$R/sd/apps/sbin/dumb_persistence_reader" "cat $R/db/\$1_\$2 2> /dev/null"
stub "$R/sd/apps/sbin/pc" "case \$1 in b:0:1) exit 0 ;; esac
echo \"pc \$*\" >> $R/pc.calls
[ -n \"\${PCFAIL:-}\" ] && { echo '[PersistenceClient::setResult] error: result == FAILED'; exit 0; }
echo \"\$2\" > $R/db/0_\${1##*:}"

M=050501000505050005000509050505050005050505000505000000000505050005000005000000000000000000000000000005050000000500000000
PRE=$(echo $M | cut -c1-106); POST=$(echo $M | cut -c109-)
ER_P5092='0x3A0 4D 48 49 32 51 5F 45 52 5F 41 55 47 32 32 5F 50 35 30 39 32 00 FF FF FF FF'
CN_K1004='0x3A0 4D 48 49 32 51 5F 43 4E 5F 41 55 47 32 32 5F 4B 31 30 30 34 00 FF FF FF FF'
CN_P1404='0x3A0 4D 48 49 32 51 5F 43 4E 5F 41 55 47 32 32 5F 50 31 34 30 34 00 FF FF FF FF'
US_P5087='0x3A0 4D 48 49 32 51 5F 55 53 5F 41 55 47 32 32 5F 50 35 30 38 37 00 FF FF FF FF'
CN_OTHER='0x3A0 4D 48 49 32 51 5F 43 4E 5F 41 55 47 32 32 5F 50 39 39 39 39 00 FF FF FF FF'
MHI2_K3344='0x3A0 4D 48 49 32 5F 45 52 5F 41 55 47 32 32 5F 4B 33 33 34 34 00 FF FF FF FF FF'
MHI2_OTHER='0x3A0 4D 48 49 32 5F 45 52 5F 41 55 47 32 32 5F 4B 39 39 39 39 00 FF FF FF FF FF'
ER_OTHER='0x3A0 4D 48 49 32 51 5F 45 52 5F 41 55 47 32 32 5F 50 39 39 39 39 00 FF FF FF FF'
J=$R/unitjars/adblue_values.jar
X=$R/sd/mod

reset() {
    echo $M > "$R/db/0_4098"; echo $M > "$R/db/28442848_101"; echo "$ER_P5092" > "$R/train"
    rm -f "$X/adblue-original.txt" "$X/adblue-coding.log" "$R/pc.calls" "$R/reboot.calls" "$J"
}
run() {    # run [off]
    rm -f "$R/pc.calls" "$R/reboot.calls"
    ADBLUE_TEST_MODE=${1:-on} ADBLUE_TEST_BIN=$R/bin ADBLUE_TEST_JARS=$R/unitjars ADBLUE_TEST_E2P_READ=$R/bin/train-stub ADBLUE_TEST_REBOOT=$R/bin/reboot-stub \
        "$KSH" "$X/custom.sh" > "$R/out.txt" 2>&1
    RC=$?
}
db() { cat "$R/db/0_4098"; }
lines() { if [ -f "$1" ]; then grep -c . "$1"; else echo 0; fi; }
FAILS=0
ok() { if eval "$2"; then echo "  ok   $1"; else echo "  FAIL $1"; FAILS=$((FAILS + 1)); fi; }
# nothing on the unit was touched and it was not rebooted
untouched() { [ "$(db)" = $M ] && [ ! -f "$J" ] && [ "$(lines "$R/pc.calls")" = 0 ] && [ "$(lines "$R/reboot.calls")" = 0 ]; }

echo "install"
reset; run
ok "exit 0" '[ $RC = 0 ]'
ok "only byte 53 changed, to 05" '[ "$(db)" = "${PRE}05$POST" ]'
ok "jar copied intact" 'cmp -s "$J" "$X/adblue_values.jar"'
ok "original saved" 'grep -q "^0:4098 $M\$" "$X/adblue-original.txt"'
ok "one reboot" '[ "$(lines "$R/reboot.calls")" = 1 ]'

echo "install again"
run
ok "exit 0, nothing written, no reboot" '[ $RC = 0 ] && [ "$(lines "$R/pc.calls")" = 0 ] && [ "$(lines "$R/reboot.calls")" = 0 ]'

echo "undo"
run off
ok "exit 0" '[ $RC = 0 ]'
ok "dataset as before the install" '[ "$(db)" = $M ]'
ok "jar removed" '[ ! -f "$J" ]'
ok "one reboot" '[ "$(lines "$R/reboot.calls")" = 1 ]'

echo "undo with a saved file from another car (its byte 0 differs)"
reset; echo "0:4098 ff$(echo $M | cut -c3-)" > "$X/adblue-original.txt"; run; run off
ok "only byte 53 went back, the other bytes are this car's" '[ $RC = 0 ] && [ "$(db)" = $M ]'

echo "undo without the saved file sets byte 53 back"
reset; run; rm "$X/adblue-original.txt"; run off
ok "byte 53 is 00 again" '[ $RC = 0 ] && [ "$(db)" = $M ]'

echo "saved file with unusable lines"
reset; printf 'junk\n0:4098 short\n\n' > "$X/adblue-original.txt"; run; run off
ok "install appended a good line, undo used it" '[ $RC = 0 ] && [ "$(db)" = $M ]'

echo "undo removes the jar even when the dataset restore fails"
reset; run; PCFAIL=1; export PCFAIL; run off; unset PCFAIL
ok "exit 1, jar removed, no reboot" '[ $RC = 1 ] && [ ! -f "$J" ] && [ "$(lines "$R/reboot.calls")" = 0 ]'

echo "write rejected by the unit"
reset; PCFAIL=1; export PCFAIL; run; unset PCFAIL
ok "exit 1, dataset unchanged, no jar, no reboot" '[ $RC = 1 ] && [ "$(db)" = $M ] && [ ! -f "$J" ] && [ "$(lines "$R/reboot.calls")" = 0 ]'

echo "dataset unreadable"
reset; rm "$R/db/0_4098"; run
ok "exit 1, nothing written, no jar, no reboot" '[ $RC = 1 ] && [ ! -f "$J" ] && [ "$(lines "$R/pc.calls")" = 0 ] && [ "$(lines "$R/reboot.calls")" = 0 ]'

echo "byte 53 holds an unexpected value"
reset; echo "${PRE}29$POST" > "$R/db/0_4098"; run
ok "exit 1, nothing written, no jar, no reboot" '[ $RC = 1 ] && [ ! -f "$J" ] && [ "$(lines "$R/pc.calls")" = 0 ] && [ "$(lines "$R/reboot.calls")" = 0 ]'

EU=$X/adblue_values.jar; CN=$X/adblue_values_cn.jar; M2=$X/adblue_values_mhi2.jar
echo "the three jars differ"
ok "differ" '! cmp -s "$EU" "$CN" && ! cmp -s "$EU" "$M2" && ! cmp -s "$CN" "$M2"'

echo "test car firmware"
reset; run
ok "no note, no warning" '! grep -q "NOTE:\|WARNING:" "$R/out.txt"'

echo "US firmware (checked, never run)"
reset; echo "$US_P5087" > "$R/train"; run
ok "default jar, with a note" '[ $RC = 0 ] && cmp -s "$J" "$EU" && grep -q "NOTE:.*never ran" "$R/out.txt" && ! grep -q "WARNING:" "$R/out.txt"'

echo "Chinese firmware (checked, never run)"
reset; echo "$CN_K1004" > "$R/train"; run
ok "K1004: CN jar, with a note" '[ $RC = 0 ] && cmp -s "$J" "$CN" && grep -q "NOTE:.*never ran" "$R/out.txt"'
ok "the train is named" 'grep -q "firmware train: MHI2Q_CN_AUG22_K1004" "$R/out.txt"'
reset; echo "$CN_P1404" > "$R/train"; run
ok "P1404: CN jar, with a note" '[ $RC = 0 ] && cmp -s "$J" "$CN" && grep -q "NOTE:.*never ran" "$R/out.txt"'

echo "MHI2 firmware MU1438 (checked, never run)"
reset; echo "$MHI2_K3344" > "$R/train"; run
ok "MHI2 jar, with a note" '[ $RC = 0 ] && cmp -s "$J" "$M2" && grep -q "NOTE:.*never ran" "$R/out.txt" && ! grep -q "WARNING:" "$R/out.txt"'
ok "the train is named" 'grep -q "firmware train: MHI2_ER_AUG22_K3344$" "$R/out.txt"'

echo "unknown MHI2Q firmware"
reset; echo "$CN_OTHER" > "$R/train"; run
ok "Chinese: CN jar, with a warning" '[ $RC = 0 ] && cmp -s "$J" "$CN" && grep -q "WARNING: unknown firmware" "$R/out.txt"'
reset; echo "$ER_OTHER" > "$R/train"; run
ok "other: default jar, with a warning" '[ $RC = 0 ] && cmp -s "$J" "$EU" && grep -q "WARNING: unknown firmware" "$R/out.txt"'

echo "unsupported firmware"
reset; echo "$MHI2_OTHER" > "$R/train"; run
ok "other MHI2: install refused, unit untouched" '[ $RC = 1 ] && untouched && grep -q "ERROR: this firmware is not supported" "$R/out.txt"'
reset; : > "$R/train"; run
ok "unreadable: install refused, unit untouched" '[ $RC = 1 ] && untouched'
ok "no original saved" '[ ! -f "$X/adblue-original.txt" ]'
reset; run; echo "$MHI2_OTHER" > "$R/train"; run off
ok "undo still works there" '[ $RC = 0 ] && [ "$(db)" = $M ] && [ ! -f "$J" ]'

echo "the unit holds the other jar"
reset; cp "$CN" "$J"; run
ok "replaced by the right one, one reboot" '[ $RC = 0 ] && cmp -s "$J" "$EU" && [ "$(lines "$R/reboot.calls")" = 1 ]'

echo "CN jar missing on the card"
reset; echo "$CN_K1004" > "$R/train"; mv "$CN" "$R/jar.aside"; run; mv "$R/jar.aside" "$CN"
ok "install refused, unit untouched" '[ $RC = 1 ] && untouched'

echo "MHI2 jar missing on the card"
reset; echo "$MHI2_K3344" > "$R/train"; mv "$M2" "$R/jar.aside"; run; mv "$R/jar.aside" "$M2"
ok "install refused, unit untouched" '[ $RC = 1 ] && untouched'

echo "jar missing on the card"
reset; mv "$X/adblue_values.jar" "$R/jar.aside"; run; mv "$R/jar.aside" "$X/adblue_values.jar"
ok "install refused, unit untouched" '[ $RC = 1 ] && untouched'

echo "jars folder missing on the unit"
reset; mv "$R/unitjars" "$R/unitjars.aside"; run; mv "$R/unitjars.aside" "$R/unitjars"
ok "install refused, unit untouched" '[ $RC = 1 ] && untouched'

echo "rescue"
# the unit's absolute jars path is swapped for the stand-in; the rest runs as shipped
reset; cp "$EU" "$J"; : > "$R/unitjars/._adblue_values.jar"; : > "$R/unitjars/adblue_values.jar.tmp"; : > "$R/unitjars/other.jar"
: > "$R/sd/Swdlautorun.txt"; rm -f "$R/sd/_Swdlautorun.txt" "$X/adblue-rescue.log"
sed "s#^AJ=.*#AJ=$R/unitjars#" "$(dirname "$0")/../rescue/sd/Launcher/stuff.sh" > "$R/stuff.sh"
PATH=$R/bin:$PATH "$KSH" "$R/stuff.sh" hw "$R/sd" > "$R/out.txt" 2>&1
ok "the jar and its leftovers are gone, other jars stay" '[ ! -f "$J" ] && [ ! -f "$R/unitjars/._adblue_values.jar" ] && [ ! -f "$R/unitjars/adblue_values.jar.tmp" ] && [ -f "$R/unitjars/other.jar" ]'
ok "log written to the card" 'grep -q "adblue rescue ran" "$X/adblue-rescue.log"'
ok "autorun disarmed" '[ ! -f "$R/sd/Swdlautorun.txt" ] && [ -f "$R/sd/_Swdlautorun.txt" ]'

if [ $FAILS = 0 ]; then echo "all passed"; else echo "$FAILS failed (rig: $R)"; exit 1; fi
