/*
 * Purism Core amalgamated translation unit for the Nim bindings.
 * PSM_COMPAT_VERSION is supplied via passC when -d:purismAbi5 is used.
 */
#ifndef PSM_GIT_HASH
#define PSM_GIT_HASH "v1.1.0"
#endif

#define PURISM_CORE_IMPLEMENTATION
#include "PurismCoreBundle.h"

/*
 * C callback bridge for logging: csmLogFunction takes `const char *`, whereas
 * Nim's `cstring` maps to `char *`. Keeping the user's callback in a static and
 * dispatching through a bridge avoids incompatible function pointer types.
 */
typedef void (*psm_nim_log_cb)(char *);
static psm_nim_log_cb psm_nim_log_cb_stored = 0;

static void psm_nim_log_bridge(const char *message) {
  if (psm_nim_log_cb_stored != 0) {
    psm_nim_log_cb_stored((char *)message);
  }
}

void psm_nim_set_log_function(psm_nim_log_cb cb) {
  psm_nim_log_cb_stored = cb;
  csmSetLogFunction(cb ? psm_nim_log_bridge : 0);
}

psm_nim_log_cb psm_nim_get_log_function(void) {
  return psm_nim_log_cb_stored;
}
