/* bionic linker64 launch simulation for the Android musl
 * static-pie package.
 *
 * Play Termux cannot execve files in the app data directory
 * (SELinux W^X); termux-exec rewrites execs to
 * /system/bin/linker64 <elf>.  So our binaries are loaded by
 * bionic's linker, which (a) requires ET_DYN + PT_PHDR,
 * (b) applies RELATIVE relocations itself, and (c) mprotects
 * the GNU_RELRO segment read-only before jumping to the entry
 * point.  musl's rcrt1 entry then re-applies relocations by
 * writing through them; with RELRO pages locked the first
 * write segfaults before main (real-phone failure, while the
 * termux-docker gate -- direct kernel exec, nobody pre-locks
 * RELRO -- passed).  The fix is -z norelro on every bundled
 * binary; this simulator is the gate that catches the class:
 * it maps the ELF, applies RELATIVE relocs, mprotects RELRO
 * full pages read-only, builds an auxv like linker64, and
 * jumps to the entry point.  A RELRO build segfaults here;
 * a norelro build runs.
 *
 * Auxv shape is the REAL linker64 one (device evidence
 * 2026-12-22): AT_BASE=0 and AT_PHDR pointing at linker64's
 * OWN phdrs, whose PT_DYNAMIC p_vaddr (0x1261a8 on the test
 * device) musl _dlstart then uses to derive a wrong load
 * base; its relocation loop walks off the image and
 * segfaults (opencode-fast/sqlite3; small-rela binaries
 * survived by luck).  The android-entry.S stub rewrites
 * AT_PHDR/AT_PHNUM/AT_BASE before musl _start.  This sim
 * therefore passes a fake linker phdr array, NOT the
 * program's: a build without the entry stub segfaults here
 * exactly as on the phone.
 *
 * Usage: bionic-linker-sim <elf> [args...]
 * Exit status is the loaded program's.
 */
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/mman.h>
#include <elf.h>

#if defined(__aarch64__)
#define R_RELATIVE R_AARCH64_RELATIVE
#elif defined(__x86_64__)
#define R_RELATIVE R_X86_64_RELATIVE
#else
#error "unsupported arch"
#endif

