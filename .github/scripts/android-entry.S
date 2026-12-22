// Android entry stub for musl static-pie binaries launched
// through bionic linker64 (Play Termux / termux-exec).
//
// Real-device evidence (2026-12-22, SOG01, Android 12):
// linker64 jumps to our entry with AT_BASE=0 and AT_PHDR
// pointing at linker64's OWN program headers, not ours.
// musl's rcrt1 _dlstart then computes its load base as
// dynv - p_vaddr of the PT_DYNAMIC it finds in those phdrs
// (linker64's, p_vaddr 0x1261a8 on that device), i.e. a
// wrong base, and its RELATIVE-relocation loop reads the
// rela table from wrong-base+0x260 and walks off the image:
// opencode-fast (8.2 MB rela) segfaults SEGV_MAPERR,
// sqlite3 (42 KB rela) SEGV_ACCERR in the segment gap.
// zstd/sqrequest survived only because their rela tables
// are small enough that the wrong-base walk stayed inside
// mapped pages and the writes were harmless (bionic had
// already applied the real relocations).  Docker direct
// exec and the old linker-sim both passed correct auxv,
// so neither gate caught it.
//
// Fix: run before musl _start, rewrite the auxv on the
// stack in place -- AT_BASE=0 (already), AT_PHDR =
// __ehdr_start + e_phoff (our phdrs), AT_PHENT=56,
// AT_PHNUM = e_phnum -- then tail-jump to _start with the
// stack untouched.  musl then finds our PT_DYNAMIC and
// derives the correct base.  Only caller-scratch registers
// x0-x5 are used; _start takes its input from sp alone.
	.text
	.globl	occ_android_entry
	.type	occ_android_entry, %function
occ_android_entry:
	ldr	x0, [sp]		// argc
	add	x1, sp, #8		// argv
	add	x1, x1, x0, lsl #3
	add	x1, x1, #8		// envp
1:	ldr	x2, [x1], #8
	cbnz	x2, 1b			// x1 = auxv
	adrp	x5, __ehdr_start
	add	x5, x5, :lo12:__ehdr_start
2:	ldp	x3, x4, [x1]
	cbz	x3, 3f			// AT_NULL: done
	cmp	x3, #7			// AT_BASE
	b.ne	4f
	str	xzr, [x1, #8]
	b	7f
4:	cmp	x3, #3			// AT_PHDR
	b.ne	5f
	ldr	x4, [x5, #32]		// e_phoff
	add	x4, x4, x5
	str	x4, [x1, #8]
	b	7f
5:	cmp	x3, #4			// AT_PHENT
	b.ne	6f
	mov	x4, #56
	str	x4, [x1, #8]
	b	7f
6:	cmp	x3, #5			// AT_PHNUM
	b.ne	7f
	ldrh	w4, [x5, #56]		// e_phnum
	str	x4, [x1, #8]
7:	add	x1, x1, #16
	b	2b
3:	b	_start
	.size	occ_android_entry, .-occ_android_entry
	.section .note.GNU-stack,"",@progbits
