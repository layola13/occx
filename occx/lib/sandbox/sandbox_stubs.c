/* Linux sandbox C stubs: prctl/seccomp/memfd/fd plumbing.
 *
 * Upstream: codex-rs/linux-sandbox/src/seccomp.rs
 * (set_no_new_privs: prctl(PR_SET_NO_NEW_PRIVS,1,0,0,0);
 *  install_network_seccomp_filter_on_current_thread via seccompiler
 *  BPF program + apply_filter), mounts.rs (memfd_create
 *  "codex-overlay" backing for ReadOnlyBytes, /dev/null for
 *  FileMask/EmptyFile), proxy_lifecycle.rs (move_fd_above_stdio),
 *  exec_util.rs (clear_cloexec). Baseline: openai/codex 52baeae.
 *
 * ococ reuse: no ococ module has prctl/seccomp (grep zero hits in
 * lib/; PLAN codex-B: sandbox is the largest blank). The stub
 * shape follows ococ lib/spawn_stubs.c / pty_stubs.c conventions
 * (CAMLprim, caml_failwith on error) -- engine layer only, no
 * opencode names or semantics (lion criterion).
 */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <caml/mlvalues.h>
#include <caml/memory.h>
#include <caml/alloc.h>
#include <caml/fail.h>
#include <caml/unixsupport.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/syscall.h>
#include <unistd.h>

#ifdef __linux__
#include <linux/audit.h>
#include <linux/filter.h>
#include <linux/seccomp.h>
#endif

/* seccomp.rs::set_no_new_privs */
CAMLprim value caml_codex_set_no_new_privs(value unit) {
  CAMLparam1(unit);
#ifdef __linux__
  if (prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0) != 0)
    uerror("prctl(PR_SET_NO_NEW_PRIVS)", Nothing);
#else
  caml_failwith("set_no_new_privs: Linux only");
#endif
  CAMLreturn(Val_unit);
}

CAMLprim value caml_codex_get_no_new_privs(value unit) {
  CAMLparam1(unit);
#ifdef __linux__
  int r = prctl(PR_GET_NO_NEW_PRIVS, 0, 0, 0, 0);
  if (r < 0) uerror("prctl(PR_GET_NO_NEW_PRIVS)", Nothing);
  CAMLreturn(Val_int(r));
#else
  caml_failwith("get_no_new_privs: Linux only");
#endif
}

/* seccompiler apply_filter: prctl(PR_SET_SECCOMP,
 * SECCOMP_MODE_FILTER, &prog). [prog] is the classic-BPF program
 * as packed sock_filter records (u16 code, u8 jt, u8 jf, u32 k),
 * compiled by Codex_seccomp.compile_bpf. Caller must have set
 * no_new_privs first (seccomp.rs order). */
CAMLprim value caml_codex_apply_seccomp_filter(value prog) {
  CAMLparam1(prog);
#ifdef __linux__
  mlsize_t len = caml_string_length(prog);
  if (len == 0 || len % sizeof(struct sock_filter) != 0)
    caml_failwith("apply_seccomp_filter: malformed BPF program");
  struct sock_fprog fprog;
  fprog.len = (unsigned short)(len / sizeof(struct sock_filter));
  fprog.filter = (struct sock_filter *)String_val(prog);
  if (prctl(PR_SET_SECCOMP, SECCOMP_MODE_FILTER, &fprog) != 0)
    uerror("prctl(PR_SET_SECCOMP)", Nothing);
#else
  (void)prog;
  caml_failwith("apply_seccomp_filter: Linux only");
#endif
  CAMLreturn(Val_unit);
}

/* mounts.rs ReadOnlyBytes backing: memfd_create("codex-overlay",
 * MFD_CLOEXEC), write bytes, rewind. Returns the fd. */
CAMLprim value caml_codex_memfd_overlay(value bytes) {
  CAMLparam1(bytes);
#ifdef __linux__
  #ifndef MFD_CLOEXEC
#define MFD_CLOEXEC 0x0001U
#endif
  int fd = (int)syscall(SYS_memfd_create, "codex-overlay", MFD_CLOEXEC);
  if (fd < 0) uerror("memfd_create", Nothing);
  const char *p = String_val(bytes);
  mlsize_t left = caml_string_length(bytes);
  while (left > 0) {
    ssize_t n = write(fd, p, left);
    if (n < 0) {
      if (errno == EINTR) continue;
      int e = errno;
      close(fd);
      errno = e;
      uerror("write(memfd)", Nothing);
    }
    p += n;
    left -= (mlsize_t)n;
  }
  if (lseek(fd, 0, SEEK_SET) < 0) {
    int e = errno;
    close(fd);
    errno = e;
    uerror("lseek(memfd)", Nothing);
  }
  CAMLreturn(Val_int(fd));
#else
  (void)bytes;
  caml_failwith("memfd_overlay: Linux only");
#endif
}

/* proxy_lifecycle.rs::move_fd_above_stdio: dup to >= 3 with
 * FD_CLOEXEC, closing the original. */
CAMLprim value caml_codex_move_fd_above_stdio(value fdv) {
  CAMLparam1(fdv);
  int fd = Int_val(fdv);
  if (fd > STDERR_FILENO) CAMLreturn(Val_int(fd));
  int nfd = fcntl(fd, F_DUPFD_CLOEXEC, STDERR_FILENO + 1);
  if (nfd < 0) uerror("fcntl(F_DUPFD_CLOEXEC)", Nothing);
  close(fd);
  CAMLreturn(Val_int(nfd));
}

/* exec_util.rs::clear_cloexec (make_files_inheritable) */
CAMLprim value caml_codex_clear_cloexec(value fdv) {
  CAMLparam1(fdv);
  int fd = Int_val(fdv);
  int flags = fcntl(fd, F_GETFD);
  if (flags < 0) uerror("fcntl(F_GETFD)", Nothing);
  if ((flags & FD_CLOEXEC) == 0) CAMLreturn(Val_unit);
  if (fcntl(fd, F_SETFD, flags & ~FD_CLOEXEC) < 0)
    uerror("fcntl(F_SETFD)", Nothing);
  CAMLreturn(Val_unit);
}

/* fd_mount.rs::take_attachment probe: is this fd open? */
CAMLprim value caml_codex_fd_is_open(value fdv) {
  CAMLparam1(fdv);
  int fd = Int_val(fdv);
  CAMLreturn(Val_bool(fcntl(fd, F_GETFD) >= 0));
}

