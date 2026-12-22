(* OCC_STATIC=1: musl-static arm64 Android build (Alpine CI),
   static-pie + lld like bin/link_flags.ml (ET_DYN for
   termux-exec, PT_PHDR from lld for musl self-relocation;
   see the two real-device failures recorded there), plus
   brotli/zstd decoder libraries linked directly
   (SQ_STATIC_DECODE in sq_stubs.c; a static binary cannot
   dlopen them on Android). *)
let () =
  match Sys.getenv_opt "OCC_STATIC" with
  | Some ("1" | "true" | "yes") ->
      (* -Bstatic around the decoder libs: lld otherwise
         resolves -lbrotlidec to the shared object and drops
         it from a static-pie link (undefined BrotliDecoder*
         in CI), where GNU ld picked the .a. *)
      print_string
        "(-ccopt -static-pie -ccopt -fuse-ld=lld \
         -ccopt -Wl,-Bstatic \
         -cclib -lbrotlidec -cclib -lbrotlicommon \
         -cclib -lzstd \
         -ccopt -Wl,-Bdynamic)"
  | _ -> print_string "()"
