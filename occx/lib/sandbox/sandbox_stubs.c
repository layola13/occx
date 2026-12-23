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
#include <linux/fcntl.h>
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
  getsockopt(fd, SOL_SOCKET, SO_TYPE, &type, &len);
  len = sizeof(int);
  getsockopt(fd, SOL_SOCKET, SO_PROTOCOL, &protocol, &len);
  len = sizeof(int);
  getsockopt(fd, SOL_SOCKET, SO_ACCEPTCONN, &acceptconn, &len);
  struct sockaddr_storage addr;
  socklen_t alen = sizeof(addr);
  char ip[64] = "-";
  int port = 0, family = -1;
  if (getsockname(fd, (struct sockaddr *)&addr, &alen) == 0) {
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