/* ---- depth round: credential/proxy/helper plumbing ----
 * Upstream: linux_credential_files.rs sealed_file (memfd_create
 * "codex-sandbox", MFD_CLOEXEC|MFD_ALLOW_SEALING, add seals
 * WRITE|GROW|SHRINK|SEAL), credential_file.rs restrict_descriptors
 * (close_range CLOSE_RANGE_CLOEXEC) + verify_procfs,
 * proxy_lifecycle.rs send_listener/receive_listener (SCM_RIGHTS,
 * CMSG_CLOEXEC, TCP listener + IPv4 loopback validation),
 * proxy_routing.rs ensure_loopback_interface_up (SIOCGIFFLAGS/
 * SIOCSIFFLAGS/SIOCSIFADDR on "lo"), helper_mounts.rs statx
 * MNT_ID + MOUNT_ROOT verification, credential pin openat2
 * O_PATH|O_CLOEXEC RESOLVE_NO_SYMLINKS.
 * ococ reuse: stub shape only (lib/spawn_stubs.c conventions);
 * ococ has no memfd-seal/SCM_RIGHTS code (grep zero hits). */
#include <sys/socket.h>
#include <sys/ioctl.h>
#include <sys/stat.h>
#include <sys/sysmacros.h>
#include <sys/statfs.h>
#include <sys/vfs.h>
#include <net/if.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#ifdef __linux__
#include <linux/memfd.h>
/* linux/fcntl.h clashes with glibc fcntl.h; F_* seal constants
 * are defined locally below. */
#endif

#ifndef F_ADD_SEALS
#define F_ADD_SEALS 1033
#define F_GET_SEALS 1034
#define F_SEAL_SEAL 0x0001
#define F_SEAL_SHRINK 0x0002
#define F_SEAL_GROW 0x0004
#define F_SEAL_WRITE 0x0008
#endif
#ifndef MFD_CLOEXEC
#define MFD_CLOEXEC 0x0001U
#define MFD_ALLOW_SEALING 0x0002U
#endif
#ifndef CLOSE_RANGE_CLOEXEC
#define CLOSE_RANGE_CLOEXEC (1U << 2)
#endif
#ifndef SYS_close_range
#define SYS_close_range 436
#endif
#ifndef SYS_memfd_create
#define SYS_memfd_create 319
#endif

/* sealed_file: memfd + write + seals WRITE|GROW|SHRINK|SEAL.
 * Returns fd (caller reopens /proc/self/fd/N for an independent
 * offset, as upstream). */
CAMLprim value caml_codex_sealed_memfd(value name, value bytes) {
  CAMLparam2(name, bytes);
#ifdef __linux__
  int fd = (int)syscall(SYS_memfd_create, String_val(name),
                        MFD_CLOEXEC | MFD_ALLOW_SEALING);
  if (fd < 0) uerror("memfd_create", Nothing);
  const char *p = String_val(bytes);
  mlsize_t left = caml_string_length(bytes);
  while (left > 0) {
    ssize_t n = write(fd, p, left);
    if (n < 0) {
      if (errno == EINTR) continue;
      int e = errno; close(fd); errno = e; uerror("write(memfd)", Nothing);
    }
    p += n; left -= (mlsize_t)n;
  }
  if (fcntl(fd, F_ADD_SEALS,
            F_SEAL_WRITE | F_SEAL_GROW | F_SEAL_SHRINK | F_SEAL_SEAL) < 0) {
    int e = errno; close(fd); errno = e; uerror("fcntl(F_ADD_SEALS)", Nothing);
  }
  CAMLreturn(Val_int(fd));
#else
  (void)name; (void)bytes;
  caml_failwith("sealed_memfd: Linux only");
#endif
}

/* fcntl_get_seals bitmask, or -1 on error (caller maps wording). */
CAMLprim value caml_codex_get_seals(value fdv) {
  CAMLparam1(fdv);
#ifdef __linux__
  CAMLreturn(Val_int(fcntl(Int_val(fdv), F_GET_SEALS)));
#else
  (void)fdv; CAMLreturn(Val_int(-1));
#endif
}

/* restrict_descriptors: close_range(3, UINT_MAX, CLOSE_RANGE_CLOEXEC) */
CAMLprim value caml_codex_close_range_cloexec(value unit) {
  CAMLparam1(unit);
#ifdef __linux__
  if (syscall(SYS_close_range, 3U, UINT_MAX, CLOSE_RANGE_CLOEXEC) != 0)
    uerror("close_range(CLOSE_RANGE_CLOEXEC)", Nothing);
#else
  caml_failwith("close_range_cloexec: Linux only");
#endif
  CAMLreturn(Val_unit);
}

/* codex_process_hardening::disable_process_dumping:
 * prctl(PR_SET_DUMPABLE, 0) */
CAMLprim value caml_codex_disable_process_dumping(value unit) {
  CAMLparam1(unit);
#ifdef __linux__
  if (prctl(PR_SET_DUMPABLE, 0, 0, 0, 0) != 0)
    uerror("prctl(PR_SET_DUMPABLE)", Nothing);
#else
  caml_failwith("disable_process_dumping: Linux only");
#endif
  CAMLreturn(Val_unit);
}

/* proxy_routing.rs prepare_host_proxy_route_spec: the attribution
 * token leaves the process environment before bubblewrap and the
 * bridge threads start (std::env::remove_var). */
CAMLprim value caml_codex_unsetenv(value name) {
  CAMLparam1(name);
  if (unsetenv(String_val(name)) != 0) uerror("unsetenv", name);
  CAMLreturn(Val_unit);
}

/* linux_run_main.rs kill_on_parent_death: match bubblewrap's
 * --die-with-parent even while TERM is blocked; SIGKILL via
 * PR_SET_PDEATHSIG, with the getppid race check. Returns -1 on
 * prctl failure (errno preserved in the second word via the
 * return value pair is overkill: the caller panics with the
 * upstream wording and the OS error text is not byte-pinned). */
CAMLprim value caml_codex_kill_on_parent_death(value parent_pid) {
  CAMLparam1(parent_pid);
#ifdef __linux__
  if (prctl(PR_SET_PDEATHSIG, 9 /* SIGKILL */, 0, 0, 0) != 0)
    CAMLreturn(Val_int(-1));
  if (getppid() != (pid_t)Int_val(parent_pid)) {
    raise(9 /* SIGKILL */);
    _exit(128 + 9);
  }
  CAMLreturn(Val_int(0));
#else
  (void)parent_pid;
  CAMLreturn(Val_int(-1));
#endif
}

