(* Transcription residual registry: root declarations (keymap_setup..resume_picker).
   Upstream codex-rs/tui at 52baeae.  Completeness pass:
   every upstream declaration whose name was absent from
   occx/lib/tui text is registered here with kind, source
   location and semantic detail (fn signature / const or
   type body / struct fields / enum variants / trait
   members, whitespace-collapsed).  Registry transcription
   only; bodies are not claimed implemented.  Generated
   by declaration scan; regenerate on baseline bumps.
   ococ overlap: registry only, no replacement.
   Body round thirty-four (completeness deepening round
   thirty-three): first 75 entries (keymap_setup
   helpers..lib_tests session target label) moved to
   body modules; 327 remain.
   Body round thirty-five (completeness deepening round
   thirty-four): final 327 entries (lib_tests daemon
   auto-connect..resume_picker esc) moved to body
   modules; 0 remain. *)

type entry = {
  source : string; kind : string; name : string;
  detail : string;
}

let entries = []

let entry_count = List.length entries
