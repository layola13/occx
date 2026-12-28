(* Protocol round 15, part 5: remaining long tail, item by
   item (T2 protocol, 2026-12-23; transcription only, hard
   rule until 2026-12-24 07:36 CST: compile sanity only;
   nothing here executes a compare, a golden, an SDK sample,
   or a database).

   Each section names the COVERAGE remaining-long-tail item
   it closes, from the round-14 list:
   1. Internal RolloutLine payload definition schemas
      (referenced by name since round 13): the 13-variant
      registry with wire tags, payload types, and the
      schemars envelope construction.
   2. prettier / ruff formatting (external since round 13):
      the formatting semantics that apply to the generated
      TS/Python subsets, as formatters over generated
      declaration shapes.
   3. ts_number field types float pending integrator retype:
      the mechanical edit plan over the round-10 migration
      registry.
   4. SDK behaviour unexecuted / encode revalidation opt-in:
      model_dump semantics (modes, by_alias, exclude_none,
      exclude_unset, round_trip) over codec plans.
   5. Compression true async concurrency: the rollout
      compression queue state machine (ordering, barrier,
      backpressure) whose sequential batches rounds 6-14
      modelled.
   6. SQLite quick-check interrupt: progress-handler /
      interrupt semantics around pragma quick_check(1).
   7. macOS ACL / Windows private-directory guards
      predicate-only on Linux: the predicate registry with
      platform applicability.
   8. serde error columns not core-verified: the position
      convention formalized (line/column from byte offset,
      peek-index adjustment).
   9. Encoder choices spec-valid, not byte-identical to
      libzstd level 3: the parameter surface that decides
      byte identity, registered field by field.
   10. bwrap/seatbelt argv/profile rendering is the sandbox
      track's; the projection record here is its input: the
      input contract registry.

   Reuse (iron rule): Codex_json.t shapes, codec plans from
   Codex_json_schema_validator_codecs, ts_number migrations from
   Codex_record_codecs, RolloutItem variant list from
   Codex_precomputed_export_pydantic_plans, projection types from round 14
   (Codex_permissions_enforcement). No dune dependency on
   the ococ library. *)

module J = Codex_json
module Sem = Codex_json_schema_validator_codecs
module RC = Codex_record_codecs
module LT = Codex_precomputed_export_pydantic_plans
module Perm = Codex_permissions_enforcement

(* ============================================================
   1. RolloutLine payload definition schemas.

   RolloutItemWire (history/src/rollout_payload.rs):
   #[serde(tag = "type", rename_all = "snake_case")] over 13
   variants, each {type, payload} with two metadata-bearing
   exceptions (ResponseItem carries optional harness
   metadata beside payload; EventMsg payload is the EventMsg
   itself with schemars(with = "EventMsg")). RolloutLine
   flattens the item beside timestamp/ordinal. The internal
   JSON schema (RolloutLine.json) is therefore: title
   RolloutLine, required [timestamp], properties timestamp
   + ordinal, and a oneOf over the 13 envelope shapes, with
   definitions for every payload type (transitively). *)

type rollout_payload_schema = {
  rps_variant : string;
  rps_wire_tag : string;
  rps_payload_type : string;
  rps_extra_properties : (string * string) list;
    (* property -> shape summary, beside type/payload *)
  rps_definitions : string list;
    (* definition names this variant pulls into the bundle *)
}