/* linux_run_main.rs fork_supervised_child: setpgid(0, 0) puts
 * the bubblewrap child in its own process group. OCaml's Unix
 * module exposes setsid but not setpgid. */
CAMLprim value caml_codex_setpgid_self(value unit) {
  CAMLparam1(unit);
  if (setpgid(0, 0) != 0) uerror("setpgid", Nothing);
  CAMLreturn(Val_unit);
}

/* openat2 RESOLVE_NO_SYMLINKS pin, reduced to open(O_PATH|O_CLOEXEC|
 * O_NOFOLLOW): refuses a final symlink; intermediate symlink
 * resolution difference is registered in COVERAGE.md. */
CAMLprim value caml_codex_open_path_nofollow(value path) {
  CAMLparam1(path);
  int fd = open(String_val(path), O_PATH | O_CLOEXEC | O_NOFOLLOW);
  if (fd < 0) uerror("open(O_PATH|O_NOFOLLOW)", path);
  CAMLreturn(Val_int(fd));
}

/* fcntl F_GETFD flags or -1; F_SETFD with given flags. */
CAMLprim value caml_codex_fcntl_getfd(value fdv) {
  CAMLparam1(fdv);
  CAMLreturn(Val_int(fcntl(Int_val(fdv), F_GETFD)));
}
CAMLprim value caml_codex_fcntl_setfd(value fdv, value flags) {
  CAMLparam2(fdv, flags);
  if (fcntl(Int_val(fdv), F_SETFD, Int_val(flags)) < 0)
    uerror("fcntl(F_SETFD)", Nothing);
  CAMLreturn(Val_unit);
}
CAMLprim value caml_codex_fcntl_getfl(value fdv) {
  CAMLparam1(fdv);
  CAMLreturn(Val_int(fcntl(Int_val(fdv), F_GETFL)));
}

/* send_listener: one byte (LISTENER_MESSAGE=1) + SCM_RIGHTS(listener),
 * MSG_NOSIGNAL, EINTR retry. Returns bytes sent. */
CAMLprim value caml_codex_send_listener(value channel, value listener) {
  CAMLparam2(channel, listener);
  char byte = 1;
  struct iovec iov = { &byte, 1 };
  char control[CMSG_SPACE(sizeof(int))];
  struct msghdr msg;
  memset(&msg, 0, sizeof(msg));
  msg.msg_iov = &iov; msg.msg_iovlen = 1;
  msg.msg_control = control; msg.msg_controllen = sizeof(control);
  struct cmsghdr *cmsg = CMSG_FIRSTHDR(&msg);
  cmsg->cmsg_level = SOL_SOCKET;
  cmsg->cmsg_type = SCM_RIGHTS;
  cmsg->cmsg_len = CMSG_LEN(sizeof(int));
  int fd = Int_val(listener);
  memcpy(CMSG_DATA(cmsg), &fd, sizeof(int));
  ssize_t sent;
  do {
    sent = sendmsg(Int_val(channel), &msg, MSG_NOSIGNAL);
  } while (sent < 0 && errno == EINTR);
  if (sent < 0) uerror("sendmsg(SCM_RIGHTS)", Nothing);
  CAMLreturn(Val_int((int)sent));
}

/* receive_listener: returns (byte, flags_truncated, fd list) with
 * CMSG_CLOEXEC; ownership of every received descriptor passes to
 * the caller even on validation failure (upstream drain rule). */
CAMLprim value caml_codex_receive_listener(value channel) {
  CAMLparam1(channel);
  CAMLlocal2(result, fds);
  char byte = 0;
  struct iovec iov = { &byte, 1 };
  char control[CMSG_SPACE(sizeof(int) * 8)];
  struct msghdr msg;
  memset(&msg, 0, sizeof(msg));
  msg.msg_iov = &iov; msg.msg_iovlen = 1;
  msg.msg_control = control; msg.msg_controllen = sizeof(control);
  ssize_t n;
  do {
    n = recvmsg(Int_val(channel), &msg, MSG_CMSG_CLOEXEC);
  } while (n < 0 && errno == EINTR);
  if (n < 0) uerror("recvmsg(SCM_RIGHTS)", Nothing);
  int received[8]; int count = 0; int unexpected = 0;
  for (struct cmsghdr *cmsg = CMSG_FIRSTHDR(&msg); cmsg != NULL;
       cmsg = CMSG_NXTHDR(&msg, cmsg)) {
    if (cmsg->cmsg_level == SOL_SOCKET && cmsg->cmsg_type == SCM_RIGHTS) {
      int k = (int)((cmsg->cmsg_len - CMSG_LEN(0)) / sizeof(int));
      for (int i = 0; i < k && count < 8; i++)
        memcpy(&received[count++], CMSG_DATA(cmsg) + i * sizeof(int),
               sizeof(int));
    } else unexpected = 1;
  }
  int truncated = (msg.msg_flags & (MSG_CTRUNC | MSG_TRUNC)) != 0;
  fds = Val_emptylist;
  for (int i = count - 1; i >= 0; i--) {
    value cell = caml_alloc(2, 0);
    Store_field(cell, 0, Val_int(received[i]));
    Store_field(cell, 1, fds);
    fds = cell;
  }
  result = caml_alloc_tuple(4);
  Store_field(result, 0, Val_int(n == 1 ? (unsigned char)byte : -1));
  Store_field(result, 1, Val_bool(truncated));
  Store_field(result, 2, Val_bool(unexpected));
  Store_field(result, 3, fds);
  CAMLreturn(result);
}

/* Listener shape check: returns "type protocol acceptconn ip port"
 * for getsockname, type/protocol via SO_TYPE/SO_PROTOCOL. */
