################################################################################
#
# squashfuse-static
#
################################################################################

SQUASHFUSE_STATIC_VERSION = 0.5.2
SQUASHFUSE_STATIC_SOURCE = squashfuse-$(SQUASHFUSE_STATIC_VERSION).tar.gz
SQUASHFUSE_STATIC_SITE = https://github.com/vasi/squashfuse/releases/download/$(SQUASHFUSE_STATIC_VERSION)
SQUASHFUSE_STATIC_FUSE = fuse-2.9.9
SQUASHFUSE_STATIC_LZ4 = lz4-1.9.4
SQUASHFUSE_STATIC_EXTRA_DOWNLOADS = \
	https://github.com/libfuse/libfuse/releases/download/fuse-2.9.9/$(SQUASHFUSE_STATIC_FUSE).tar.gz \
	https://github.com/lz4/lz4/releases/download/v1.9.4/$(SQUASHFUSE_STATIC_LZ4).tar.gz
SQUASHFUSE_STATIC_LICENSE = BSD-2-Clause, LGPL-2.1 (libfuse), BSD-2-Clause (lz4)
SQUASHFUSE_STATIC_DEPENDENCIES = host-pkgconf

define SQUASHFUSE_STATIC_EXTRACT_DEPS
	$(foreach f,$(SQUASHFUSE_STATIC_FUSE) $(SQUASHFUSE_STATIC_LZ4), \
		tar -xzf $(SQUASHFUSE_STATIC_DL_DIR)/$(f).tar.gz -C $(@D)$(sep))
endef
SQUASHFUSE_STATIC_POST_EXTRACT_HOOKS += SQUASHFUSE_STATIC_EXTRACT_DEPS

SQUASHFUSE_STATIC_DEPS = $(@D)/deps

define SQUASHFUSE_STATIC_BUILD_CMDS
	cd $(@D)/$(SQUASHFUSE_STATIC_FUSE) && $(TARGET_CONFIGURE_OPTS) ./configure \
		--host=$(GNU_TARGET_NAME) --prefix=$(SQUASHFUSE_STATIC_DEPS) \
		--enable-static --disable-shared --disable-util --disable-example \
		--disable-mtab && \
		$(MAKE) -C lib install && $(MAKE) -C include install && \
		$(INSTALL) -D -m 0644 fuse.pc $(SQUASHFUSE_STATIC_DEPS)/lib/pkgconfig/fuse.pc
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/$(SQUASHFUSE_STATIC_LZ4)/lib \
		CC="$(TARGET_CC)" AR="$(TARGET_AR)" CFLAGS="$(TARGET_CFLAGS)" liblz4.a
	$(INSTALL) -D -m 0644 $(@D)/$(SQUASHFUSE_STATIC_LZ4)/lib/liblz4.a $(SQUASHFUSE_STATIC_DEPS)/lib/liblz4.a
	$(INSTALL) -D -m 0644 $(@D)/$(SQUASHFUSE_STATIC_LZ4)/lib/lz4.h $(SQUASHFUSE_STATIC_DEPS)/include/lz4.h
	cd $(@D) && $(TARGET_CONFIGURE_OPTS) \
		CFLAGS="$(TARGET_CFLAGS) -DFUSE_USE_VERSION=26" \
		LDFLAGS="$(TARGET_LDFLAGS) -static" \
		PKG_CONFIG_PATH=$(SQUASHFUSE_STATIC_DEPS)/lib/pkgconfig \
		./configure --host=$(GNU_TARGET_NAME) \
		--with-fuse=$(SQUASHFUSE_STATIC_DEPS) \
		--with-lz4=$(SQUASHFUSE_STATIC_DEPS) \
		--without-zlib --without-xz --without-lzo --without-zstd && \
		$(MAKE) squashfuse_ll LDFLAGS="$(TARGET_LDFLAGS) -all-static" \
			FUSE_LIBS="$(SQUASHFUSE_STATIC_DEPS)/lib/libfuse.a" \
			LZ4_LIBS="$(SQUASHFUSE_STATIC_DEPS)/lib/liblz4.a" \
			LIBS="-lpthread -ldl -lrt"
endef

define SQUASHFUSE_STATIC_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/squashfuse_ll \
		$(TARGET_DIR)/usr/share/opendingux-hc/sd/opendingux-hc/bin/squashfuse_ll
	$(TARGET_STRIP) $(TARGET_DIR)/usr/share/opendingux-hc/sd/opendingux-hc/bin/squashfuse_ll
endef

$(eval $(generic-package))
