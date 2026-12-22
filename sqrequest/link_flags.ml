(* OCC_STATIC=1: musl-static arm64 formal Android build
   (Alpine CI), static PIE like bin/link_flags.ml. *)
let () =
  match Sys.getenv_opt "OCC_STATIC" with
  | Some ("1" | "true" | "yes") -> print_string "(-ccopt -static-pie)"
  | _ -> print_string "()"
