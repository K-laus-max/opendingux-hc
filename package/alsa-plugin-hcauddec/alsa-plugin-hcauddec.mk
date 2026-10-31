################################################################################
#
# alsa-plugin-hcauddec
#
################################################################################

ALSA_PLUGIN_HCAUDDEC_SITE = $(BR2_EXTERNAL_OPENDINGUX_HC_PATH)/package/alsa-plugin-hcauddec/src
ALSA_PLUGIN_HCAUDDEC_SITE_METHOD = local
ALSA_PLUGIN_HCAUDDEC_LICENSE = LGPL-2.1+
ALSA_PLUGIN_HCAUDDEC_DEPENDENCIES = alsa-lib

define ALSA_PLUGIN_HCAUDDEC_BUILD_CMDS
	$(TARGET_CC) $(TARGET_CFLAGS) -fPIC -DPIC -shared -Wall \
		-o $(@D)/libasound_module_pcm_hcauddec.so $(@D)/pcm_hcauddec.c \
		$(TARGET_LDFLAGS) -lasound
endef

define ALSA_PLUGIN_HCAUDDEC_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/libasound_module_pcm_hcauddec.so \
		$(TARGET_DIR)/usr/lib/alsa-lib/libasound_module_pcm_hcauddec.so
	$(INSTALL) -D -m 0644 $(@D)/asound.conf $(TARGET_DIR)/etc/asound.conf
endef

$(eval $(generic-package))
