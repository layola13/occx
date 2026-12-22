(* OCC_STATIC=1: musl-static arm64 Android build (Alpine CI),
   static-pie + lld + -z norelro like bin/link_flags.ml
   (ET_DYN + PT_PHDR for bionic linker64 under Play Termux,
   norelro so musl's entry re-relocation does not write into
   RELRO pages bionic already mprotected read-only -- the
   startup segfault; see the real-device failures recorded
   there), plus
   brotli/zstd decoder libraries linked directly
   (SQ_STATIC_DECODE in sq_stubs.c; a static binary cannot
   dlopen them on Android).

   The decoder archives must be appended at the END of the
   link line (ocamlopt -cc wrapper, see
   .github/scripts/android-cc-wrapper.sh): dune link_flags
   land before sq_stubs.o and lld single-pass archive
   resolution drops the members.  The build script exports
   OCC_CC_WRAPPER with the wrapper path. *)
let () =
  match
    (Sys.getenv_opt "OCC_STATIC", Sys.getenv_opt "OCC_CC_WRAPPER")
  with
  | Some ("1" | "true" | "yes"), Some wrapper ->
      Printf.printf "(-cc %s)" wrapper
  | Some ("1" | "true" | "yes"), None ->
      print_string
        "(-ccopt -static-pie -ccopt -fuse-ld=lld -ccopt -Wl,-z,norelro)"
  | _ -> print_string "()"