let rollout_payload_schemas =
  [ { rps_variant = "SessionMeta"; rps_wire_tag = "session_meta";
      rps_payload_type = "SessionMetaLine";
      rps_extra_properties = [];
      rps_definitions = [ "SessionMetaLine"; "SessionMeta" ] };
    { rps_variant = "DynamicToolsUpdated";
      rps_wire_tag = "dynamic_tools_updated";
      rps_payload_type = "DynamicToolsUpdatedPayload";
      rps_extra_properties = [];
      rps_definitions =
        [ "DynamicToolsUpdatedPayload"; "DynamicToolSpec" ] };
    { rps_variant = "ResponseItem"; rps_wire_tag = "response_item";
      rps_payload_type = "ResponseItem";
      rps_extra_properties =
        [ ("metadata",
           "{anyOf: [$ref CodexHarnessMetadata, null]} \
            (serde default + skip_serializing_if none)") ];
      rps_definitions =
        [ "ResponseItem"; "CodexHarnessMetadata"; "ContentItem" ] };
    { rps_variant = "InterAgentCommunication";
      rps_wire_tag = "inter_agent_communication";
      rps_payload_type = "InterAgentCommunication";
      rps_extra_properties = [];
      rps_definitions = [ "InterAgentCommunication" ] };
    { rps_variant = "InterAgentCommunicationMetadata";
      rps_wire_tag = "inter_agent_communication_metadata";
      rps_payload_type = "InterAgentCommunicationMetadataPayload";
      rps_extra_properties = [];
      rps_definitions =
        [ "InterAgentCommunicationMetadataPayload" ] };
    { rps_variant = "Compacted"; rps_wire_tag = "compacted";
      rps_payload_type = "CompactedItem";
      rps_extra_properties = [];
      rps_definitions = [ "CompactedItem" ] };
    { rps_variant = "TurnContext"; rps_wire_tag = "turn_context";
      rps_payload_type = "TurnContextItem";
      rps_extra_properties = [];
      rps_definitions =
        [ "TurnContextItem"; "SandboxPolicy";
          "FileSystemSandboxPolicy" ] };
    { rps_variant = "TokenUsageRecord";
      rps_wire_tag = "token_usage_record";
      rps_payload_type = "TokenUsageRecord";
      rps_extra_properties = [];
      rps_definitions = [ "TokenUsageRecord"; "TokenUsage" ] };
    { rps_variant = "WorldState"; rps_wire_tag = "world_state";
      rps_payload_type = "WorldStateItem";
      rps_extra_properties = [];
      rps_definitions = [ "WorldStateItem" ] };
    { rps_variant = "SecurityRiskScore";
      rps_wire_tag = "security_risk_score";
      rps_payload_type = "SecurityRiskScore";
      rps_extra_properties = [];
      rps_definitions = [ "SecurityRiskScore" ] };
    { rps_variant = "RetainedContext";
      rps_wire_tag = "retained_context";
      rps_payload_type = "RetainedContextEvent";
      rps_extra_properties = [];
      rps_definitions =
        [ "RetainedContextEvent"; "RetainedUserMessage" ] };
    { rps_variant = "EventMsg"; rps_wire_tag = "event_msg";
      rps_payload_type = "EventMsg";
      rps_extra_properties = [];
      rps_definitions = [ "EventMsg" ] };
    { rps_variant = "RealtimeItem"; rps_wire_tag = "realtime_item";
      rps_payload_type = "RealtimeItem";
      rps_extra_properties = [];
      rps_definitions = [ "RealtimeItem" ] } ]

let rollout_envelope_schema (entry : rollout_payload_schema) =
  let properties =
    [ ("type",
       J.Object
         [ ("type", J.String "string");
           ("enum", J.Array [ J.String entry.rps_wire_tag ]) ]);
      ("payload",
       J.Object
         [ ( "$ref",
             J.String ("#/definitions/" ^ entry.rps_payload_type) )
         ]) ]
    @ List.map
        (fun (name, _shape) ->
          ( name,
            J.Object
              [ ( "anyOf",
                  J.Array
                    [ J.Object
                        [ ( "$ref",
                            J.String
                              ("#/definitions/CodexHarnessMetadata")
                          ) ];
                      J.Object [ ("type", J.String "null") ] ] ) ]
          ))
        entry.rps_extra_properties
  in
  J.Object
    [ ("type", J.String "object");
      ( "required",
        J.Array [ J.String "type"; J.String "payload" ] );
      ("properties", J.Object properties) ]

(* The internal RolloutLine schema document shape (definitions
   bodies belong to the owning types; the registry above is
   the complete list of names the document must carry). *)
