(* Transcription residual registry: onboarding, keymap, keymap_setup, config_panel, clipboard_copy, clipboard_paste, app_backtrack declarations.
   Upstream codex-rs/tui at 52baeae.  Completeness pass:
   every upstream declaration whose name was absent from
   occx/lib/tui text is registered here with kind, source
   location and semantic detail (fn signature / const or
   type body / struct fields / enum variants / trait
   members, whitespace-collapsed).  Registry transcription
   only; bodies are not claimed implemented.  Generated
   by declaration scan; regenerate on baseline bumps.
   ococ overlap: registry only, no replacement.
   Body round twenty-nine (completeness deepening round
   twenty-eight): first 91 entries (clipboard_copy..
   keymap_setup capture helpers) moved to body modules;
   70 remain.
   Body round thirty (completeness deepening round
   twenty-nine): remaining 70 entries moved to body
   modules; registry emptied. *)

type entry = {
  source : string; kind : string; name : string;
  detail : string;
}

let entries = []

let entry_count = List.length entries