CAMLprim value caml_codex_listener_info(value fdv) {
  CAMLparam1(fdv);
  int fd = Int_val(fdv);
  int type = -1, protocol = -1, acceptconn = 0;
  socklen_t len = sizeof(int);
  /* Upstream propagates sockopt/local_addr OS errors instead of
     reporting the InvalidData shape wording. */
  if (getsockopt(fd, SOL_SOCKET, SO_TYPE, &type, &len) < 0)
    uerror("getsockopt(SO_TYPE)", Nothing);
  len = sizeof(int);
  if (getsockopt(fd, SOL_SOCKET, SO_PROTOCOL, &protocol, &len) < 0)
    uerror("getsockopt(SO_PROTOCOL)", Nothing);
  len = sizeof(int);
  if (getsockopt(fd, SOL_SOCKET, SO_ACCEPTCONN, &acceptconn, &len) < 0)
    uerror("getsockopt(SO_ACCEPTCONN)", Nothing);
  struct sockaddr_storage addr;
  socklen_t alen = sizeof(addr);
  char ip[64] = "-";
  int port = 0, family = -1;
  if (getsockname(fd, (struct sockaddr *)&addr, &alen) < 0)
    uerror("getsockname", Nothing);
  if (1) {
    family = addr.ss_family;
    if (family == AF_INET) {
      struct sockaddr_in *sin = (struct sockaddr_in *)&addr;
      inet_ntop(AF_INET, &sin->sin_addr, ip, sizeof(ip));
      port = ntohs(sin->sin_port);
    } else if (family == AF_INET6) {
      struct sockaddr_in6 *sin6 = (struct sockaddr_in6 *)&addr;
      inet_ntop(AF_INET6, &sin6->sin6_addr, ip, sizeof(ip));
      port = ntohs(sin6->sin6_port);
    }
  }
  char buf[160];
  snprintf(buf, sizeof(buf), "%d %d %d %d %s %d",
           type, protocol, acceptconn, family, ip, port);
  CAMLreturn(caml_copy_string(buf));
}

/* ensure_loopback_interface_up: SIOCGIFFLAGS/SIOCSIFFLAGS(IFF_UP) +
 * SIOCSIFADDR 127.0.0.1 on "lo"; EEXIST/EPERM on the address set
 * are tolerated upstream. */
CAMLprim value caml_codex_ensure_loopback_up(value unit) {
  CAMLparam1(unit);
#ifdef __linux__
  int fd = socket(AF_INET, SOCK_DGRAM | SOCK_CLOEXEC, 0);
  if (fd < 0) uerror("socket(AF_INET)", Nothing);
  struct ifreq req;
  memset(&req, 0, sizeof(req));
  memcpy(req.ifr_name, "lo", 3);
  if (ioctl(fd, SIOCGIFFLAGS, &req) < 0) {
    int e = errno; close(fd); errno = e; uerror("ioctl(SIOCGIFFLAGS)", Nothing);
  }
  if (!(req.ifr_flags & IFF_UP)) {
    req.ifr_flags |= IFF_UP;
    if (ioctl(fd, SIOCSIFFLAGS, &req) < 0) {
      int e = errno; close(fd); errno = e; uerror("ioctl(SIOCSIFFLAGS)", Nothing);
    }
  }
  struct ifreq addr_req;
  memset(&addr_req, 0, sizeof(addr_req));
  memcpy(addr_req.ifr_name, "lo", 3);
  struct sockaddr_in *sin = (struct sockaddr_in *)&addr_req.ifr_addr;
  sin->sin_family = AF_INET;
  sin->sin_port = 0;
  sin->sin_addr.s_addr = htonl(INADDR_LOOPBACK);
  if (ioctl(fd, SIOCSIFADDR, &addr_req) < 0 &&
      errno != EEXIST && errno != EPERM) {
    int e = errno; close(fd); errno = e; uerror("ioctl(SIOCSIFADDR)", Nothing);
  }
  close(fd);
#else
  caml_failwith("ensure_loopback_up: Linux only");
#endif
  CAMLreturn(Val_unit);
}

/* helper_mounts statx: "mnt_id mount_root mode size dev_major
 * dev_minor ino fstype rdonly" for a path (AT_SYMLINK_NOFOLLOW=0,
 * STATX_MNT_ID|BASIC_STATS); mnt_id -1 when the mask lacks it. */
#ifdef __linux__
#include <linux/stat.h>
#ifndef SYS_statx
#define SYS_statx 332
#endif
#ifndef ST_RDONLY
#define ST_RDONLY 0x0001
#endif
#ifndef STATX_MNT_ID
#define STATX_MNT_ID 0x00001000U
#endif
#ifndef STATX_ATTR_MOUNT_ROOT
#define STATX_ATTR_MOUNT_ROOT 0x00002000ULL
#endif
#endif
CAMLprim value caml_codex_statx_mount(value path) {
  CAMLparam1(path);
#ifdef __linux__
  struct statx stx;
  memset(&stx, 0, sizeof(stx));
  if (syscall(SYS_statx, AT_FDCWD, String_val(path), 0,
              STATX_BASIC_STATS | STATX_MNT_ID, &stx) != 0)
    uerror("statx", path);
  long long mnt_id = (stx.stx_mask & STATX_MNT_ID)
                         ? (long long)stx.stx_mnt_id : -1;
  int mount_root = (stx.stx_attributes & STATX_ATTR_MOUNT_ROOT) != 0;
  struct statfs sfs;
  long fstype = -1, rdonly = 0;
  if (statfs(String_val(path), &sfs) == 0) {
    fstype = (long)sfs.f_type;
    rdonly = (sfs.f_flags & ST_RDONLY) != 0;
  }
  char buf[256];
  snprintf(buf, sizeof(buf), "%lld %d %u %lld %u %u %lld %ld %ld",
           mnt_id, mount_root, (unsigned)stx.stx_mode,
           (long long)stx.stx_size, stx.stx_dev_major, stx.stx_dev_minor,
           (long long)stx.stx_ino, fstype, rdonly);
  CAMLreturn(caml_copy_string(buf));
#else
  (void)path;
  caml_failwith("statx_mount: Linux only");
#endif
}

/* daemon_mounts MountInputs::read over an opened descriptor:
 * "major minor fstype statx_mnt_id". major/minor from fstat
 * st_dev (file.metadata().dev()), fstype from fstatfs
 * (BTRFS_SUPER_MAGIC check upstream; -1 when fstatfs fails,
 * which upstream collapses to Other), statx_mnt_id from
 * statx(fd, "", AT_EMPTY_PATH, STATX_MNT_ID) (-1 when the call
 * fails or the mask lacks the field; fdinfo is tried first on
 * the OCaml side, as upstream). */
CAMLprim value caml_codex_fd_mount_identity(value fdv) {
  CAMLparam1(fdv);
  int fd = Int_val(fdv);
  struct stat st;
  if (fstat(fd, &st) != 0) uerror("fstat", Nothing);
  long fstype = -1;
  struct statfs sfs;
  if (fstatfs(fd, &sfs) == 0) fstype = (long)sfs.f_type;
  long long mnt_id = -1;
#ifdef __linux__
  struct statx stx;
  memset(&stx, 0, sizeof(stx));
  if (syscall(SYS_statx, fd, "", AT_EMPTY_PATH, STATX_MNT_ID,
              &stx) == 0
      && (stx.stx_mask & STATX_MNT_ID) != 0)
    mnt_id = (long long)stx.stx_mnt_id;
#endif
  char buf[128];
  snprintf(buf, sizeof(buf), "%u %u %ld %lld", major(st.st_dev),
           minor(st.st_dev), fstype, mnt_id);
  CAMLreturn(caml_copy_string(buf));
}