let rollout_line_schema_document =
  let definitions =
    List.concat_map (fun e -> e.rps_definitions)
      rollout_payload_schemas
    |> List.sort_uniq compare
  in
  ( J.Object
      [ ("$schema", J.String "http://json-schema.org/draft-07/schema#");
        ("title", J.String "RolloutLine");
        ("type", J.String "object");
        ("required", J.Array [ J.String "timestamp" ]);
        ( "properties",
          J.Object
            [ ("timestamp", J.Object [ ("type", J.String "string") ]);
              ( "ordinal",
                J.Object
                  [ ("format", J.String "uint64");
                    ("minimum", J.Number "0");
                    ( "type",
                      J.Array
                        [ J.String "integer"; J.String "null" ] ) ]
              ) ] );
        ( "oneOf",
          J.Array (List.map rollout_envelope_schema
                     rollout_payload_schemas) ) ],
    definitions )

let rollout_variant_of_wire_tag tag =
  List.find_opt (fun e -> e.rps_wire_tag = tag)
    rollout_payload_schemas

(* ============================================================
   2. prettier / ruff formatting semantics for the generated
   subsets.

   Prettier (generated TS): printWidth 80, tabWidth 2,
   double quotes, semicolons, trailingComma all, bracket
   spacing, arrowParens always, endOfLine lf. For the
   generated declaration shapes the observable rules are:
   import statements one per line (sorted by the generator,
   prettier does not sort), object types inline when they
   fit in 80 columns else one field per line indented 2
   with a trailing comma after the last field, union types
   break before each | when they do not fit, string literals
   double-quoted. *)

let prettier_print_width = 80
let ruff_line_length = 88

let prettier_format_object_type ~name fields =
  let inline =
    "export type " ^ name ^ " = { "
    ^ String.concat ", " fields ^ " };"
  in
  if String.length inline <= prettier_print_width then inline ^ "\n"
  else
    "export type " ^ name ^ " = {\n"
    ^ String.concat ""
        (List.map (fun f -> "  " ^ f ^ ",\n") fields)
    ^ "};\n"

let prettier_format_union_type ~name variants =
  let inline =
    "export type " ^ name ^ " = " ^ String.concat " | " variants
    ^ ";"
  in
  if String.length inline <= prettier_print_width then inline ^ "\n"
  else
    "export type " ^ name ^ " =\n"
    ^ String.concat ""
        (List.mapi
           (fun i v ->
             if i = 0 then "  | " ^ v ^ "\n" else "  | " ^ v ^ "\n")
           variants)
    |> fun body ->
    String.sub body 0 (String.length body - 1) ^ ";\n"

let prettier_double_quote s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      if c = '"' then Buffer.add_string buf "\\\""
      else if c = '\\' then Buffer.add_string buf "\\\\"
      else Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

(* Ruff format (generated Python): line-length 88, double
   quotes, indent 4, magic trailing comma (a collection with
   a trailing comma stays exploded one element per line),
   two blank lines between top-level definitions, one blank
   line between methods, final newline. For generated model
   classes the observable rule is the field list shape. *)

let ruff_format_class ~name ~bases fields =
  let header =
    "class " ^ name
    ^ (match bases with
       | [] -> ""
       | _ -> "(" ^ String.concat ", " bases ^ ")")
    ^ ":"
  in
  if fields = [] then header ^ "\n    pass\n"
  else
    header ^ "\n"
    ^ String.concat ""
        (List.map (fun f -> "    " ^ f ^ "\n") fields)

let ruff_format_call ~name args =
  let inline = name ^ "(" ^ String.concat ", " args ^ ")" in
  if String.length inline <= ruff_line_length then inline
  else
    name ^ "(\n"
    ^ String.concat ""
        (List.map (fun a -> "    " ^ a ^ ",\n") args)
    ^ ")"

let ruff_double_quote s =
  if String.contains s '"' && not (String.contains s '\'') then
    "'" ^ s ^ "'"
  else prettier_double_quote s

(* ============================================================
   3. ts_number integrator retype edit plan. The 11 fields
   round 8 typed ts_number (float) and round 9 resolved;
   this is the mechanical checklist the integrator applies
   to Codex_generated_schema (a file this track does not
   edit), with the exactness guard each retype needs. *)

type retype_edit = {
  re_owner : string;
  re_field : string;
  re_wire : string;
  re_from : string;
  re_to : string;
  re_guard : string;
}

