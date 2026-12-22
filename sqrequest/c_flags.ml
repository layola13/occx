(* C stub flags, selected by environment (see dune):
   - Win32: no -fPIC (mingw).
   - OCC_STATIC=1 (musl-static Android): SQ_STATIC_DECODE
     links brotli/zstd decoders directly instead of dlopen,
     which a static binary cannot do for bionic/musl .so files
     on Android. *)
let () =
  let win32 = Sys.os_type = "Win32" in
  let static =
    match Sys.getenv_opt "OCC_STATIC" with
    | Some ("1" | "true" | "yes") -> true
    | _ -> false
  in
  let flags = [ "-D_GNU_SOURCE" ] in
  let flags = if win32 then flags else flags @ [ "-fPIC" ] in
  let flags =
    if static && not win32 then flags @ [ "-DSQ_STATIC_DECODE" ]
    else flags
  in
  Printf.printf "(%s)" (String.concat " " flags)
