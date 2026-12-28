(* Transcription residual registry: tui, terminal_capabilities, render, custom_terminal, style, notifications, empty_state_animation, transcript_image, image_decode, reactive, sidebar_file, sidebar_chooser declarations.
   Upstream codex-rs/tui at 52baeae.  Completeness pass:
   every upstream declaration whose name was absent from
   occx/lib/tui text is registered here with kind, source
   location and semantic detail (fn signature / const or
   type body / struct fields / enum variants / trait
   members, whitespace-collapsed).  Registry transcription
   only; bodies are not claimed implemented.  Generated
   by declaration scan; regenerate on baseline bumps.
   ococ overlap: registry only, no replacement.
   Body round twenty-four
   (completeness deepening round twenty-three): all 350 entries
   moved to body modules; registry emptied. *)

type entry = {
  source : string; kind : string; name : string;
  detail : string;
}

let entries = []

let entry_count = List.length entries
