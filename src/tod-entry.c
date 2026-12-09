/*
 * TOD (Touch OEM Driver) entry point for the ELAN Match-on-Chip 2 driver.
 * Copyright (C) 2026 Melih Cimen
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 2.1 of the License, or (at your option) any later version.
 *
 * Ubuntu ships libfprint built with TOD support: at context init it scans
 * ${FP_TOD_DRIVERS_DIR:-<pkgconfig tod_driversdir>} for shared modules and
 * looks up the symbol below to obtain the driver's GType. Building elanmoc2
 * this way keeps the distro libfprint package untouched.
 */

#include <gmodule.h>

#include "drivers_api.h"
#include "elanmoc2.h"

G_MODULE_EXPORT GType fpi_tod_shared_driver_get_type (void);

G_MODULE_EXPORT GType
fpi_tod_shared_driver_get_type (void)
{
  return fpi_device_elanmoc2_get_type ();
}
