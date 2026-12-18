#!/bin/sh
# Rebuilds a jar in sd/mod/ from src/.
# usage: ./build.sh <stock lsd.jar> [cn]
#   without cn: sd/mod/adblue_values.jar, for the EU and US firmware
#   with cn:    sd/mod/adblue_values_cn.jar, for the Chinese firmware, where CarDistance
#               lives in another package; the source is the same, with that import swapped
# The stock jar holds the HMI classes of the firmware (lsd.jxe of the unit, converted to a
# jar); it is Audi's code and not part of this repository. See CONTRIBUTING.md.
# Needs a JDK 8: newer ones no longer compile for the unit's Java 1.4 class format.
set -eu
STOCK=${1:?usage: ./build.sh <stock lsd.jar> [cn]}
case $STOCK in /*) ;; *) STOCK=$PWD/$STOCK ;; esac
cd "$(dirname "$0")"
F=de/audi/app/car/core/service/AbstractAdBlueComponent.java
O=$(mktemp -d); S=$(mktemp -d)
mkdir -p "$S/${F%/*}"
case ${2:-} in
    "") OUT=sd/mod/adblue_values.jar; cp "src/$F" "$S/$F" ;;
    cn) OUT=sd/mod/adblue_values_cn.jar
        sed 's/^import de\.audi\.app\.car\.common\.util\.CarDistance;/import de.audi.app.car.core.kombi.CarDistance;/' "src/$F" > "$S/$F"
        grep -q '^import de\.audi\.app\.car\.core\.kombi\.CarDistance;' "$S/$F" || { echo "CarDistance import not found in src/$F" >&2; exit 1; } ;;
    *) echo "unknown variant: $2" >&2; exit 1 ;;
esac
javac -nowarn -source 1.4 -target 1.4 -cp "$STOCK" -d "$O" "$S/$F"
jar cf "$OUT" -C "$O" de
echo "built $OUT"
