(* Link flags for bin/main.exe, selected by environment:
   - OCC_NO_PIE=1 links occ as a position-dependent executable: no
     7 MB .rela.dyn to apply at exec, no ~8 MB of .data dirtied by
     relocation (static OCaml data is full of pointers). Low-memory
     release builds; the default stays PIE.
   - OCC_NO_EXPORT_DYNAMIC=1 (set by release/build.sh on Linux)
     links without exported symbols: ocamlopt's default -Wl,-E
     exports ~46k dynamic symbols, costing ~7.7 MB of
     dynsym/dynstr/rela.dyn. The app never uses Dynlink (plugins
     are out-of-process), so release builds drop the exports.
     This must live here, not in a dune workspace (env (release
     (link_flags ...))): the executable's own (link_flags
     (:include ...)) overrides the env stanza, which silently
     disabled no-export-dynamic from 0.1.77 (when this file was
     introduced) and grew the stripped release asset from
     ~22 MB to ~30.5 MB. *)
let enabled name =
  match Sys.getenv_opt name with
  | Some ("1" | "true" | "yes") -> true
  | _ -> false

let () =
  let flags = ref [] in
  if enabled "OCC_NO_PIE" then flags := "-ccopt -no-pie" :: !flags;
  (* OCC_STATIC=1: musl-static arm64 formal Android build
     (Alpine CI).  Must be static-pie (ET_DYN) WITH a PT_PHDR
     segment; both other shapes failed on a real Play Termux
     phone while the docker gate passed:
     - GNU ld static-pie has no PT_PHDR, so musl
       self-relocation aborted: "Could not find a PHDR:
       broken executable?" (Android supplies no AT_PHDR).
     - Static ET_EXEC is rejected by termux-exec:
       "unexpected e_type: 2" (Android only accepts PIE).
     lld emits PT_PHDR for static-pie (GNU ld does not), so
     link with -fuse-ld=lld; the CI gate asserts Type DYN
     and a PHDR segment on every bundled binary. *)
  if enabled "OCC_STATIC" then
    flags := "-ccopt -static-pie -ccopt -fuse-ld=lld" :: !flags;
  if enabled "OCC_NO_EXPORT_DYNAMIC" then
    flags :=
      "-ccopt -Wl,--no-export-dynamic -ccopt -Wl,--no-as-needed \
       -cclib -l:libdl.so.2 -cclib -l:libpthread.so.0 \
       -cclib -l:libutil.so.1"
      :: !flags;
  Printf.printf "(%s)" (String.concat " " (List.rev !flags))
