################################################################################
#
# hcdingux-base
#
################################################################################

HCDINGUX_BASE_SITE = $(BR2_EXTERNAL_HCDINGUX_PATH)/package/hcdingux-base
HCDINGUX_BASE_SITE_METHOD = local
HCDINGUX_BASE_LICENSE = GPL-2.0+
HCDINGUX_BASE_DEPENDENCIES = alsa-lib gmenu2x libopk

define HCDINGUX_BASE_BUILD_CMDS
	$(TARGET_CC) $(TARGET_CFLAGS) -Wall -o $(@D)/hckeyd $(@D)/src/hckeyd.c $(TARGET_LDFLAGS)
	$(TARGET_CC) $(TARGET_CFLAGS) -Wall -I$(BR2_EXTERNAL_HCDINGUX_PATH)/src/hcfb \
		-o $(@D)/hcd-diag $(@D)/src/hcd-diag.c $(TARGET_LDFLAGS) -lasound -lm
endef

define HCDINGUX_BASE_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/hckeyd $(TARGET_DIR)/usr/sbin/hckeyd
	$(INSTALL) -D -m 0755 $(@D)/hcd-diag $(TARGET_DIR)/usr/bin/hcd-diag
	cp -a $(@D)/rootfs/. $(TARGET_DIR)/
	chmod 0755 $(TARGET_DIR)/usr/sbin/hcdingux-init $(TARGET_DIR)/usr/sbin/frontend_start \
		$(TARGET_DIR)/usr/bin/hcd-poweroff $(TARGET_DIR)/usr/bin/hcd-reboot
	rm -rf $(TARGET_DIR)/usr/share/hcdingux/sd
	mkdir -p $(TARGET_DIR)/usr/share/hcdingux
	cp -a $(@D)/sd $(TARGET_DIR)/usr/share/hcdingux/sd
endef

$(eval $(generic-package))