/* major/minor of st_dev for a path, "major:minor" (mountinfo form),
 * plus rdev and file type for credential stdio checks:
 * "major minor rdev_major rdev_minor kind nlink mode size ctime
 *  ctime_nsec" kind: f=file d=dir l=link p=fifo c=char b=block
 *  s=socket ?=other. lstat semantics. */
CAMLprim value caml_codex_lstat_identity(value path) {
  CAMLparam1(path);
  struct stat st;
  if (lstat(String_val(path), &st) != 0) uerror("lstat", path);
  char kind = '?';
  if (S_ISREG(st.st_mode)) kind = 'f';
  else if (S_ISDIR(st.st_mode)) kind = 'd';
  else if (S_ISLNK(st.st_mode)) kind = 'l';
  else if (S_ISFIFO(st.st_mode)) kind = 'p';
  else if (S_ISCHR(st.st_mode)) kind = 'c';
  else if (S_ISBLK(st.st_mode)) kind = 'b';
  else if (S_ISSOCK(st.st_mode)) kind = 's';
  char buf[256];
  snprintf(buf, sizeof(buf), "%u %u %u %u %c %lld %u %lld %lld %ld %lld",
           major(st.st_dev), minor(st.st_dev),
           major(st.st_rdev), minor(st.st_rdev), kind,
           (long long)st.st_nlink, (unsigned)st.st_mode,
           (long long)st.st_size, (long long)st.st_ctime,
           (long)st.st_ctim.tv_nsec, (long long)st.st_ino);
  CAMLreturn(caml_copy_string(buf));
}

/* linux_credential_files.rs stderr_matches: fs::metadata follows
 * symlinks, so a credential reached through an alias path still
 * matches stderr. Same reply shape as caml_codex_lstat_identity,
 * stat semantics. */
CAMLprim value caml_codex_stat_identity(value path) {
  CAMLparam1(path);
  struct stat st;
  if (stat(String_val(path), &st) != 0) uerror("stat", path);
  char kind = '?';
  if (S_ISREG(st.st_mode)) kind = 'f';
  else if (S_ISDIR(st.st_mode)) kind = 'd';
  else if (S_ISLNK(st.st_mode)) kind = 'l';
  else if (S_ISFIFO(st.st_mode)) kind = 'p';
  else if (S_ISCHR(st.st_mode)) kind = 'c';
  else if (S_ISBLK(st.st_mode)) kind = 'b';
  else if (S_ISSOCK(st.st_mode)) kind = 's';
  char buf[256];
  snprintf(buf, sizeof(buf), "%u %u %u %u %c %lld %u %lld %lld %ld %lld",
           major(st.st_dev), minor(st.st_dev),
           major(st.st_rdev), minor(st.st_rdev), kind,
           (long long)st.st_nlink, (unsigned)st.st_mode,
           (long long)st.st_size, (long long)st.st_ctime,
           (long)st.st_ctim.tv_nsec, (long long)st.st_ino);
  CAMLreturn(caml_copy_string(buf));
}

/* fd_mount.rs: descriptor metadata is fstat (File::metadata), not
 * lstat of /proc/self/fd/<fd> (that names the proc symlink itself,
 * whose dev/ino never match the destination). Same reply shape as
 * caml_codex_lstat_identity. */
CAMLprim value caml_codex_fstat_identity(value fd) {
  CAMLparam1(fd);
  struct stat st;
  if (fstat(Int_val(fd), &st) != 0) uerror("fstat", Nothing);
  char kind = '?';
  if (S_ISREG(st.st_mode)) kind = 'f';
  else if (S_ISDIR(st.st_mode)) kind = 'd';
  else if (S_ISLNK(st.st_mode)) kind = 'l';
  else if (S_ISFIFO(st.st_mode)) kind = 'p';
  else if (S_ISCHR(st.st_mode)) kind = 'c';
  else if (S_ISBLK(st.st_mode)) kind = 'b';
  else if (S_ISSOCK(st.st_mode)) kind = 's';
  char buf[256];
  snprintf(buf, sizeof(buf), "%u %u %u %u %c %lld %u %lld %lld %ld %lld",
           major(st.st_dev), minor(st.st_dev),
           major(st.st_rdev), minor(st.st_rdev), kind,
           (long long)st.st_nlink, (unsigned)st.st_mode,
           (long long)st.st_size, (long long)st.st_ctime,
           (long)st.st_ctim.tv_nsec, (long long)st.st_ino);
  CAMLreturn(caml_copy_string(buf));
}

/* ---- synthetic-mount registry + TUN namespace batch ----
 * Upstream: linux_run_main.rs register_mounts/mount_parent/
 * release_targets/lock_registry (openat O_PATH|O_NOFOLLOW,
 * mkdirat, unlinkat AT_REMOVEDIR, flock lease), bwrap.rs
 * verify_pin (statat SYMLINK_NOFOLLOW identity), bundled_bwrap.rs
 * RLIMIT_FSIZE seal bound, tcp_namespace.rs create (unshare
 * NEWUSER|NEWNET, id maps, TUNSETIFF codextun, ifaddr/routes,
 * DNS sockets, capability drop). ococ shape: spawn_stubs.c. */
#include <signal.h>
#include <sys/file.h>
#include <sys/resource.h>
#ifdef __linux__
#include <linux/if_tun.h>
#include <linux/route.h>
#include <sched.h>
/* struct in6_ifreq from linux/ipv6.h (header clashes with glibc fcntl) */
struct in6_ifreq {
  struct in6_addr ifr6_addr;
  unsigned int ifr6_prefixlen;
  int ifr6_ifindex;
};
/* linux/capability.h pulls asm headers that clash with glibc;
 * libcap's sys/capability.h is not installed. Define the capset
 * ABI locally (values from linux/capability.h). */
#ifndef _LINUX_CAPABILITY_VERSION_3
#define _LINUX_CAPABILITY_VERSION_3 0x20080522
struct __user_cap_header_struct {
  unsigned int version;
  int pid;
};
struct __user_cap_data_struct {
  unsigned int effective;
  unsigned int permitted;
  unsigned int inheritable;
};
#endif
#ifndef CAP_SETFCAP
#define CAP_SETFCAP 31
#endif
#endif

