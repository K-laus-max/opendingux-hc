################################################################################
#
# squashfuse
#
################################################################################

SQUASHFUSE_VERSION = 0.5.2
SQUASHFUSE_SITE = https://github.com/vasi/squashfuse/releases/download/$(SQUASHFUSE_VERSION)
SQUASHFUSE_LICENSE = BSD-2-Clause
SQUASHFUSE_LICENSE_FILES = LICENSE
SQUASHFUSE_DEPENDENCIES = host-pkgconf libfuse zlib xz lzo zstd
# configure does not derive the API level when --with-fuse is given.
SQUASHFUSE_CONF_ENV = CFLAGS="$(TARGET_CFLAGS) -DFUSE_USE_VERSION=26"
SQUASHFUSE_CONF_OPTS = \
	--with-fuse=$(STAGING_DIR)/usr \
	--with-zlib=$(STAGING_DIR)/usr \
	--with-xz=$(STAGING_DIR)/usr \
	--with-lzo=$(STAGING_DIR)/usr \
	--with-zstd=$(STAGING_DIR)/usr \
	--without-lz4

$(eval $(autotools-package))
