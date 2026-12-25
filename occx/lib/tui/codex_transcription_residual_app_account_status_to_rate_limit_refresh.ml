(* Transcription residual registry: app declarations (account_status..rate_limit_refresh).
   Upstream codex-rs/tui at 52baeae.  Completeness pass:
   every upstream declaration whose name was absent from
   occx/lib/tui text is registered here with kind, source
   location and semantic detail (fn signature / const or
   type body / struct fields / enum variants / trait
   members, whitespace-collapsed).  Registry transcription
   only; bodies are not claimed implemented.  Generated
   by declaration scan; regenerate on baseline bumps.
   ococ overlap: registry only, no replacement.
   Body round thirty-five (completeness deepening round
   thirty-four): first 23 entries (activity_groups..
   agent_center rename) moved to body modules; 472
   remain.
   Body round thirty-six (completeness deepening round
   thirty-five): next 350 entries (agent_center
   navigation..loaded_threads thread_spawn_source)
   moved to body modules; 122 remain
   (loaded_threads subagent tree..provider_tests).
   Body round thirty-seven (completeness deepening round
   thirty-six): final 122 entries (loaded_threads
   subagent tree..provider_tests) moved to body modules;
   0 remain. *)

type entry = {
  source : string; kind : string; name : string;
  detail : string;
}

let entries = []

let entry_count = List.length entries
