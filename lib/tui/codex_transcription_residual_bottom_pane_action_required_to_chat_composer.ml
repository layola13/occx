(* Transcription residual registry: bottom_pane declarations (action_required_title..skill_completion_tests).
   Upstream codex-rs/tui at 52baeae.  Completeness pass:
   every upstream declaration whose name was absent from
   occx/lib/tui text is registered here with kind, source
   location and semantic detail (fn signature / const or
   type body / struct fields / enum variants / trait
   members, whitespace-collapsed).  Registry transcription
   only; bodies are not claimed implemented.  Generated
   by declaration scan; regenerate on baseline bumps.
   ococ overlap: registry only, no replacement.
   Body round twenty-eight (completeness deepening round
   twenty-seven): first 250 entries (app_link_view..
   chat_composer.rs declaration 150) moved to body
   modules; 259 remain.
   Body round twenty-nine (completeness deepening round
   twenty-eight): remaining 259 entries moved to body
   modules; registry emptied. *)

type entry = {
  source : string; kind : string; name : string;
  detail : string;
}

let entries = []

let entry_count = List.length entries
