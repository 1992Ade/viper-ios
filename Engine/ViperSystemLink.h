// ViPER Player — app side of the system-wide (jailbreak) link.
#pragma once
#include <stdbool.h>
#include <stdint.h>
#include "../Shared/ViperLinkProtocol.h"

#ifdef __cplusplus
extern "C" {
#endif

// Posts VIPER_NOTE_APP_CHANGED (and VIPER_NOTE_PROBE when probe is true).
void viper_link_post_changed(bool probe);

// Reads the tweak's notify states. Returns false when unavailable.
bool viper_link_read_alive(uint64_t *out);
bool viper_link_read_status(uint64_t *out);
bool viper_link_read_provider(uint64_t *out);

#ifdef __cplusplus
}
#endif
