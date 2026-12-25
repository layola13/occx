(* Transcription residual registry: root declarations (activation_key_guard..keymap).
   Upstream codex-rs/tui at 52baeae.  Completeness pass:
   every upstream declaration whose name was absent from
   occx/lib/tui text is registered here with kind, source
   location and semantic detail (fn signature / const or
   type body / struct fields / enum variants / trait
   members, whitespace-collapsed).  Registry transcription
   only; bodies are not claimed implemented.  Generated
   by declaration scan; regenerate on baseline bumps.
   ococ overlap: registry only, no replacement.
   Body round thirty-three (completeness deepening round
   thirty-two): first 247 entries (analytics_tests..
   diff_render snapshot_lines_text) moved to body
   modules.
   Body round thirty-four (completeness deepening round
   thirty-three): final 275 entries (diff_render
   gallery..keymap defaults) moved to body modules;
   0 remain. *)

type entry = {
  source : string; kind : string; name : string;
  detail : string;
}

let entries = []

let entry_count = List.length entries
