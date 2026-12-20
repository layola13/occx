/* ocmini native stubs: glibc 2.31 floor shims only.
   ocmini links no other C stubs, so without this object the
   prebuilt OCaml runtime/crt references (pthread_*, dl*,
   stat64, fmod/hypot, __isoc23_*, __libc_start_main) resolve
   against the build host's glibc at > 2.31 versions and
   release/build.sh fails the floor check. Same shim set as
   lib/pty_stubs.c and sqrequest/sq_stubs.c (see pty_stubs.c
   for the full rationale); occ keeps sqrequest standalone,
   this copy exists only so the single ocmini binary meets
   the same 2.31 floor. */

#include <pty.h>
#include <stdlib.h>
#include <string.h>
#include <termios.h>
#include <unistd.h>
#include <dlfcn.h>

/* glibc 2.31 (Ubuntu 20.04 / Debian 11, the original's floor)
   compatibility for binaries built on newer glibc (build host
   Ubuntu 24.04, glibc 2.39).

   Dynamic symbols that would otherwise require > GLIBC_2.31, all
   pulled in by the prebuilt OCaml runtime / crt objects, not by
   our code:

   - fmod@GLIBC_2.38, hypot@GLIBC_2.35 (libm new defaults)
   - __isoc23_strtol@GLIBC_2.38 (C23 header redirect)
   - pthread_*, dlopen/dlclose/dlerror/dlsym, forkpty,
     __libc_start_main@GLIBC_2.34 (libpthread/libdl/libutil merged
     into libc in 2.34; on <=2.31 they live in those libraries at
     GLIBC_2.2.5)
   - pthread_sigmask@GLIBC_2.32, stat64/fstat64/lstat64@GLIBC_2.33

   A .symver pin only versions references from the same object, and
   the referencing objects are the prebuilt runtime, so each symbol
   is defined locally here and forwards to the host's real one,
   resolved with dlvsym pinned at GLIBC_2.2.5 from this object
   (the one reference we can pin; release/build.sh adds
   DT_NEEDED libdl/libpthread/libutil so <=2.31 hosts find them).
   stat64 has no 2.2.5 compat symbol left on new glibc, so the
   resolver tries a short version list. Nothing is bundled: the
   binary still dynamically links only system libraries.

   Kept in this always-linked stub object; a separate stub
   archive member defining only these symbols is not pulled by
   the linker (shared libc/libm satisfy the references first).
   On a build host whose runtime references none of these, the
   definitions are harmless forwarders. */

/* x86_64 only: the 2.31 floor and the GLIBC_2.2.5 pin are x86_64
   release concerns. On aarch64 the base version is GLIBC_2.17, so
   fmod/hypot (2.17 + 2.38) resolve to NULL through the version list
   below and the first fmod call segfaults (seen in the TUI). */
#if defined(__linux__) && defined(__GLIBC__) && defined(__x86_64__)

#include <dlfcn.h>
#include <pthread.h>
#include <sys/stat.h>

/* GLIBC_2.2.5 exists only on x86_64; pinning it elsewhere
   (aarch64) breaks the link. Other architectures use the plain
   dlvsym reference and its default version. */
#if defined(__x86_64__)
extern void *ocaml_opencode_dlvsym(void *, const char *, const char *)
    __asm__("dlvsym");
__asm__(".symver dlvsym,dlvsym@GLIBC_2.2.5");
#else
#define ocaml_opencode_dlvsym dlvsym
#endif

static void *ocaml_opencode_resolve(const char *name) {
  static const char *versions[] = {"GLIBC_2.2.5", "GLIBC_2.33",
                                   "GLIBC_2.34", "GLIBC_2.35",
                                   "GLIBC_2.32", NULL};
  for (int i = 0; versions[i]; i++) {
    void *p = ocaml_opencode_dlvsym(RTLD_NEXT, name, versions[i]);
    if (p) return p;
  }
  return NULL;
}

