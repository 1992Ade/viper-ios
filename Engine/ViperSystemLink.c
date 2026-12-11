#include "ViperSystemLink.h"
#include "../Shared/ViperLinkProtocol.h"
#include <notify.h>

void viper_link_post_changed(bool probe) {
    if (probe) notify_post(VIPER_NOTE_PROBE);
    notify_post(VIPER_NOTE_APP_CHANGED);
}

static bool read_state(const char *name, int *token, uint64_t *out) {
    if (*token < 0 && notify_register_check(name, token) != NOTIFY_STATUS_OK) {
        *token = -1;
        return false;
    }
    return notify_get_state(*token, out) == NOTIFY_STATUS_OK;
}

bool viper_link_read_alive(uint64_t *out) {
    static int token = -1;
    return read_state(VIPER_KEY_ALIVE, &token, out);
}

bool viper_link_read_status(uint64_t *out) {
    static int token = -1;
    return read_state(VIPER_KEY_STATUS, &token, out);
}

bool viper_link_read_provider(uint64_t *out) {
    static int token = -1;
    return read_state(VIPER_KEY_PROVIDER, &token, out);
}
