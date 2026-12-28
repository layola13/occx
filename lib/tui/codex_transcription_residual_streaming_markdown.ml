(* Transcription residual registry: streaming, markdown_render, markdown_copy, ui_tree, dot, inline_visualization declarations.
   Upstream codex-rs/tui at 52baeae.  Completeness pass:
   every upstream declaration whose name was absent from
   occx/lib/tui text is registered here with kind, source
   location and semantic detail (fn signature / const or
   type body / struct fields / enum variants / trait
   members, whitespace-collapsed).  Registry transcription
   only; bodies are not claimed implemented.  Generated
   by declaration scan; regenerate on baseline bumps.
   ococ overlap: registry only, no replacement.
   Body round thirty (completeness deepening round
   twenty-nine): first 47 entries (dot/markdown_copy/
   markdown_render file_citations..local_links) moved
   to body modules; 218 remain.
   Body round thirty-one (completeness deepening round
   thirty): remaining 218 entries moved to body
   modules; registry emptied. *)

type entry = {
  source : string; kind : string; name : string;
  detail : string;
}

let entries = []

let entry_count = List.length entries