let ts_number_retype_plan =
  List.map
    (fun (m : RC.ts_number_migration) ->
      { re_owner = m.mig_owner; re_field = m.mig_field;
        re_wire = m.mig_wire; re_from = m.mig_old_type;
        re_to = m.mig_new_type;
        re_guard =
          (match m.mig_precision with
           | "uint32" -> "0 <= v <= 4294967295, exact source text"
           | "int64" -> "exact source text, i64 range"
           | "uint64" -> "source text kept, may exceed i64"
           | "double" -> "float unchanged, genuine JSON number"
           | _ -> "source text kept verbatim") })
    RC.ts_number_migrations

let ts_number_retype_checklist =
  List.map
    (fun e ->
      Printf.sprintf "%s.%s (wire %s): %s -> %s [%s]" e.re_owner
        e.re_field e.re_wire e.re_from e.re_to e.re_guard)
    ts_number_retype_plan

(* ============================================================
   4. SDK model_dump semantics. Encoding a validated model
   back out: mode python keeps Python values (here: JSON
   shapes), mode json serializes to JSON-compatible values;
   by_alias emits wire names instead of field names;
   exclude_none drops None fields; exclude_unset drops
   fields that were not explicitly set at construction;
   exclude_defaults drops fields equal to their default;
   round_trip keeps values re-validatable. Revalidation on
   dump is opt-in (model_config revalidate_instances /
   serialize_as_any): by default dump does not re-run
   validators, which is why a mutated invalid instance
   still dumps. *)

type dump_options = {
  dump_mode_json : bool;
  dump_by_alias : bool;
  dump_exclude_none : bool;
  dump_exclude_unset : bool;
  dump_exclude_defaults : bool;
  dump_round_trip : bool;
}

let dump_options_default =
  { dump_mode_json = false; dump_by_alias = false;
    dump_exclude_none = false; dump_exclude_unset = false;
    dump_exclude_defaults = false; dump_round_trip = false }

let model_dump options (plan : Sem.codec_plan) ~set_fields value =
  match value with
  | J.Object fields ->
      let dumped =
        List.filter_map
          (fun (f : Sem.codec_field) ->
            let present =
              match List.assoc_opt f.cf_wire fields with
              | Some _ as v -> v
              | None -> (
                  match f.cf_python with
                  | Some py -> List.assoc_opt py fields
                  | None -> None)
            in
            match present with
            | None -> None
            | Some v ->
                if options.dump_exclude_none && v = J.Null then None
                else if options.dump_exclude_unset
                        && not (List.mem f.cf_wire set_fields)
                        && (match f.cf_python with
                            | Some py ->
                                not (List.mem py set_fields)
                            | None -> true)
                then None
                else if options.dump_exclude_defaults
                        && f.cf_default <> None
                        && not (List.mem f.cf_wire set_fields)
                then None
                else
                  let key =
                    if options.dump_by_alias then f.cf_wire
                    else
                      match f.cf_python with
                      | Some py -> py
                      | None -> f.cf_wire
                  in
                  Some (key, v))
          plan.cp_fields
      in
      J.Object dumped
  | other -> other

(* model_dump_json: dump in json mode, then serialize with
   no spaces (pydantic-core to_json separators) and
   ensure_ascii off (UTF-8 passthrough). *)
let model_dump_json options plan ~set_fields value =
  let dumped =
    model_dump { options with dump_mode_json = true } plan
      ~set_fields value
  in
  J.to_string dumped

(* ============================================================
   5. Compression async concurrency state machine.

   Rollout compression runs on a background worker fed by a
   bounded channel: producers enqueue line batches, the
   worker compresses in enqueue order (the .zst stream is a
   single frame sequence, so order is observable), a flush
   request is a barrier (all batches enqueued before it are
   durable when it completes), shutdown drains then closes.
   Backpressure: enqueue blocks (or errors, per call site)
   when the channel is full. The state machine below is the
   semantic content; rounds 6-14 executed the batches
   sequentially, which is outcome-equivalent. *)

type compression_job =
  | Job_batch of int (* batch id, enqueue order *)
  | Job_flush of int (* barrier id *)
  | Job_shutdown

type compression_state = {
  cs_capacity : int;
  cs_queue : compression_job list; (* FIFO *)
  cs_completed_batches : int list; (* in completion order *)
  cs_completed_flushes : int list;
  cs_shutdown : bool;
  cs_worker_busy : compression_job option;
}

