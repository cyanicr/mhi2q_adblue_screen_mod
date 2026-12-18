# 🛟 Rescue: the MMI no longer starts after the install

If the MMI still starts, you don't need this. Use the uninstall zip of the release.

This is for a screen that stays on the boot logo, so the green menu and M.I.B. are out of reach. It deletes `adblue_values.jar` from the unit through the software-update autorun, which runs without the MMI. It leaves the AdBlue coding alone; set that back afterwards with the uninstall zip if you want.

> [!CAUTION]
> **This has never run on a car.** The method is known to work: M.I.B.'s `Launcher/stuff.sh` runs in software-update mode, and the same trick has removed another mod's jar from a unit that did not start. This script was only tested on a computer, against a stand-in for the unit.

## Prepare the card (on a computer)

You need your M.I.B. SD card and `rescue-<version>.zip` from the [release](../../../releases).

1. Copy `Swdlautorun.txt` from the zip into the top level of the card. It makes the unit start its software update from the card.
2. Copy `stuff.sh` from the zip's `Launcher` folder **into** the `Launcher` folder of the card, over the one that is there.
   - Copy the file, not the folder. Replacing the whole `Launcher` folder deletes files of M.I.B. that the rescue needs.
   - The file you overwrite is M.I.B.'s own. Put it back when you are done (step 6 below).

## Use

1. Insert the SD card.
2. Restart the unit so that it boots with the card in it: hold its reset button combination until the screen goes dark.
   - If that does not get you to step 4, power the unit off completely instead: disconnect the car's battery, wait a minute, reconnect it.
3. Ignition on.
4. Wait. With M.I.B.'s own card the red software-update menu appears after a while; press **Continue**, then **Cancel**, and remove the card. Whether the screens are exactly the same with this rescue is not known.
5. The MMI boots without the jar. `mod/adblue-rescue.log` on the card lists the unit's jars folder after the delete.
6. On the computer, copy `Launcher/stuff.sh` from your M.I.B. download back onto the card. Check that the card root has `_Swdlautorun.txt` and no `Swdlautorun.txt`; if `Swdlautorun.txt` is still there, delete it.

## What the script does

[`sd/Launcher/stuff.sh`](sd/Launcher/stuff.sh), in this order: deletes the jar (three ways, errors ignored), writes the log to the card, renames `Swdlautorun.txt` to `_Swdlautorun.txt` so the next boot is a normal one, then runs M.I.B.'s launcher from the card the way M.I.B.'s own file does.
