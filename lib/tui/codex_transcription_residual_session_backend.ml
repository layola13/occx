(* Transcription residual registry: app_server_session, external_agent_config_migration, resume_picker, pager_overlay, session_logs, session_lock, system_sleep, tests, ide_context declarations.
   Upstream codex-rs/tui at 52baeae.  Completeness pass:
   every upstream declaration whose name was absent from
   occx/lib/tui text is registered here with kind, source
   location and semantic detail (fn signature / const or
   type body / struct fields / enum variants / trait
   members, whitespace-collapsed).  Registry transcription
   only; bodies are not claimed implemented.  Generated
   by declaration scan; regenerate on baseline bumps.
   ococ overlap: registry only, no replacement.
   Body round thirty-one (completeness deepening round
   thirty): first 132 entries (app_server_session..
   resume_picker archive declarations 1-7) moved to
   body modules; 139 remain.
   Body round thirty-two (completeness deepening round
   thirty-one): the remaining 139 entries
   (resume_picker archive tail..tests/suite worktree)
   moved to body modules; 0 remain. *)

type entry = {
  source : string; kind : string; name : string;
  detail : string;
}

let entries = []

let entry_count = List.length entries
