(* OCC_STATIC=1: musl-static arm64 Android build (Alpine CI),
   static PIE like bin/link_flags.ml, plus brotli/zstd decoder
   libraries linked directly (SQ_STATIC_DECODE in sq_stubs.c;
   a static PIE cannot dlopen them on Android). *)
let () =
  match Sys.getenv_opt "OCC_STATIC" with
  | Some ("1" | "true" | "yes") ->
      print_string
        "(-ccopt -static-pie -cclib -lbrotlidec -cclib -lbrotlicommon \
         -cclib -lzstd)"
  | _ -> print_string "()"