/* openat(dirfd, name, flags, mode); flags are raw Linux O_* bits
 * composed by the OCaml side from the constants below. */
CAMLprim value caml_codex_openat_flags(value dirfd, value name,
                                       value flags, value mode) {
  CAMLparam4(dirfd, name, flags, mode);
  int fd = openat(Int_val(dirfd), String_val(name), Int_val(flags),
                  (mode_t)Int_val(mode));
  if (fd < 0) uerror("openat", name);
  CAMLreturn(Val_int(fd));
}
CAMLprim value caml_codex_mkdirat(value dirfd, value name, value mode) {
  CAMLparam3(dirfd, name, mode);
  if (mkdirat(Int_val(dirfd), String_val(name), (mode_t)Int_val(mode)) < 0)
    uerror("mkdirat", name);
  CAMLreturn(Val_unit);
}
CAMLprim value caml_codex_unlinkat(value dirfd, value name, value flags) {
  CAMLparam3(dirfd, name, flags);
  if (unlinkat(Int_val(dirfd), String_val(name), Int_val(flags)) < 0)
    uerror("unlinkat", name);
  CAMLreturn(Val_unit);
}
/* flock(fd, LOCK_EX [| LOCK_NB]); returns 0 locked, 1 would-block. */
CAMLprim value caml_codex_flock_excl(value fdv, value nonblock) {
  CAMLparam2(fdv, nonblock);
  int op = LOCK_EX | (Bool_val(nonblock) ? LOCK_NB : 0);
  while (flock(Int_val(fdv), op) < 0) {
    if (errno == EINTR) continue;
    if (errno == EWOULDBLOCK) CAMLreturn(Val_int(1));
    uerror("flock(LOCK_EX)", Nothing);
  }
  CAMLreturn(Val_int(0));
}
CAMLprim value caml_codex_fchmod_fd(value fdv, value mode) {
  CAMLparam2(fdv, mode);
  if (fchmod(Int_val(fdv), (mode_t)Int_val(mode)) < 0)
    uerror("fchmod", Nothing);
  CAMLreturn(Val_unit);
}
/* fstatat(dirfd, name, AT_SYMLINK_NOFOLLOW) identity string:
 * "dev ino kind size nlink uid mode" kind f/d/l/p/c/b/s/?. */
CAMLprim value caml_codex_statat_identity(value dirfd, value name) {
  CAMLparam2(dirfd, name);
  struct stat st;
  if (fstatat(Int_val(dirfd), String_val(name), &st, AT_SYMLINK_NOFOLLOW) < 0)
    uerror("fstatat", name);
  char kind = '?';
  if (S_ISREG(st.st_mode)) kind = 'f';
  else if (S_ISDIR(st.st_mode)) kind = 'd';
  else if (S_ISLNK(st.st_mode)) kind = 'l';
  else if (S_ISFIFO(st.st_mode)) kind = 'p';
  else if (S_ISCHR(st.st_mode)) kind = 'c';
  else if (S_ISBLK(st.st_mode)) kind = 'b';
  else if (S_ISSOCK(st.st_mode)) kind = 's';
  char buf[256];
  snprintf(buf, sizeof(buf), "%lld %lld %c %lld %lld %u %u",
           (long long)st.st_dev, (long long)st.st_ino, kind,
           (long long)st.st_size, (long long)st.st_nlink,
           (unsigned)st.st_uid, (unsigned)st.st_mode);
  CAMLreturn(caml_copy_string(buf));
}
/* process_is_active: kill(pid,0); active unless ESRCH. */
CAMLprim value caml_codex_process_is_active(value pid) {
  CAMLparam1(pid);
  if (kill((pid_t)Int_val(pid), 0) == 0) CAMLreturn(Val_bool(1));
  CAMLreturn(Val_bool(errno != ESRCH));
}
/* RLIMIT_FSIZE bound for the sealed bundled-bwrap copy; returns
 * the previous soft limit so the caller can restore it. */
CAMLprim value caml_codex_set_rlimit_fsize(value bytes) {
  CAMLparam1(bytes);
  struct rlimit rl;
  if (getrlimit(RLIMIT_FSIZE, &rl) < 0) uerror("getrlimit", Nothing);
  long long prev = (long long)rl.rlim_cur;
  rl.rlim_cur = (rlim_t)Int_val(bytes);
  if (setrlimit(RLIMIT_FSIZE, &rl) < 0) uerror("setrlimit", Nothing);
  CAMLreturn(Val_int(prev > 0x3fffffffLL ? 0x3fffffff : (int)prev));
}
/* MFD_EXEC sealed memfd variant (bundled_bwrap.rs seal). */
CAMLprim value caml_codex_sealed_memfd_exec(value name, value bytes) {
  CAMLparam2(name, bytes);
#ifdef __linux__
#ifndef MFD_EXEC
#define MFD_EXEC 0x0010U
#endif
  /* syscall form like the other memfd sites: no <sys/memfd.h>
   * declaration dependency (implicit-decl warning, glibc floor). */
  int fd = (int)syscall(SYS_memfd_create, String_val(name),
                        MFD_CLOEXEC | MFD_ALLOW_SEALING | MFD_EXEC);
  if (fd < 0 && errno == EINVAL) /* pre-6.3 kernel: no MFD_EXEC */
    fd = (int)syscall(SYS_memfd_create, String_val(name),
                      MFD_CLOEXEC | MFD_ALLOW_SEALING);
  if (fd < 0) uerror("memfd_create(MFD_EXEC)", name);
  const char *data = String_val(bytes);
  size_t len = caml_string_length(bytes), off = 0;
  while (off < len) {
    ssize_t n = write(fd, data + off, len - off);
    if (n < 0) { int e = errno; close(fd); errno = e;
                 uerror("write(memfd)", Nothing); }
    off += (size_t)n;
  }
  if (fcntl(fd, F_ADD_SEALS,
            F_SEAL_SHRINK | F_SEAL_GROW | F_SEAL_WRITE | F_SEAL_SEAL) < 0) {
    int e = errno; close(fd); errno = e;
    uerror("fcntl(F_ADD_SEALS)", Nothing);
  }
  CAMLreturn(Val_int(fd));
#else
  (void)name; (void)bytes;
  caml_failwith("sealed_memfd_exec: Linux only");
#endif
}

