# Notice

Copyright (c) 2026 cyanicr.

The scripts and documentation written for this project are free software: you can redistribute
them and/or modify them under the terms of the GNU General Public License as published by the
Free Software Foundation, version 3 ([LICENSE](LICENSE)). They are distributed WITHOUT ANY
WARRANTY; see the license for details. Keep this notice when you redistribute.

## Third-party material in this repository

The following parts belong to their owners. They are included for interoperability, and the
project license does not relicense them.

| Path | Owner and terms |
| --- | --- |
| `src/de/audi/` | A decompiled class of the stock HMI software of the MU1329 firmware (Audi and its suppliers), with one line changed. The stock part remains the owners'; the project license covers only the change. |
| `sd/mod/adblue_values.jar`, `sd/mod/adblue_values_cn.jar`, `sd/mod/adblue_values_mhi2.jar` | That class, compiled for the EU/US MHI2Q, the Chinese MHI2Q and the MHI2 (MU1438) firmware. Same owners and terms as `src/de/audi/`. |
| `sd/mod/command.sh`, and in `sd/mod/custom.sh` the functions `e2p_bytes` and `read_train` and the lines that find the script folder | Taken from the installer of [mib2q-carplay-rgi](https://github.com/luka-dev/mib2q-carplay-rgi), Copyright (c) 2026 LuKa (@LuKa_dev), GPL-3.0-or-later. |

Not in this repository, and needed to build or install:

- The stock `lsd.jar` of the firmware, which `build.sh` compiles against. Take it from your own unit.
- [M.I.B. (More Incredible Bash)](https://github.com/Mr-MIBonk/M.I.B._More-Incredible-Bash), GPL-2.0, which runs the installer. No M.I.B. file is included. The installer calls M.I.B.'s tools on the card, and sets the same tool paths and uses the same reboot command as M.I.B.'s own scripts. The rescue script (`rescue/sd/Launcher/stuff.sh`) is written for this project; on the card it takes the place of M.I.B.'s file of that name and ends by calling M.I.B.'s launcher.

Audi, MMI, AdBlue and other names are trademarks of their owners. This project is not
affiliated with or endorsed by any of them.
