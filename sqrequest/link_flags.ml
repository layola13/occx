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
      (* Decoder libs in ONE -Wl, arg under -Bstatic
         --whole-archive: these flags land before sq_stubs.o
         and lld single-pass archive resolution drops the .a
         members (undefined BrotliDecoder* in CI) where GNU
         ld rescanned; separate -ccopt/-cclib entries get
         reordered by ocamlopt (whole/no-whole end up
         adjacent, cancelling).  No -Bdynamic anywhere:
         ocaml appends its own libs after these flags and
         they must stay static too (NEEDED gate). *)
      print_string
        "(-ccopt -static-pie -ccopt -fuse-ld=lld \
         -ccopt \
         -Wl,-Bstatic,--whole-archive,-l:libbrotlidec-static.a,-l:libbrotlicommon-static.a,-lzstd,--no-whole-archive)"
  | _ -> print_string "()"