#ifdef __linux__
static int codex_ioctl_or_err(int fd, unsigned long req, void *rec) {
  return ioctl(fd, req, rec) < 0 ? -1 : 0;
}
static int codex_write_proc(const char *path, const char *text) {
  int fd = open(path, O_WRONLY | O_CLOEXEC);
  if (fd < 0) return -1;
  size_t len = strlen(text), off = 0;
  while (off < len) {
    ssize_t n = write(fd, text + off, len - off);
    if (n < 0) { int e = errno; close(fd); errno = e; return -1; }
    off += (size_t)n;
  }
  return close(fd);
}
struct codex_in6_route {
  struct in6_addr dst, src, gateway;
  uint32_t kind;
  uint16_t dst_len, src_len;
  uint32_t metric;
  unsigned long info;
  uint32_t flags;
  int ifindex;
};
#endif
/* tcp_namespace.rs create(): unshare NEWUSER|NEWNET, identity
 * uid/gid maps (setgroups deny), /dev/net/tun codextun
 * IFF_TUN|IFF_NO_PI up with 192.0.2.1/32 + 2001:db8::1/128 and
 * default routes, DNS udp+tcp bound 127.0.0.53:53, no_new_privs,
 * capability set reduced to SETFCAP iff uid==0. Returns
 * (tun, udp, tcp) raw fds; move-above-stdio is the caller's
 * proxy_lifecycle step. Single-threaded launcher only. */
CAMLprim value caml_codex_tcp_namespace_create(value unit) {
  CAMLparam1(unit);
#ifdef __linux__
  uid_t uid = geteuid();
  gid_t gid = getegid();
  if (unshare(CLONE_NEWUSER | CLONE_NEWNET) < 0)
    uerror("unshare(NEWUSER|NEWNET)", Nothing);
  char text[64];
  snprintf(text, sizeof(text), "%u %u 1\n", uid, uid);
  if (codex_write_proc("/proc/self/uid_map", text) < 0)
    uerror("write(uid_map)", Nothing);
  if (codex_write_proc("/proc/self/setgroups", "deny") < 0)
    uerror("write(setgroups)", Nothing);
  snprintf(text, sizeof(text), "%u %u 1\n", gid, gid);
  if (codex_write_proc("/proc/self/gid_map", text) < 0)
    uerror("write(gid_map)", Nothing);
  int tun = open("/dev/net/tun", O_RDWR | O_NOFOLLOW | O_CLOEXEC);
  if (tun < 0) uerror("open(/dev/net/tun)", Nothing);
  /* ensure_loopback_interface_up (proxy_routing.rs) */
  {
    int lo = socket(AF_INET, SOCK_DGRAM | SOCK_CLOEXEC, 0);
    if (lo < 0) uerror("socket(lo)", Nothing);
    struct ifreq req; memset(&req, 0, sizeof(req));
    memcpy(req.ifr_name, "lo", 3);
    if (ioctl(lo, SIOCGIFFLAGS, &req) < 0) uerror("ioctl(SIOCGIFFLAGS lo)", Nothing);
    if (!(req.ifr_flags & IFF_UP)) {
      req.ifr_flags |= IFF_UP;
      if (ioctl(lo, SIOCSIFFLAGS, &req) < 0) uerror("ioctl(SIOCSIFFLAGS lo)", Nothing);
    }
    struct ifreq areq; memset(&areq, 0, sizeof(areq));
    memcpy(areq.ifr_name, "lo", 3);
    struct sockaddr_in *sin = (struct sockaddr_in *)&areq.ifr_addr;
    sin->sin_family = AF_INET; sin->sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    if (ioctl(lo, SIOCSIFADDR, &areq) < 0 && errno != EEXIST && errno != EPERM)
      uerror("ioctl(SIOCSIFADDR lo)", Nothing);
    close(lo);
  }
  struct ifreq iface;
  memset(&iface, 0, sizeof(iface));
  memcpy(iface.ifr_name, "codextun", 9);
  iface.ifr_flags = IFF_TUN | IFF_NO_PI;
  if (codex_ioctl_or_err(tun, TUNSETIFF, &iface) < 0)
    uerror("ioctl(TUNSETIFF)", Nothing);
  int v4 = socket(AF_INET, SOCK_DGRAM | SOCK_CLOEXEC, 0);
  int v6 = socket(AF_INET6, SOCK_DGRAM | SOCK_CLOEXEC, 0);
  if (v4 < 0 || v6 < 0) uerror("socket(dgram)", Nothing);
  if (codex_ioctl_or_err(v4, SIOCGIFFLAGS, &iface) < 0)
    uerror("ioctl(SIOCGIFFLAGS)", Nothing);
  iface.ifr_flags |= IFF_UP;
  if (codex_ioctl_or_err(v4, SIOCSIFFLAGS, &iface) < 0)
    uerror("ioctl(SIOCSIFFLAGS)", Nothing);
  int index = (int)if_nametoindex("codextun");
  if (index == 0) uerror("if_nametoindex", Nothing);
  struct sockaddr_in addr;
  memset(&addr, 0, sizeof(addr));
  addr.sin_family = AF_INET;
  addr.sin_addr.s_addr = htonl(0xc0000201u); /* 192.0.2.1 */
  memcpy(&iface.ifr_addr, &addr, sizeof(addr));
  if (codex_ioctl_or_err(v4, SIOCSIFADDR, &iface) < 0)
    uerror("ioctl(SIOCSIFADDR)", Nothing);
  addr.sin_addr.s_addr = 0xffffffffu;
  memcpy(&iface.ifr_netmask, &addr, sizeof(addr));
  if (codex_ioctl_or_err(v4, SIOCSIFNETMASK, &iface) < 0)
    uerror("ioctl(SIOCSIFNETMASK)", Nothing);
  struct in6_ifreq addr6;
  memset(&addr6, 0, sizeof(addr6));
  addr6.ifr6_addr.s6_addr[0] = 0x20; addr6.ifr6_addr.s6_addr[1] = 0x01;
  addr6.ifr6_addr.s6_addr[2] = 0x0d; addr6.ifr6_addr.s6_addr[3] = 0xb8;
  addr6.ifr6_addr.s6_addr[15] = 1;
  addr6.ifr6_prefixlen = 128;
  addr6.ifr6_ifindex = index;
  if (codex_ioctl_or_err(v6, SIOCSIFADDR, &addr6) < 0)
    uerror("ioctl(SIOCSIFADDR6)", Nothing);
  struct rtentry route;
  memset(&route, 0, sizeof(route));
  route.rt_dst.sa_family = AF_INET;
  route.rt_genmask.sa_family = AF_INET;
  route.rt_gateway.sa_family = AF_INET;
  route.rt_flags = RTF_UP;
  route.rt_dev = iface.ifr_name;
  if (codex_ioctl_or_err(v4, SIOCADDRT, &route) < 0)
    uerror("ioctl(SIOCADDRT)", Nothing);
  struct codex_in6_route route6;
  memset(&route6, 0, sizeof(route6));
  route6.ifindex = index;
  route6.flags = RTF_UP;
  route6.metric = 1;
  if (codex_ioctl_or_err(v6, SIOCADDRT, &route6) < 0)
    uerror("ioctl(SIOCADDRT6)", Nothing);
  close(v4); close(v6);
  struct sockaddr_in dns;
  memset(&dns, 0, sizeof(dns));
  dns.sin_family = AF_INET;
  dns.sin_port = htons(53);
  dns.sin_addr.s_addr = htonl(0x7f000035u); /* 127.0.0.53 */
  int udp = socket(AF_INET, SOCK_DGRAM | SOCK_CLOEXEC, 0);
  if (udp < 0 || bind(udp, (struct sockaddr *)&dns, sizeof(dns)) < 0)
    uerror("bind(dns udp)", Nothing);
  int tcp = socket(AF_INET, SOCK_STREAM | SOCK_CLOEXEC, 0);
  if (tcp < 0 || bind(tcp, (struct sockaddr *)&dns, sizeof(dns)) < 0 ||
      listen(tcp, 128) < 0)
    uerror("bind(dns tcp)", Nothing);
  if (prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0) < 0)
    uerror("prctl(PR_SET_NO_NEW_PRIVS)", Nothing);
  struct __user_cap_header_struct hdr = { _LINUX_CAPABILITY_VERSION_3, 0 };
  struct __user_cap_data_struct data[2];
  memset(data, 0, sizeof(data));
  if (uid == 0) {
    data[0].effective |= 1u << CAP_SETFCAP;
    data[0].permitted |= 1u << CAP_SETFCAP;
  }
  if (syscall(SYS_capset, &hdr, data) < 0) uerror("capset", Nothing);
  CAMLlocal1(result);
  result = caml_alloc_tuple(3);
  Store_field(result, 0, Val_int(tun));
  Store_field(result, 1, Val_int(udp));
  Store_field(result, 2, Val_int(tcp));
  CAMLreturn(result);
