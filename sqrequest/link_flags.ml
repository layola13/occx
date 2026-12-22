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
      print_string
        "(-ccopt -static-pie -ccopt -fuse-ld=lld \
         -cclib -lbrotlidec -cclib -lbrotlicommon \
         -cclib -lzstd)"
  | _ -> print_string "()"
