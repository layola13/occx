(* Unit-test transcription round 21 (appserver line):
   turn/start runtimeWorkspaceRoots sticky override value
   arms, semantic 1:1 from upstream
   app-server-protocol/src/protocol/v2/turn.rs
   (TurnStartParams.runtime_workspace_roots:
   Option<Vec<AbsolutePathBuf>>, experimental
   "turn/start.runtimeWorkspaceRoots"; environments:
   Option<Vec<TurnEnvironmentParams>>),
   app-server/src/request_processors.rs
   (resolve_runtime_workspace_roots dedupes preserving
   order; resolve_request_cwd absolutizes cwd),
   app-server/src/request_processors/turn_processor.rs
   (build_environment_override) and
   utils/path-utils/src/lib.rs
   (replace_path_and_deduplicate).

   Arms transcribed:
   - Decode: a non-array runtimeWorkspaceRoots, or a
     non-string/null element, rejects the whole request
     at typed decode (serde Vec<AbsolutePathBuf>) before
     any sticky override (approvalPolicy/sandboxPolicy/
     cwd) lands or the turn executes.  Relative and
     home-relative roots are absolutized by the
     AbsolutePathBuf deserialize, not rejected and not
     stored verbatim.
   - Explicit environments (including []) own their
     workspace roots: the top-level runtimeWorkspaceRoots
     compatibility input is ignored, and a cwd-only
     update does not rewrite the sticky roots either
     (ThreadEnvironmentOverride.runtime_workspace_roots
     stays unset).
   - Without explicit environments, a present
     runtimeWorkspaceRoots (including []) replaces the
     sticky roots for this and subsequent turns, deduped
     preserving first occurrence order.
   - Absent/null runtimeWorkspaceRoots preserves the
     sticky roots, except a cwd-only override rewrites
     occurrences of the previous cwd in the sticky roots
     to the new cwd and dedupes (descendants and other
     roots keep their place).
   - Neither cwd nor roots nor environments: no roots
     change.

   Lion four-class: pure semantic = the override
   decision below over raw params plus the
   previous cwd/roots snapshot; mock IO = in-process
   dispatch probes in codex_selftest.ml through
   turn/start on a live thread (sticky roots observed on
   the thread record, malformed roots reject with no
   turn and no approval/cwd change); blocked = live
   model execution behind a valid turn/start, the
   default-environment request construction behind the
   override, and the 14 native census arms (13 windows
   / 1 macOS, cfg re-audited this round, none
   fake-converted); implementation detail = none new.
   ococ overlap: none (no app-server turn surface);
   registered only. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "app-server-protocol/src/protocol/v2/turn.rs";
    "app-server/src/request_processors.rs";
    "app-server/src/request_processors/turn_processor.rs";
    "utils/path-utils/src/lib.rs";
  ]

type roots_override =
  | Preserve
  | Replace of string list
  | Ignore_explicit_environments

(* resolve_runtime_workspace_roots: dedupe preserving
   first occurrence order. *)
let dedupe_roots roots =
  let rec go seen = function
    | [] -> []
    | root :: rest ->
        if List.mem root seen then go seen rest
        else root :: go (root :: seen) rest
  in
  go [] roots

(* replace_path_and_deduplicate: rewrite exact old-path
   occurrences to the new path, then dedupe. *)
let replace_cwd_in_roots ~old_cwd ~new_cwd roots =
  dedupe_roots
    (List.map
       (fun root -> if root = old_cwd then new_cwd else root)
       roots)

(* build_environment_override decision over normalized
   turn/start params.  [resolved_cwd] is the absolutized
   cwd override when present; [previous_cwd] and
   [previous_roots] are the thread snapshot before the
   sticky overrides land.  Handlers read raw params, so
   roots are absolutized here exactly as the
   AbsolutePathBuf deserialize does (home expansion,
   server-cwd join, lexical normalization); a malformed
   shape never reaches here (typed decode rejects), so a
   non-string element is treated as no override rather
   than a partial root list. *)
let roots_override_of_params ~previous_cwd ~previous_roots
    ~resolved_cwd params =
  match J.find "environments" params with
  | Some (J.Array _) -> Ignore_explicit_environments
  | _ -> (
      match J.find "runtimeWorkspaceRoots" params with
      | Some (J.Array items) ->
          let roots =
            List.filter_map
              (function J.String root -> Some root | _ -> None)
              items
          in
          if List.length roots = List.length items then
            Replace
              (dedupe_roots (List.map Codex_params.absolutize roots))
          else Preserve
      | _ -> (
          match resolved_cwd with
          | Some new_cwd ->
              Replace
                (replace_cwd_in_roots ~old_cwd:previous_cwd
                   ~new_cwd previous_roots)
          | None -> Preserve))
