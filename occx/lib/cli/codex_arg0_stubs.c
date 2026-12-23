/* In-place environ scrub for arg0 startup.
 *
 * Upstream: codex-rs/arg0/src/linux_startup_env.rs (scrub_value) and
 * arg0/src/lib.rs arg0_dispatch (scrub then remove_var for
 * OSC7577_TOKEN / PROGRAM_RESUME_TOKEN).  Linux procfs reads the
 * original environment strings even after unsetenv, so matching
 * values are overwritten with '*' in place (volatile stores, NUL
 * delimiters preserved, duplicate entries scrubbed too) before the
 * entries are removed.  Call only during single-threaded startup,
 * before any helper can inherit the values.
 *
 * Reuse note (ococ): ococ has no environ-scrub counterpart; this is a
 * fresh transcription of the upstream byte rule. */

#include <string.h>
#include <stdlib.h>

#include <caml/mlvalues.h>
#include <caml/memory.h>

extern char **environ;

CAMLprim value codex_arg0_scrub_and_unset(value key_value)
{
  CAMLparam1(key_value);
  const char *key = String_val(key_value);
  size_t key_len = strlen(key);
  char **slot = environ;
  if (slot != NULL) {
    for (; *slot != NULL; slot++) {
      char *entry = *slot;
      if (strncmp(entry, key, key_len) == 0 && entry[key_len] == '=') {
        char *value = entry + key_len + 1;
        size_t i;
        for (i = 0; value[i] != '\0'; i++) {
          ((volatile char *)value)[i] = '*';
        }
      }
    }
  }
  unsetenv(key);
  CAMLreturn(Val_unit);
}
