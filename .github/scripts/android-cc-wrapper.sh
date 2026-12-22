#!/bin/sh
# ocamlopt -cc linker wrapper for the musl-static Android
# sqrequest build (expert-reviewed mechanism, locally
# reproduced in ~/workspace/lion-relay/android-link-repro).
#
# Decoder archives are appended at the very END of the link
# line inside --start-group/--end-group, so archive
# resolution sees the undefined BrotliDecoder*/ZSTD_*
# symbols from sq_stubs.o.  Putting -lbrotlidec in dune
# link_flags lands it before sq_stubs.o, and lld's
# single-pass archive resolution drops the members
# (undefined symbol in CI; GNU ld rescanned).  No
# -static/-Bstatic, no direct ld.lld call: clang musl
# driver with -fuse-ld=lld -static-pie only.  lld emits
# PT_PHDR for static-pie (GNU ld does not), which bionic
# linker64 requires on Play Termux; ET_DYN keeps it happy.
# -z norelro: bionic applies relocations then mprotects
# GNU_RELRO read-only, and musl's rcrt1 entry re-applies
# relocations by writing through them -- with RELRO pages
# locked that first write segfaulted on a real phone
# (docker direct-exec gate passed).  See bin/link_flags.ml.
for a in "$@"; do
  if [ "$a" = "-c" ]; then exec clang "$@"; fi
done
echo "android-cc-wrapper: $*" >&2
# Alpine's libbrotlidec.a does not resolve BrotliDecoder*
# under lld even whole-archive at link end (CI evidence);
# the build script compiles brotli dec+common from source
# into $SQ_DECODER_ARCHIVE.  Fall back to system archives.
# Entry stub (android-entry.S): fixes AT_PHDR auxv that
# linker64 passes pointing at its own phdrs; without it musl
# _dlstart relocates from a wrong base and segfaults on a
# real phone.  OCC_ENTRY_OBJ is set by the build script.
ENTRY_OBJ=${OCC_ENTRY_OBJ:-}
if [ -n "${SQ_DECODER_ARCHIVE:-}" ]; then
  exec clang -fuse-ld=lld -static-pie -Wl,-z,norelro "$@" \
    $ENTRY_OBJ -Wl,-e,occ_android_entry \
    -Wl,--start-group \
    -Wl,--whole-archive \
    "$SQ_DECODER_ARCHIVE" /usr/lib/libzstd.a \
    -Wl,--no-whole-archive \
    -Wl,--end-group
fi
exec clang -fuse-ld=lld -static-pie -Wl,-z,norelro "$@" \
  $ENTRY_OBJ -Wl,-e,occ_android_entry \
  -Wl,--start-group \
  -Wl,--whole-archive \
  /usr/lib/libbrotlidec.a /usr/lib/libbrotlicommon.a \
  /usr/lib/libzstd.a \
  -Wl,--no-whole-archive \
  -Wl,--end-group
