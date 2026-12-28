(* Transcription residual registry: analytics, status, statusline_provider, recap, pets, status_indicator_widget, backend_banners, tooltips declarations.
   Upstream codex-rs/tui at 52baeae.  Completeness pass:
   every upstream declaration whose name was absent from
   occx/lib/tui text is registered here with kind, source
   location and semantic detail (fn signature / const or
   type body / struct fields / enum variants / trait
   members, whitespace-collapsed).  Registry transcription
   only; bodies are not claimed implemented.  Generated
   by declaration scan; regenerate on baseline bumps.
   ococ overlap: registry only, no replacement.
   Body round thirty-two (completeness deepening round
   thirty-one): first 211 entries (analytics
   account_layout..pets preview) moved to body modules.
   Body round thirty-three (completeness deepening round
   thirty-two): final 103 entries (pets sixel..tooltips
   keybinding) moved to body modules; 0 remain. *)

type entry = {
  source : string; kind : string; name : string;
  detail : string;
}

let entries = []

let entry_count = List.length entries
