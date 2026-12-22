(* OCC_STATIC=1: musl-static arm64 Android build (Alpine CI),
   static ET_EXEC like bin/link_flags.ml (static-pie needs
   AT_PHDR, which Android does not supply: real-device
   "Could not find a PHDR" abort), plus brotli/zstd decoder
   libraries linked directly (SQ_STATIC_DECODE in sq_stubs.c;
   a static binary cannot dlopen them on Android). *)
let () =
  match Sys.getenv_opt "OCC_STATIC" with
  | Some ("1" | "true" | "yes") ->
      print_string
        "(-ccopt -static -ccopt -no-pie -cclib -lbrotlidec \
         -cclib -lbrotlicommon \
         -cclib -lzstd)"
  | _ -> print_string "()"
