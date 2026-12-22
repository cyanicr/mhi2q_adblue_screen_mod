# Contributing

Reports from other cars are the most useful contribution: model, engine, firmware train, and what the screen showed. Attach `mod/adblue-coding.log` from the card. It holds the coding dataset and the firmware train, nothing personal.

## Changing the installer

`sd/mod/custom.sh` runs on the unit's QNX 6.5 shell (pdksh), so keep to plain POSIX shell: no `${var:offset:length}`, no arrays, no `[[ ]]`.

Every change runs through the tests:

```sh
tests/run.sh ksh
```

They run the script against a fake unit (a fake coding store, a fake jars folder, stub tools) and check, among other things, that a failed install changes nothing and never reboots. Add a case for what you change. CI runs the same on every push and pull request.

Rules the installer keeps, and a change should too:

- Check everything before changing anything.
- Save the original before the first write, and never overwrite a saved original.
- Read back what was written.
- Reboot only after full success.
- Uninstall must work even when install fails.

## Changing the class

The jar holds one class, compiled from `src/` against the stock classes of the firmware. Those are Audi's and are not in this repository. You get them from your own unit: `lsd.jxe` from an M.I.B. backup, converted to a jar (the tool usually used is called jxe2jar).

```sh
./build.sh /path/to/stock_lsd.jar             # needs a JDK 8; builds sd/mod/adblue_values.jar (MHI2Q EU, US)
./build.sh /path/to/cn_stock_lsd.jar cn       # builds sd/mod/adblue_values_cn.jar (MHI2Q China)
./build.sh /path/to/mhi2_stock_lsd.jar mhi2   # builds sd/mod/adblue_values_mhi2.jar (MHI2 MU1438)
```

There is one source file. The `cn` and `mhi2` builds swap the one import that differs on those firmwares (`CarDistance`). Their classes come out the same today; they stay separate jars so that each is built against, and can change with, its own firmware.

Without a local JDK 8:

```sh
docker run --rm -v "$PWD":/w -v /path/to:/stock azul/zulu-openjdk:8 /w/build.sh /stock/stock_lsd.jar
```

Commit the rebuilt jar together with the source change, and say in the pull request which stock jar you built against. CI cannot rebuild the jar, so a reviewer has to.

## Adding a firmware

The class replaces a whole stock class, and that class differs between firmware families (the Chinese firmware, for one, uses another package for one of its imports). A jar built for the wrong firmware can keep the MMI from starting. On an unknown MHI2Q train the installer does not stop you from trying, it only warns; on any other train it refuses until the train is listed in `pick_jar`. Before you try another firmware, and before a train goes into `pick_jar` in `custom.sh`:

1. Take `de/audi/app/car/core/service/AbstractAdBlueComponent.class` out of that firmware's stock jar and compare its `javap -c -p` listing with the same class in `adblue_values.jar` (or `adblue_values_cn.jar`, `adblue_values_mhi2.jar`). Ignore constant pool numbers, `nop` lines and branch offsets. The only differences may be the changed constant in `getAdBlueState()` (`bipush 6` in stock, `iconst_0` in ours), one switch offset next to it and one branch written the other way round.
2. If it differs elsewhere, that firmware needs its own build; open an issue first.
3. Add the train to `pick_jar` as `checked`, with the MU version as a comment, and to the firmware table in the README as "never run on any car".
4. Run it on a car with that firmware, with the rescue card prepared. Only then may it be marked `car` and listed as tested, with the car named.

The five firmwares in the table were compared this way against stock jars made with jxe2jar. For MU1438 the `lsd.jxe` came out of the firmware download (`MMX2/mifs-stage2`, an LZOZ image), not from a unit.
