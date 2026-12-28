(* codex-skin server part: skin only. No session/context hook,
   no prompt or tool-description rewriting, no commands. The
   process exists so plugin discovery sees the same package
   shape as before; legacy "prompt" state is ignored. *)

open Plugin_sdk

let () = serve_server (default_server ~id:"codex-skin")
