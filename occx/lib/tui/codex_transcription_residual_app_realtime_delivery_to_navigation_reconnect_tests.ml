(* Transcription residual registry: app declarations (realtime_delivery..navigation_reconnect_tests).
   Upstream codex-rs/tui at 52baeae.  Completeness pass:
   every upstream declaration whose name was absent from
   occx/lib/tui text is registered here with kind, source
   location and semantic detail (fn signature / const or
   type body / struct fields / enum variants / trait
   members, whitespace-collapsed).  Registry transcription
   only; bodies are not claimed implemented.  Generated
   by declaration scan; regenerate on baseline bumps.
   ococ overlap: registry only, no replacement.
   Body rounds thirty-seven/thirty-eight: first 578
   entries (recap_tests..app/tests key_chords
   show_passive_sidebar) moved to body modules; 120
   remain (app/tests key_chords RUSSIAN_CTRL_C..
   navigation_reconnect_tests).
   Body round thirty-nine (completeness deepening round
   thirty-eight): final 120 entries (app/tests
   key_chords RUSSIAN_CTRL_C..navigation_reconnect_tests)
   moved to body modules; 0 remain. *)

type entry = {
  source : string; kind : string; name : string;
  detail : string;
}

let entries = []

let entry_count = List.length entries