#else
  (void)unit;
  caml_failwith("tcp_namespace_create: Linux only");
#endif
}

/* spawn.rs PTY arm: openpty pair (master, slave), CLOEXEC both.
 * ococ pty_stubs.c shape. */
#include <pty.h>
CAMLprim value caml_codex_openpty(value unit) {
  CAMLparam1(unit);
  int master = -1, slave = -1;
  if (openpty(&master, &slave, NULL, NULL, NULL) < 0)
    uerror("openpty", Nothing);
  fcntl(master, F_SETFD, FD_CLOEXEC);
  fcntl(slave, F_SETFD, FD_CLOEXEC);
  CAMLlocal1(result);
  result = caml_alloc_tuple(2);
  Store_field(result, 0, Val_int(master));
  Store_field(result, 1, Val_int(slave));
  CAMLreturn(result);
}

/* proxy_lifecycle_tests.rs send_descriptors helper shape: one
 * payload byte plus SCM_RIGHTS over an arbitrary descriptor list
 * (malformed-handoff probes).  Returns bytes sent. */
CAMLprim value caml_codex_send_descriptors(value channel, value payload,
                                           value fds) {
  CAMLparam3(channel, payload, fds);
  int count = 0;
  for (value cell = fds; cell != Val_emptylist; cell = Field(cell, 1))
    count++;
  char byte = (char)Int_val(payload);
  struct iovec iov = { &byte, 1 };
  char control[CMSG_SPACE(sizeof(int) * 16)];
  struct msghdr msg;
  memset(&msg, 0, sizeof(msg));
  msg.msg_iov = &iov; msg.msg_iovlen = 1;
  if (count > 0) {
    msg.msg_control = control;
    msg.msg_controllen = CMSG_SPACE(sizeof(int) * count);
    struct cmsghdr *cmsg = CMSG_FIRSTHDR(&msg);
    cmsg->cmsg_level = SOL_SOCKET;
    cmsg->cmsg_type = SCM_RIGHTS;
    cmsg->cmsg_len = CMSG_LEN(sizeof(int) * count);
    int i = 0;
    for (value cell = fds; cell != Val_emptylist; cell = Field(cell, 1))
      ((int *)CMSG_DATA(cmsg))[i++] = Int_val(Field(cell, 0));
  }
  ssize_t sent;
  do {
    sent = sendmsg(Int_val(channel), &msg, MSG_NOSIGNAL);
  } while (sent < 0 && errno == EINTR);
  if (sent < 0) uerror("sendmsg(SCM_RIGHTS)", Nothing);
  CAMLreturn(Val_int((int)sent));
}

/* credential_file_env_tests.rs fixture: memfd CLOEXEC|ALLOW_SEALING
 * with bytes written and offset left at end, no seals added. */
CAMLprim value caml_codex_memfd_unsealed(value name, value bytes) {
  CAMLparam2(name, bytes);
#ifdef __linux__
  int fd = (int)syscall(SYS_memfd_create, String_val(name),
                        MFD_CLOEXEC | MFD_ALLOW_SEALING);
  if (fd < 0) uerror("memfd_create", Nothing);
  const char *p = String_val(bytes);
  mlsize_t left = caml_string_length(bytes);
  while (left > 0) {
    ssize_t n = write(fd, p, left);
    if (n < 0) {
      if (errno == EINTR) continue;
      int e = errno; close(fd); errno = e; uerror("write(memfd)", Nothing);
    }
    p += n; left -= (mlsize_t)n;
  }
  CAMLreturn(Val_int(fd));
#else
  (void)name; (void)bytes;
  caml_failwith("memfd_unsealed: Linux only");
#endif
}

/* proxy_routing_tests.rs fixture: SO_LINGER with a zero timeout,
 * so closing the peer sends RST instead of FIN. */
CAMLprim value caml_codex_set_linger_zero(value fd) {
  CAMLparam1(fd);
  struct linger linger_opt = { 1, 0 };
  if (setsockopt(Int_val(fd), SOL_SOCKET, SO_LINGER, &linger_opt,
                 sizeof(linger_opt)) < 0)
    uerror("setsockopt(SO_LINGER)", Nothing);
  CAMLreturn(Val_unit);
}
