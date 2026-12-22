# Audi Activate AdBlue screen M.I.B mod (MIB2 High)

Shows the stock AdBlue screen in the MMI of an Audi with the MIB2 High head unit (MHI2Q, and one MHI2 firmware): **Car → Service & checks → Clean Diesel (AdBlue)**, with the values the car reports.

> [!WARNING]
> **This mod is free, and always will be.** If someone charged you for it, you were scammed. It is shared at no cost so that anyone can enable the screen on their own car.

‼️ **This has been tested ONLY on my own car so far. A 2018 Audi A4 B9 2.0TDI DETA engine.**

<p align="center">
  <img src="docs/menu.png" width="50%" alt="The MMI menu Car: Servicing &amp; checks with the entry Clean Diesel (AdBlue) selected">
</p>
<p align="center"><em>The menu entry and the AdBlue screen on the test car.</em></p>
<p align="center">
  <img src="docs/screen_mid_level.png" width="43%" alt="The AdBlue screen showing the remaining range in km and a tank level gauge from 0 to 24 litres">
  &nbsp;
  <img src="docs/screen_after_fill.png" width="43%" alt="The AdBlue screen showing the current level after filling the tank with 10l of adblue">
</p>
<p align="center"><em>Before and after top-up</em></p>

- 🩹 Fixes the stock screen that stays on **"Initialising AdBlue level display…"** after the menu entry was activated (with VCDS, OBDeleven or the like)
- 💾 Installed from an SD card with [M.I.B. (More Incredible Bash)](https://github.com/Mr-MIBonk/M.I.B._More-Incredible-Bash)
- 🔧 No diagnostic tool needed
- ↩️ Comes with an uninstall package that puts everything back

---

## ⚠️ Disclaimer

> [!CAUTION]
> **You do this at your own risk.** This changes the coding of your head unit and adds a file to its software. A head unit that no longer starts is expensive to fix. The author is not liable for bricked units, lost settings, warranty problems or any other damage. There is no warranty of any kind (see [LICENSE](LICENSE)).

- 🤖 Claude was used during research and implementation.
- 🚗 It was tested **ONLY on one car**, the author's own: a 2018 Audi A4 (B9) 2.0 TDI, engine code DETA, with the 24-litre AdBlue tank.
- 📟 Firmware of that unit: **MU1329**, train **MHI2Q_ER_AUG22_P5092**. M.I.B. version used: **3.6.0**. This is the only firmware the mod has ever run on.
- 🧪 For every other firmware, including the ones listed below, nobody has installed it on a car. You would be the first.
- 🛟 The rescue for a unit that no longer starts ([rescue/](rescue/README.md)) has never run on a car.

### 📟 Firmware

| Firmware | Train | Status |
| --- | --- | --- |
| EU MU1329 | `MHI2Q_ER_AUG22_P5092` | ✅ **Tested on the author's car.** The only one. |
| US MU1316 | `MHI2Q_US_AUG22_P5087` | 🟡 Built and checked, **never run on any car** |
| CN MU1003 | `MHI2Q_CN_AUG22_K1004` | 🟡 Built and checked, **never run on any car** |
| CN MU1404 | `MHI2Q_CN_AUG22_P1404` | 🟡 Built and checked, **never run on any car** |
| EU MU1438 (MHI2, not Q) | `MHI2_ER_AUG22_K3344` | 🟡 Built and checked, **never run on any car** |
| any other MHI2Q | | ❓ Unknown. The installer warns and tries anyway. |
| anything else, or unreadable | | ⛔ The installer refuses and changes nothing. |

"Built and checked" means only this: the added class was compared with the stock class of that firmware and differs in the one changed line. It says nothing about whether the car reports AdBlue data the same way, whether the screen then shows values, or whether the menu entry exists there.

> [!WARNING]
> The installer does not refuse an MHI2Q firmware it does not know. On such a one the MMI may not start after the reboot.
>
> It refuses every train that is not MHI2Q, except the one MHI2 train in the table, and it refuses when it cannot read the firmware at all (the log says `firmware train: unreadable`). Nothing is changed then.
>
> Before you install on anything but the tested firmware, prepare the [rescue card](rescue/README.md) (`rescue-<version>.zip`), and read [CONTRIBUTING.md](CONTRIBUTING.md) if your firmware is not in the table.

## 🧰 What you need

- A diesel Audi with AdBlue and a MIB2 High unit. Tested on firmware train `MHI2Q_ER_AUG22_P5092` only; other firmware, models and engines are untested (see the table above).
- An SD card with M.I.B. that already works in your car (you can open the green menu and the M.I.B. screen).
- A full M.I.B. backup of your unit, made before you start.

## 🚀 Install

1. Download `install-<version>.zip` from the latest [release](../../releases) and unpack it.
2. Copy the five files from its `mod` folder **into** the `mod` folder of your M.I.B. SD card: `command.sh`, `custom.sh`, `adblue_values.jar`, `adblue_values_cn.jar` and `adblue_values_mhi2.jar`. The installer picks the jar for your firmware.
   - Add them to the folder. Do not replace the folder: M.I.B. keeps its own files there.
   - If another mod left its own `command.sh` and `custom.sh` there, these overwrite them. Keep a copy.
3. Insert the SD card into the **SD card 1** slot, ignition on/engine running.
4. Press and hold **NAV/MAP** and **MEDIA** together until the green engineering menu (GEM) opens. These are the buttons on the tested A4 B9; other models may use a different pair.
5. In the green menu go to M.I.B. → Advanced Settings → **Run individual script** (newer M.I.B.: **Run Custom Script**).
6. The script reports what it does. If everything succeeded, the unit reboots by itself after 5 seconds. If anything failed, it stops with `ERROR`, changes nothing further and does not reboot.
7. After the reboot open Car → Service & checks → Clean Diesel (AdBlue), engine running.

> [!TIP]
> The script writes what it did to `mod/adblue-coding.log` on the card, and saves the original coding to `mod/adblue-original.txt`. Keep that file.

## ↩️ Uninstall

1. Download `uninstall-<version>.zip` from the same [release](../../releases) and unpack it.
2. Copy the two files from its `mod` folder into the `mod` folder of the card, over the install ones: `command.sh` and `custom.sh`. Leave `adblue-original.txt` where it is.
3. Insert the card into the **SD card 1** slot, open the green menu with **NAV/MAP** + **MEDIA** and run the script, as in steps 3 to 5 above.

It removes the added file from the unit, sets the AdBlue byte of the coding back to its value in `adblue-original.txt`, and reboots. Nothing else in the coding is touched. Uninstall works on any firmware.

To install again, copy the files of the install zip back over them.

You can also set the coding back with a diagnostic tool: unit 5F, adaptation, car function list "AdBlue" back to not activated. That leaves the added file on the unit, where it does nothing visible.

## 🛟 If the MMI no longer starts

That did not happen on the test car. If it does, the green menu is out of reach, and [rescue/README.md](rescue/README.md) describes how to remove the added file through the software-update mode instead: copy two files from `rescue-<version>.zip` onto the card on a computer, then boot the car with it.

## 🔍 How it works

Two things keep the screen away on these cars.

1. **The menu entry is hidden.** The unit's coding has a list of Car menu functions (`Car_Function_Adaptations_Gen2`, 5F adaptation, stored as persistence `0:4098`). Byte 53 is AdBlue and is `00`. The script sets it to `05`, the value the oil level entry uses, by writing the whole dataset the way the factory's own coding scripts do.
2. **The screen stays on "Initialising AdBlue level display…".** The car reports its AdBlue data with status 0, which the stock screen takes as "not ready", so it hides the values. `adblue_values.jar` holds that one screen class with one line changed: status 0 shows the values.
   - The unit loads every jar in `/mnt/app/eso/hmi/lsd/jars` before its own classes, so adding the file is enough and deleting it undoes it.
   - `adblue_values_cn.jar` is the same for the Chinese firmware, where one imported class has another package name. `adblue_values_mhi2.jar` is the same for the MHI2 (not Q) firmware MU1438, built against its classes. On the unit each is called `adblue_values.jar`.

The source of the class is in [src/](src/de/audi/app/car/core/service/AbstractAdBlueComponent.java); search for `case 0` in `getAdBlueState()`.

## 📁 Repository

| Path | What |
| --- | --- |
| `sd/mod/` | What goes on the card: the installer (`custom.sh`), its forwarder for older M.I.B. (`command.sh`) and the three built jars |
| `src/` | Source of the one class in the jar |
| `rescue/` | For a unit that no longer starts: what goes on the card (`sd/`) and how to use it |
| `tests/run.sh` | Runs the installer against a stand-in for the unit |
| `build.sh` | Rebuilds a jar (needs Audi's stock classes, see CONTRIBUTING) |
| `release.sh` | Packs the install, uninstall and rescue zips of a release |

## 📜 License

The scripts are under the GPL, version 3 ([LICENSE](LICENSE)).

`src/` is a decompiled class of Audi's head unit software with one line changed, and the jar is built from it. That code belongs to its owner; it is here because the unit can only replace a whole class. [NOTICE.md](NOTICE.md) lists what the license covers and what it does not.

This project is not affiliated with Audi or Volkswagen. AdBlue is a trademark of the VDA.
