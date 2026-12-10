<p align="center"><img src="assets/logo.png" width="128" alt=""></p>

# ELAN 04f3:0c90 fingerprint driver for Linux

A driver for the ELAN `04f3:0c90` fingerprint reader (`ELAN:ARM-M4`), built
as a libfprint TOD module. It works with `fprintd`, so you can use the
fingerprint reader to log in, unlock the screen and approve `sudo`/polkit
prompts.

Tested on an ASUS Vivobook K3605VU with Ubuntu 26.04
(libfprint 1.95.1+tod1, fprintd 1.94.5). Other laptops with the same USB ID
should work too, but I have only tested this one.

Check if you have this reader:

```sh
lsusb | grep 04f3:0c90
```

## Why a TOD module

Upstream libfprint does not support `04f3:0c90` yet. Ubuntu and Debian build
libfprint with TOD ("Touch OEM Driver") support, which loads extra drivers
from a folder. So this driver is a separate `.so` file: your libfprint package
stays as it is, and package updates do not overwrite the driver.

## Upstream status

There is an open merge request for official support:
[libfprint !641](https://gitlab.freedesktop.org/libfprint/libfprint/-/merge_requests/641)
(tested on an ASUS Vivobook X1404ZA). It uses the older `elanmoc` driver
instead of `elanmoc2`. When it is merged and your distribution ships that
libfprint version, use upstream and remove this module.

Until then, this module works on Ubuntu and Debian without rebuilding
libfprint. One difference: if a finger is already enrolled on the sensor (for
example in Windows Hello), this driver reuses that slot instead of using a new
one. The sensor only has a few slots, and Linux cannot free them.

## Install

```sh
sudo apt install build-essential pkg-config libfprint-2-tod-dev libfprint-2-dev
git clone https://github.com/melihcimen/elan-04f3-0c90-fingerprint.git
cd elan-04f3-0c90-fingerprint
make
sudo make install
```

`make install` copies the driver to the TOD folder, adds a udev rule and
restarts `fprintd`. Then enroll a finger:

```sh
fprintd-enroll -f right-index-finger
fprintd-verify
```

This is how it looks on my laptop after enrolling one finger:

<img src="assets/terminal-check.png" width="720" alt="lsusb shows 04f3:0c90 and fprintd-list shows one enrolled finger on ELAN Match-on-Chip 2">

To turn on fingerprint login: `sudo pam-auth-update` and select
"Fingerprint authentication".

To try it without installing:

```sh
sudo FP_TOD_DRIVERS_DIR=$PWD fprintd-enroll
```

## Remove

```sh
sudo make uninstall
```

## If you also use Windows

The templates are stored on the sensor itself, and the sensor is shared with
Windows Hello. This driver never deletes anything from the sensor (see
below), so Linux cannot break your Windows Hello setup.

The sensor cannot keep two templates for the same finger. To use the same
finger in both systems:

1. Enroll the finger in Windows Hello first.
2. Then run `fprintd-enroll` on Linux with the same finger. The sensor reports
   that the finger is already enrolled, and the driver reuses that slot.
   Nothing is written to the sensor.

If you remove and re-add the finger in Windows later, its slot number can
change and Linux will stop matching it. Run `fprintd-enroll` again for that
finger.

## Changes from the original driver

This is based on Davide Depau's `elanmoc2` driver
([libfprint fork](https://gitlab.freedesktop.org/Depau/libfprint), branch
`elanmoc2-working`, commit in `UPSTREAM_COMMIT`).

| Change | Why |
|---|---|
| Added `04f3:0c90` to the ID table | So the device is detected |
| New `src/tod-entry.c` | TOD entry point (`fpi_tod_shared_driver_get_type`) |
| No `list` | This firmware cannot list enrolled templates |
| Match by slot number | Same reason: user IDs cannot be read back |
| Reuse the slot if the finger is already enrolled | Share a finger with Windows |
| No `delete` and no `clear_storage` | fprintd could use them to wipe the sensor |
| Retry limit (30) during enroll | An unknown status code caused an endless loop |
| `break` after `IDENTIFY_CHECK_NUM_ENROLLED` | Missing upstream, identify ran twice |
| `g_memdup` -> `g_memdup2` | Deprecation warning with newer glib |

### Why there is no `list`

On this firmware, neither ELAN list command works: `40 ff 12` (elanmoc2)
returns a NAK, and `43 21` (the older elanmoc driver) gets no answer. It is not
needed: fprintd's `ListEnrolledFingers` reads fprintd's own storage on disk,
not the device. Matching does not need it either, because the sensor does the
matching and returns the slot number of the match.

### Why there is no `delete` or `clear_storage`

libfprint turns on `FP_DEVICE_FEATURE_STORAGE` when a driver has `delete` and
either `list` or `clear_storage`. In that state, when fprintd has no saved
prints yet, fprintd 1.94.5 calls `fp_device_clear_storage_sync` before the
first enroll. For this sensor that means **all templates on the chip are
deleted**, including the ones Windows Hello uses. Enrolling the same finger
again would also send a delete command to the sensor.

Because the sensor is shared with Windows, this driver does not register these
two functions. `fprintd-delete` now only removes the Linux record.

### Commands checked on this firmware (1.08)

| Command | What it does | Result |
|---|---|---|
| `40 19` | firmware version | 1.08 |
| `00 0c` | sensor size | 79x79 |
| `40 ff 00` | calibration status | works |
| `40 ff 04` | number of enrolled templates | works |
| `40 ff 01` | enroll step | works (with direction hints) |
| `40 ff 10` | duplicate check | works, returns slot number |
| `40 ff 11` | commit enroll | works |
| `40 ff 03` | identify | works, returns slot number |
| `40 ff 13` | delete | works (not used by this driver) |
| `40 ff 02` | cancel | works |
| `40 ff 12` | finger info | NAK, not on this firmware |
| `43 21` | user ID | no answer, not on this firmware |

## Warning: do not send unknown commands to this sensor

While working on this driver, two things went wrong:

1. Sending `40 ff 14 <mode>` with modes 0/1/2/4/5 deleted the template storage.
   (This driver never uses that command.)
2. Scanning sub-commands `40 ff 00`..`40 ff 7f` locked up the sensor's
   microcontroller. It still showed up on USB but did not answer, and Windows
   showed "Error 10" in Device Manager.

No software reset helped (USB reset, unbind/bind, port disable, `clear_halt`,
`set_configuration`). What fixed it: hold the power button for 15 seconds so
the laptop fully loses power.

## License

LGPL-2.1-or-later, same as libfprint. See [LICENSE](LICENSE).
