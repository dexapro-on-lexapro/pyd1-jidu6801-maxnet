# Install OpenWrt 25.12.6 on a stock JIDU6801

Use this installer from an existing root shell on a stock JIDU6801. The
installer includes the PYD1 tools and the matching OpenWrt images. It needs
520 free eraseblocks in `ubi2` to create its dedicated volume.

1. Download the installer archive and its SHA-256 file. Verify the archive
   on your computer, then copy it to `/tmp` on the router using the root access
   you already have. Keep the router on a private wired LAN during setup.
   [Installer and checksum](https://github.com/dexapro-on-lexapro/pyd1-jidu6801-maxnet/releases/tag/pyd1-maxnet-25.12.6-preview.1)
2. From the router's stock root shell, extract the archive and run the installer.

   ```sh
   cd /tmp
   tar -xzf pyd1-jidu6801-maxnet-openwrt-25.12.6-preview.1.tar.gz
   sh pyd1-install/install-stock.sh
   ```

   Add `--check` to the last command to check the board and bundle
   before installation.
3. After it reboots, set a root password in LuCI at `https://192.168.1.1/cgi-bin/luci/`
   and then sign in to MaxNet at `https://192.168.1.1/`. MaxNet displays status and
   configuration. Make changes through LuCI during this preview. The first boot verifies the NAND root, LAN
   services, Wi-Fi drivers and watchdog before making later boots automatic.
   If the trial does not confirm, the next reboot stays on stock. Stock
   LAN recovery uses `192.168.31.1`.

The script sets up the existing PYD1 stock-assisted boot path and reserves
its own NAND volume for OpenWrt. The stock Wi-Fi driver stays off while the
handoff is enabled so OpenWrt can initialize the radios. The installer keeps
stock LAN SSH available for recovery.

The NAND image has passed a warm reboot on R3.0.1. Preview 2's new paths
for other firmware versions and occupied `ubi2` storage passed host tests
and still need a JIDU6801 hardware trial.
[Technical details and recovery](DEPLOYMENT.md#nand-backed-openwrt-root)

## Compatibility and storage checks

Stock JIDU6801 R3.0.1 goes straight to the standard installation preflight.
For older or newer stock JIDU6801 releases, the installer checks the kernel
version and architecture, stock module version and checksum, kernel config
excluding Bluetooth settings, visible handoff symbols, PSCI conduit and RAM
ranges. It reports the result and continues with installation if the checks
and the standard deployment preflight pass. The first boot still has to
confirm the installation on that device.

If `ubi2` has enough space, the installer creates its volume without a prompt.
If the sole existing volume is named `openwrt` and removing it would free
enough space, the installer asks whether to permanently delete that volume.
Back up anything you want to keep before answering `yes`. `No`, an empty
answer or end of input cancels installation. Other occupied layouts with
insufficient space require manual review. `--check` reports available space
if `ubi2` is already attached.

To run just the compatibility checks, copy `router/install-stock.sh` to the
router and use the following command from the stock root shell. This mode
needs no image bundle and makes no changes.

```sh
sh /tmp/install-stock.sh --check-abi
```

See the [build instructions](../README.md#build) for the MaxNet variant.
