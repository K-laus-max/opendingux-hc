################################################################################
#
# opendingux-hc-base
#
################################################################################

OPENDINGUX_HC_BASE_SITE = $(BR2_EXTERNAL_OPENDINGUX_HC_PATH)/package/opendingux-hc-base
OPENDINGUX_HC_BASE_SITE_METHOD = local
OPENDINGUX_HC_BASE_LICENSE = GPL-2.0+
OPENDINGUX_HC_BASE_DEPENDENCIES = alsa-lib gmenu2x libopk

define OPENDINGUX_HC_BASE_BUILD_CMDS
	$(TARGET_CC) $(TARGET_CFLAGS) -Wall -o $(@D)/hckeyd $(@D)/src/hckeyd.c $(TARGET_LDFLAGS)
	$(TARGET_CC) $(TARGET_CFLAGS) -Wall -o $(@D)/hcjoyd $(@D)/src/hcjoyd.c $(TARGET_LDFLAGS)
	$(TARGET_CC) $(TARGET_CFLAGS) -Wall -I$(BR2_EXTERNAL_OPENDINGUX_HC_PATH)/src/hcfb \
		-o $(@D)/odhc-diag $(@D)/src/odhc-diag.c $(TARGET_LDFLAGS) -lasound -lm
endef

define OPENDINGUX_HC_BASE_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/hckeyd $(TARGET_DIR)/usr/sbin/hckeyd
	$(INSTALL) -D -m 0755 $(@D)/hcjoyd $(TARGET_DIR)/usr/sbin/hcjoyd
	$(INSTALL) -D -m 0755 $(@D)/odhc-diag $(TARGET_DIR)/usr/bin/odhc-diag
	cp -a $(@D)/rootfs/. $(TARGET_DIR)/
	chmod 0755 $(TARGET_DIR)/usr/sbin/opendingux-hc-init $(TARGET_DIR)/usr/sbin/frontend_start \
		$(TARGET_DIR)/usr/bin/odhc-poweroff $(TARGET_DIR)/usr/bin/odhc-reboot
	rm -rf $(TARGET_DIR)/usr/share/opendingux-hc/sd
	mkdir -p $(TARGET_DIR)/usr/share/opendingux-hc
	cp -a $(@D)/sd $(TARGET_DIR)/usr/share/opendingux-hc/sd
endef

$(eval $(generic-package))