let compression_init ~capacity =
  { cs_capacity = capacity; cs_queue = [];
    cs_completed_batches = []; cs_completed_flushes = [];
    cs_shutdown = false; cs_worker_busy = None }

type enqueue_result =
  | Enqueued
  | Enqueue_full (* backpressure *)
  | Enqueue_closed (* after shutdown *)

let compression_enqueue state job =
  if state.cs_shutdown then (state, Enqueue_closed)
  else if List.length state.cs_queue >= state.cs_capacity then
    (state, Enqueue_full)
  else
    ( { state with
        cs_queue = state.cs_queue @ [ job ];
        cs_shutdown = job = Job_shutdown },
      Enqueued )

(* One worker step: take the head job and complete it.
   Flush completes only when reached, which by FIFO means
   every earlier batch has completed: the barrier property. *)
let compression_worker_step state =
  match state.cs_queue with
  | [] -> state
  | job :: rest ->
      let state = { state with cs_queue = rest } in
      (match job with
       | Job_batch id ->
           { state with
             cs_completed_batches =
               state.cs_completed_batches @ [ id ] }
       | Job_flush id ->
           { state with
             cs_completed_flushes =
               state.cs_completed_flushes @ [ id ] }
       | Job_shutdown -> state)

let compression_drain state =
  let rec go state =
    if state.cs_queue = [] then state
    else go (compression_worker_step state)
  in
  go state

let compression_flush_satisfied state flush_id =
  List.mem flush_id state.cs_completed_flushes

(* ============================================================
   6. SQLite quick-check interrupt semantics.

   validation.rs runs PRAGMA quick_check(1) once per file
   identity; the (1) limits reported errors to one row.
   Interruption surfaces: sqlite3_interrupt from another
   thread, or a progress handler (sqlite3_progress_handler)
   returning nonzero, both yield SQLITE_INTERRUPT (9) with
   message "interrupted" from the running statement. The
   CLI-child engine here cannot receive an in-process
   interrupt; the registry is the contract the integrator
   wires when the SQLite projection becomes a library call
   (OCCX-009). *)

type sqlite_interrupt_source =
  | Interrupt_thread (* sqlite3_interrupt *)
  | Interrupt_progress_handler (* handler returned nonzero *)
  | Interrupt_timeout (* busy_timeout expiry is SQLITE_BUSY, not interrupt *)

let sqlite_interrupt_code = 9 (* SQLITE_INTERRUPT *)
let sqlite_busy_code = 5 (* SQLITE_BUSY *)
let sqlite_interrupt_message = "interrupted"

let quick_check_pragma = "PRAGMA quick_check(1)"

type quick_check_result =
  | Quick_check_ok
  | Quick_check_corrupt of string (* first reported row *)
  | Quick_check_interrupted of sqlite_interrupt_source
  | Quick_check_busy

let quick_check_classify ~exit_ok rows =
  match rows with
  | [ "ok" ] -> Quick_check_ok
  | row :: _ when not exit_ok -> Quick_check_corrupt row
  | row :: _ -> Quick_check_corrupt row
  | [] -> Quick_check_corrupt "quick_check returned no rows"

(* ============================================================
   7. Platform guard predicates (macOS ACL / Windows
   private-directory), predicate-only on Linux: each guard
   names where it applies, what it checks, and the Linux
   behaviour (no-op / mode-bits analogue). *)

type platform_guard = {
  pg_name : string;
  pg_platform : string;
  pg_check : string;
  pg_linux_behaviour : string;
}

let platform_guards =
  [ { pg_name = "macos_acl_deny_write";
      pg_platform = "macOS";
      pg_check =
        "extended ACL entries denying write on protected \
         paths (.git/.codex) under seatbelt";
      pg_linux_behaviour =
        "no-op; bwrap read-only bind mounts carry the \
         equivalent" };
    { pg_name = "windows_private_directory";
      pg_platform = "Windows";
      pg_check =
        "DACL restricted to the current user on CODEX_HOME \
         and sandbox temp directories";
      pg_linux_behaviour =
        "mode 0700 directory / 0600 file checks are the \
         analogue" };
    { pg_name = "windows_case_insensitive_paths";
      pg_platform = "Windows";
      pg_check =
        "path identity and prefix checks fold ASCII case \
         (round 14 windows normalize/identity)";
      pg_linux_behaviour =
        "case-sensitive; local_aliases probe decides per \
         volume" };
    { pg_name = "macos_case_insensitive_volume";
      pg_platform = "macOS";
      pg_check =
        "APFS default case-insensitive: alias canonicalization \
         before policy matching";
      pg_linux_behaviour =
        "probe-injected predicate (round 14 local_aliases)" } ]