int main(int argc, char **argv) {
  if (argc < 2) { fprintf(stderr, "usage: sim prog [args]\n"); return 2; }
  int fd = open(argv[1], O_RDONLY);
  if (fd < 0) { perror("open"); return 2; }
  Elf64_Ehdr eh;
  if (read(fd, &eh, sizeof eh) != (ssize_t)sizeof eh) return 2;
  if (eh.e_phnum > 64) return 2;
  Elf64_Phdr ph[64];
  lseek(fd, eh.e_phoff, SEEK_SET);
  if (read(fd, ph, eh.e_phnum * sizeof(Elf64_Phdr)) !=
      (ssize_t)(eh.e_phnum * sizeof(Elf64_Phdr))) return 2;
  long pagesz = sysconf(_SC_PAGESIZE);
  size_t lo = ~(size_t)0, hi = 0;
  for (int i = 0; i < eh.e_phnum; i++) if (ph[i].p_type == PT_LOAD) {
    size_t a = ph[i].p_vaddr & ~(size_t)(pagesz - 1);
    size_t b = (ph[i].p_vaddr + ph[i].p_memsz + pagesz - 1) & ~(size_t)(pagesz - 1);
    if (a < lo) lo = a;
    if (b > hi) hi = b;
  }
  char *base = mmap(NULL, hi - lo, PROT_NONE,
                    MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
  if (base == MAP_FAILED) { perror("mmap reserve"); return 2; }
  base -= lo;
  for (int i = 0; i < eh.e_phnum; i++) if (ph[i].p_type == PT_LOAD) {
    size_t a = ph[i].p_vaddr & ~(size_t)(pagesz - 1);
    size_t len = ((ph[i].p_vaddr + ph[i].p_memsz + pagesz - 1) &
                  ~(size_t)(pagesz - 1)) - a;
    int prot = PROT_READ | PROT_WRITE; /* writable while relocating */
    if (ph[i].p_flags & PF_X) prot |= PROT_EXEC;
    /* Anonymous backing + pread: file-backed mapping would
       SIGBUS on BSS pages past EOF (opencode-fast .bss), and
       the exact backing type is not what this gate tests. */
    if (mmap(base + a, len, prot,
             MAP_PRIVATE | MAP_ANONYMOUS | MAP_FIXED, -1, 0) ==
        MAP_FAILED) { perror("mmap load"); return 2; }
    size_t done = 0;
    while (done < ph[i].p_filesz) {
      ssize_t n = pread(fd, base + ph[i].p_vaddr + done,
                        ph[i].p_filesz - done, ph[i].p_offset + done);
      if (n <= 0) { perror("pread load"); return 2; }
      done += n;
    }
  }
  Elf64_Dyn *dyn = NULL;
  for (int i = 0; i < eh.e_phnum; i++)
    if (ph[i].p_type == PT_DYNAMIC) dyn = (Elf64_Dyn *)(base + ph[i].p_vaddr);
  Elf64_Rela *rela = NULL;
  size_t relasz = 0;
  if (dyn) for (Elf64_Dyn *d = dyn; d->d_tag; d++) {
    if (d->d_tag == DT_RELA) rela = (Elf64_Rela *)(base + d->d_un.d_ptr);
    if (d->d_tag == DT_RELASZ) relasz = d->d_un.d_val;
  }
  int nrel = 0;
  for (size_t i = 0; i < relasz / sizeof(Elf64_Rela); i++) {
    if (ELF64_R_TYPE(rela[i].r_info) == R_RELATIVE) {
      *(size_t *)(base + rela[i].r_offset) = (size_t)base + rela[i].r_addend;
      nrel++;
    }
  }
  fprintf(stderr, "[linker-sim] base=%p relocs=%d\n", base, nrel);
  /* Final LOAD protections, then RELRO read-only (bionic order). */
  for (int i = 0; i < eh.e_phnum; i++) if (ph[i].p_type == PT_LOAD) {
    size_t a = ph[i].p_vaddr & ~(size_t)(pagesz - 1);
    size_t len = ((ph[i].p_vaddr + ph[i].p_memsz + pagesz - 1) &
                  ~(size_t)(pagesz - 1)) - a;
    int prot = 0;
    if (ph[i].p_flags & PF_R) prot |= PROT_READ;
    if (ph[i].p_flags & PF_W) prot |= PROT_WRITE;
    if (ph[i].p_flags & PF_X) prot |= PROT_EXEC;
    mprotect(base + a, len, prot);
  }
  for (int i = 0; i < eh.e_phnum; i++) if (ph[i].p_type == PT_GNU_RELRO) {
    size_t ra = (ph[i].p_vaddr + pagesz - 1) & ~(size_t)(pagesz - 1);
    size_t rb = (ph[i].p_vaddr + ph[i].p_memsz) & ~(size_t)(pagesz - 1);
    if (rb > ra) {
      mprotect(base + ra, rb - ra, PROT_READ);
      fprintf(stderr, "[linker-sim] RELRO mprotect R %zx..%zx\n", ra, rb);
    }
  }
  /* Stack: argc, argv, envp, auxv like linker64.  envp is
   * the caller's environment, as linker64 passes it through;
   * an empty envp made the spawn gate lose PATH/PREFIX and
   * report every bundled dep missing (2026-12-22). */
  size_t stacksz = 8 * 1024 * 1024;
  char *stack = mmap(NULL, stacksz, PROT_READ | PROT_WRITE,
                     MAP_PRIVATE | MAP_ANONYMOUS | MAP_GROWSDOWN, -1, 0);
  if (stack == MAP_FAILED) { perror("mmap stack"); return 2; }
  char *sp = stack + stacksz;
  /* linker64 argv shape: [original argv0, elf path, args...]
   * -- the elf path is inserted as argv[1] (real device);
   * the entry stub drops it.  Mirror that here. */
  int nargs = argc;
  char *argstr[64];
  if (nargs > 64) return 2;
  for (int i = nargs - 1; i >= 0; i--) {
    const char *a = argv[i == 0 ? 1 : i];
    size_t l = strlen(a) + 1;
    sp -= l; memcpy(sp, a, l); argstr[i] = sp;
  }
  extern char **environ;
  int nenv = 0;
  while (environ[nenv]) nenv++;
  if (nenv > 1024) return 2;
  static char *envstr[1024];
  for (int i = nenv - 1; i >= 0; i--) {
    size_t l = strlen(environ[i]) + 1;
    sp -= l; memcpy(sp, environ[i], l); envstr[i] = sp;
  }
  sp -= 16;
  unsigned char *rnd = (unsigned char *)sp;
  for (int i = 0; i < 16; i++) rnd[i] = 0x41 + i;
  sp = (char *)((size_t)sp & ~(size_t)15);
  /* Fake linker64 phdrs: PT_DYNAMIC p_vaddr is linker64's
   * own (0x1261a8 on the evidence device), not the loaded
   * program's.  See header comment. */
  static Elf64_Phdr fake_phdr[2];
  memset(fake_phdr, 0, sizeof fake_phdr);
  fake_phdr[0].p_type = PT_LOAD;
  fake_phdr[1].p_type = PT_DYNAMIC;
  fake_phdr[1].p_vaddr = 0x1261a8;
  typedef struct { size_t k, v; } Aux;
  Aux aux[] = {
    {AT_PHDR, (size_t)fake_phdr},
    {AT_PHENT, sizeof(Elf64_Phdr)},
    {AT_PHNUM, 2},
    {AT_PAGESZ, (size_t)pagesz},
    {AT_BASE, 0},
    {AT_ENTRY, (size_t)base + eh.e_entry},
    {AT_UID, getuid()}, {AT_EUID, getuid()},
    {AT_GID, getgid()}, {AT_EGID, getgid()},
    {AT_SECURE, 0}, {AT_RANDOM, (size_t)rnd},
    {AT_CLKTCK, 100}, {AT_HWCAP, 0}, {AT_NULL, 0}
  };
  int naux = sizeof(aux) / sizeof(aux[0]);
  int words = 1 + (nargs + 1) + (nenv + 1) + naux * 2;
  sp -= words * 8;
  sp = (char *)((size_t)sp & ~(size_t)15);
  size_t *w = (size_t *)sp;
  int idx = 0;
  w[idx++] = nargs;
  for (int i = 0; i < nargs; i++) w[idx++] = (size_t)argstr[i];
  w[idx++] = 0;
  for (int i = 0; i < nenv; i++) w[idx++] = (size_t)envstr[i];
  w[idx++] = 0;
  for (int i = 0; i < naux; i++) { w[idx++] = aux[i].k; w[idx++] = aux[i].v; }
  void *entry = base + eh.e_entry;
  fprintf(stderr, "[linker-sim] jumping entry=%p\n", entry);
  fflush(stderr);
#if defined(__aarch64__)
  __asm__ volatile(
    "mov sp, %0\n\t"
    "mov x29, #0\n\t"
    "mov x30, #0\n\t"
    "br %1\n\t"
    :: "r"(sp), "r"(entry) : "memory");
#elif defined(__x86_64__)
  __asm__ volatile(
    "mov %0, %%rsp\n\t"
    "xor %%rbp, %%rbp\n\t"
    "xor %%rdx, %%rdx\n\t"
    "jmp *%1\n\t"
    :: "r"(sp), "r"(entry) : "memory");
#endif
  return 0;
}