#define OCAML_OPENCODE_SHIM(ret, name, params, args)                       \
  static ret (*ocaml_opencode_real_##name) params;                         \
  ret name params {                                                        \
    if (!ocaml_opencode_real_##name)                                       \
      ocaml_opencode_real_##name =                                         \
          (ret(*) params)ocaml_opencode_resolve(#name);                    \
    return ocaml_opencode_real_##name args;                                \
  }

OCAML_OPENCODE_SHIM(double, hypot, (double x, double y), (x, y))
OCAML_OPENCODE_SHIM(double, fmod, (double x, double y), (x, y))
OCAML_OPENCODE_SHIM(pid_t, forkpty,
                    (int *amaster, char *name, const struct termios *termp,
                     const struct winsize *winp),
                    (amaster, name, termp, winp))
OCAML_OPENCODE_SHIM(int, pthread_create,
                    (pthread_t *thread, const pthread_attr_t *attr,
                     void *(*start)(void *), void *arg),
                    (thread, attr, start, arg))
OCAML_OPENCODE_SHIM(int, pthread_join, (pthread_t thread, void **retval),
                    (thread, retval))
OCAML_OPENCODE_SHIM(int, pthread_once,
                    (pthread_once_t *once, void (*init)(void)),
                    (once, init))
OCAML_OPENCODE_SHIM(int, pthread_key_create,
                    (pthread_key_t *key, void (*destructor)(void *)),
                    (key, destructor))
OCAML_OPENCODE_SHIM(int, pthread_setspecific,
                    (pthread_key_t key, const void *value), (key, value))
OCAML_OPENCODE_SHIM(void *, pthread_getspecific, (pthread_key_t key), (key))
OCAML_OPENCODE_SHIM(int, pthread_mutexattr_init, (pthread_mutexattr_t *attr),
                    (attr))
OCAML_OPENCODE_SHIM(int, pthread_mutexattr_destroy,
                    (pthread_mutexattr_t *attr), (attr))
OCAML_OPENCODE_SHIM(int, pthread_mutexattr_settype,
                    (pthread_mutexattr_t *attr, int type), (attr, type))
OCAML_OPENCODE_SHIM(int, pthread_mutex_trylock, (pthread_mutex_t *mutex),
                    (mutex))
OCAML_OPENCODE_SHIM(int, pthread_sigmask,
                    (int how, const sigset_t *set, sigset_t *oldset),
                    (how, set, oldset))
OCAML_OPENCODE_SHIM(void *, dlopen, (const char *file, int mode), (file, mode))
OCAML_OPENCODE_SHIM(int, dlclose, (void *handle), (handle))
OCAML_OPENCODE_SHIM(char *, dlerror, (void), ())
OCAML_OPENCODE_SHIM(void *, dlsym, (void *handle, const char *name),
                    (handle, name))
OCAML_OPENCODE_SHIM(int, stat64, (const char *path, struct stat64 *buf),
                    (path, buf))
OCAML_OPENCODE_SHIM(int, fstat64, (int fd, struct stat64 *buf), (fd, buf))
OCAML_OPENCODE_SHIM(int, lstat64, (const char *path, struct stat64 *buf),
                    (path, buf))

/* crt1.o references __libc_start_main@GLIBC_2.34 on new glibc;
   define it locally and forward. Runs before constructors, so it
   resolves on first (only) call via the pinned dlvsym. */
int __libc_start_main(int (*main)(int, char **, char **), int argc,
                      char **argv, void (*init)(void), void (*fini)(void),
                      void (*rtld_fini)(void), void *stack_end) {
  typedef int (*start_main_fn)(int (*)(int, char **, char **), int, char **,
                               void (*)(void), void (*)(void),
                               void (*)(void), void *);
  start_main_fn real =
      (start_main_fn)ocaml_opencode_resolve("__libc_start_main");
  return real(main, argc, argv, init, fini, rtld_fini, stack_end);
}

extern long ocaml_opencode_strtol(const char *, char **, int)
    __asm__("strtol");

long __isoc23_strtol(const char *nptr, char **endptr, int base) {
  return ocaml_opencode_strtol(nptr, endptr, base);
}

/* C23 headers redirect sscanf to __isoc23_sscanf@GLIBC_2.38
   (the lowmem2 /proc/self/maps parsing in the other binaries
   hit this); forward to the classic vsscanf so no reference
   in this binary needs the 2.38 symbol. */
#include <stdarg.h>
extern int ocaml_opencode_vsscanf(const char *, const char *, va_list)
    __asm__("vsscanf");

int __isoc23_sscanf(const char *str, const char *format, ...) {
  va_list ap;
  va_start(ap, format);
  int r = ocaml_opencode_vsscanf(str, format, ap);
  va_end(ap);
  return r;
}

#endif