(* ============================================================
   8. serde_json error position convention.

   serde_json reports line/column (1-based) at the error
   position; its parser peeks one byte ahead, so for errors
   detected at a peeked byte the reported column is the
   position of that byte, and for end-of-input errors the
   position is one past the last byte. Columns count bytes
   since the last newline (not code points). The function
   below is the convention round 13's strict parser follows;
   core-verification by execution remains registered. *)

let serde_error_position text byte_offset =
  let offset = max 0 (min byte_offset (String.length text)) in
  let line = ref 1 and line_start = ref 0 in
  for i = 0 to offset - 1 do
    if text.[i] = '\n' then begin
      incr line;
      line_start := i + 1
    end
  done;
  (!line, offset - !line_start + 1)

let serde_error_display message text byte_offset =
  let line, column = serde_error_position text byte_offset in
  Printf.sprintf "%s at line %d column %d" message line column

(* ============================================================
   9. libzstd level-3 byte-identity parameter surface.
   The round-14 encoder is spec-valid; byte identity with
   libzstd at level 3 additionally depends on these
   parameters and choices. Values are the registered
   surface (cParams fields), not a claim of identity. *)

type zstd_level_params = {
  zp_level : int;
  zp_window_log : int;
  zp_chain_log : int;
  zp_hash_log : int;
  zp_search_log : int;
  zp_min_match : int;
  zp_target_length : int;
  zp_strategy : string;
}

let zstd_level3_params =
  { zp_level = 3; zp_window_log = 21; zp_chain_log = 23;
    zp_hash_log = 22; zp_search_log = 5; zp_min_match = 3;
    zp_target_length = 0; zp_strategy = "ZSTD_lazy" }

let zstd_byte_identity_factors =
  [ "match search (hash/chain tables, lazy evaluation depth)";
    "block splitting at 128 KiB target block size";
    "Huffman table log selection and weight rounding";
    "FSE accuracy logs for LL/ML/OF tables";
    "repeat-offset candidate evaluation order";
    "window log clamping to content size (single segment)";
    "inBuff/target block size job splitting in MT mode" ]

(* ============================================================
   10. Sandbox projection input contract: the record the
   sandbox track consumes to render bwrap argv / seatbelt
   profile. Rendering itself is that track's; the fields
   and their invariants are registered here from the
   round-14 projection. *)

type sandbox_projection_input = {
  spi_readable_roots : string list;
  spi_writable_roots : string list;
  spi_unreadable_roots : string list;
  spi_unreadable_globs : string list;
  spi_network_enabled : bool;
  spi_protected_paths : string list;
    (* .git/.codex under writable roots, forced read-only *)
}

let sandbox_projection_invariants =
  [ "readable/writable/unreadable roots are absolute, \
     normalized, deduplicated, sorted (round 14)";
    "unreadable roots win over readable/writable on overlap \
     (deny-first)";
    "protected paths are carved out of writable roots even \
     when the root itself is writable";
    "network is off unless explicitly enabled in policy";
    "glob deny-read entries are expanded by the sandbox \
     track at mount-plan time, not here" ]

let projection_input_of_resolved
    (resolved : Perm.resolved_file_system_permissions) =
  { spi_readable_roots = resolved.rfp_readable_roots;
    spi_writable_roots =
      List.map
        (fun (root : Perm.writable_root) -> root.wr_root)
        resolved.rfp_writable_roots;
    spi_unreadable_roots = resolved.rfp_unreadable_roots;
    spi_unreadable_globs = resolved.rfp_unreadable_globs;
    spi_network_enabled = false;
    spi_protected_paths =
      List.concat_map
        (fun (root : Perm.writable_root) ->
          root.wr_read_only_subpaths)
        resolved.rfp_writable_roots }
