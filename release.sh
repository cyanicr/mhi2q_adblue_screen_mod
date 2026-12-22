#!/bin/sh
# Packs the two release zips into dist/:
#   install-<version>.zip      the installer, the jars, rescue notes
#   uninstall-<version>.zip    the same script with MODE set to off, no jar
#   rescue-<version>.zip       for a unit that no longer starts
# usage: ./release.sh <version>        e.g. ./release.sh v1.0.0
# The jar is shipped as committed (building it needs Audi's stock jar, see build.sh).
set -eu
V=${1:?usage: ./release.sh <version>}
cd "$(dirname "$0")"
I=install-$V; U=uninstall-$V; R=rescue-$V
S=$(mktemp -d)
mkdir -p dist "$S/$I" "$S/$U/mod" "$S/$R"
cp -R sd/mod README.md LICENSE NOTICE.md "$S/$I/"
cp -R rescue/sd/Launcher rescue/sd/Swdlautorun.txt rescue/README.md LICENSE NOTICE.md "$S/$R/"
cp README.md LICENSE NOTICE.md "$S/$U/"
cp sd/mod/command.sh "$S/$U/mod/"
sed 's/^MODE=\${ADBLUE_TEST_MODE:-on}/MODE=${ADBLUE_TEST_MODE:-off}/' sd/mod/custom.sh > "$S/$U/mod/custom.sh"
grep -q '^MODE=\${ADBLUE_TEST_MODE:-off}' "$S/$U/mod/custom.sh" || { echo "uninstall script: MODE line not found" >&2; exit 1; }
# the tests run on the files that go into the install zip
tests/run.sh "${TEST_SHELL:-ksh}" "$S/$I/mod"
for N in "$I" "$U" "$R"; do
    rm -f "dist/$N.zip"
    # no macOS "._" files: on the card they would sit next to the real ones
    (cd "$S" && COPYFILE_DISABLE=1 zip -q -r -X "$OLDPWD/dist/$N.zip" "$N" -x '*/._*' -x '*.DS_Store')
    echo "dist/$N.zip"
done
