(* Completeness deepening round 84 (appserver line, dispatch
   round 83): blocked-arm re-audit plus unit/empty-struct
   params and thread/memory/read production wiring.
   Blocked-arm audit (upstream 52baeae, cfg provenance checked
   per entry again this round): daemon windows backend (4,
   transitive cfg(windows) mod windows -> windows_tests.rs),
   prepare-install windows (2, transitive cfg(windows) mod
   windows, junction test repeats cfg(windows)), process-exec
   console exit (1, cfg(windows) on the test), managed
   preferences (1, cfg(target_os = "macos") on test and
   loader), feedback sandbox log (1, cfg(target_os =
   "windows") on test and helper), permission validation
   before provisioning (5, cfg(target_os = "windows") on the
   fn).  All fourteen stay Blocked (13 windows / 1 macOS);
   none is fake-converted and the rescan criteria in the
   verdict registry are unchanged.
   Wiring layer: the Option<()> and empty-struct production
   arms were fail-open at the processor boundary (params_obj
   collapsed every non-object to {} and the arms never looked
   at params, so a direct dispatch with {"bogus":1}, "x" or
   [1] ran destructive arms -- memory/reset cleared both
   memory roots, account/logout cleared auth, config/
   mcpServer/reload dropped clients -- where serde derive in
   app-server-protocol common.rs rejects before any processor
   body upstream).  thread/memory/read additionally answered
   a fabricated {threadId, mode, memories:[]} shape instead
   of the upstream {summary} (thread_memory.rs), and
   mock/experimentalMethod dropped a wrong-typed value.
   ococ overlap: none beyond generic JSON shapes; registered,
   no code copied.  Fresh-profile memory-version selection
   (v2 when memories are enabled on a new profile) and the
   sqlite state-db gate on memory/reset stay behind these
   decisions, registered not fake-wired. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/common.rs", 0);
    ("app-server-protocol/src/protocol/v2/memory.rs", 0);
    ("app-server-protocol/src/protocol/v2/thread.rs", 0);
    ("app-server-protocol/src/protocol/v2/collaboration_mode.rs", 0);
    ("app-server-protocol/src/protocol/v2/diagnostics.rs", 0);
    ("app-server-protocol/src/protocol/v2/realtime.rs", 0);
    ("app-server-protocol/src/protocol/v2/model_provider.rs", 0);
    ("app-server-protocol/src/protocol/v2/bedrock.rs", 0);
    ("app-server-protocol/src/protocol/v2/plugin.rs", 0);
    ("app-server/src/request_processors/thread_memory.rs", 0);
  ]

(* serde unexpected-type wording, mirroring codex_params. *)
let unexpected = function
  | J.Null -> "unit value"
  | J.Bool b -> Printf.sprintf "boolean `%b`" b
  | J.Number text ->
      if
        String.contains text '.' || String.contains text 'e'
        || String.contains text 'E'
      then Printf.sprintf "floating point `%s`" text
      else Printf.sprintf "integer `%s`" text
  | J.String s -> Printf.sprintf "string \"%s\"" s
  | J.Array _ -> "sequence"
  | J.Object _ -> "map"

let invalid_type json expected =
  Printf.sprintf "invalid type: %s, expected %s" (unexpected json)
    expected

(* Option<()> params (common.rs): absent, null and the empty
   map decode; anything else is the serde unit error. *)
let unit_params_of_raw = function
  | None | Some J.Null | Some (J.Object []) -> Ok ()
  | Some json -> Error (invalid_type json "unit")

(* Empty-struct params (struct X {} without deny_unknown_fields):
   params is required and must be a map; unknown fields inside
   the map are ignored by serde derive. *)
let empty_struct_params_of_raw ~struct_name = function
  | None | Some J.Null -> Error "missing field `params`"
  | Some (J.Object _) -> Ok ()
  | Some json ->
      Error (invalid_type json ("struct " ^ struct_name))

(* mock/experimentalMethod: MockExperimentalMethodParams
   { value: Option<String> }, params required. *)
let mock_value_of_raw = function
  | None | Some J.Null -> Error "missing field `params`"
  | Some (J.Object _ as params) -> (
      match J.find "value" params with
      | None | Some J.Null -> Ok None
      | Some (J.String value) -> Ok (Some value)
      | Some json ->
          Error
            (Printf.sprintf
               "invalid type for `value`: %s"
               (invalid_type json "a string")))
  | Some json ->
      Error (invalid_type json "struct MockExperimentalMethodParams")

(* thread/memory/read (thread_memory.rs): summary only when the
   MemoryTool feature ("memories", default off) and
   memories.use_memories (default on) are both enabled, read
   from the resolved version directory with no fallback; a
   missing or whitespace-only summary reads as null. *)
let memory_summary ~memory_tool_enabled ~use_memories ~file_contents =
  if not (memory_tool_enabled && use_memories) then None
  else
    match file_contents with
    | Some summary ->
        let trimmed =
          let len = String.length summary in
          let is_space c =
            c = ' ' || c = '\t' || c = '\n' || c = '\r'
          in
          let rec first i =
            if i < len && is_space summary.[i] then first (i + 1)
            else i
          in
          let rec last i =
            if i > 0 && is_space summary.[i - 1] then last (i - 1)
            else i
          in
          let lo = first 0 and hi = last len in
          if hi <= lo then "" else String.sub summary lo (hi - lo)
        in
        if trimmed = "" then None else Some summary
    | None -> None

let memory_read_response summary =
  J.Object [ ("summary", J.opt_string summary) ]

(* memories.version: explicit "v2" selects memories_v2, anything
   else the MemoriesConfig default v1 (fresh-profile v2
   selection stays behind this decision). *)
let memory_directory_of_version = function
  | Some "v2" -> "memories_v2"
  | _ -> "memories"
