(* One-call root supply for the exec turn (differential
   #8/#153): everything the root renderer/executor still has
   to wire by hand, gathered behind one record so the root
   side is a fixed sequence with no provider decisions left
   in it.

   Root wiring (exec --json surface):
   0. when supply.instructions_file_error is Some message,
      print "Error: " ^ message to stderr and exit nonzero
      before any request (oracle model_instructions_file
      missing/empty, pass 16);
   1. let supply = Codex_exec_root_supply.supply ~model
        ~item_id:"item_0" ~auth ~provider ~internal_session
        ~post_turn_compaction ~on_retry () in
   2. print thread.started; then print every
      supply.warning_items entry BEFORE turn.started
      (oracle hi/err401 item_0, tier item_0+item_1 order);
   3. identity = resolve_sandbox_identity identity
        ~explicit_mode ~cli_mode ~project_mode ();
      request/headers from assemble_exec_request (or
      assemble_exec_request_supplied for explicit prefix);
   4. stream_exec_turn supply ~base_url ~headers ~request
        ~on_event -- compression and the unbounded-retry
        gate are already resolved inside supply;
   5. on Error err, print final_error_lines (the bare
      {"type":"error"} line then {"type":"turn.failed"})
      and exit nonzero; on_retry messages are the
      Reconnecting... {"type":"error"} lines between.
   Engine-session binding: pass engine_frame_executor as
   the frame executor where the root binds the native
   engine (Codex_engine_session.execute_frame).

   Semantics are upstream's, not new: warning =
   turn_context.rs maybe_emit_model_warnings_for_turn,
   compression = client.rs responses_request_compression
   (feature enable_request_compression, default true),
   unbounded retries = responses_retry.rs gate (feature
   unbounded_connection_retries, default true; off for
   internal sessions, Amazon Bedrock, post-turn
   compaction). Overlap registered: protocol/cli config
   resolution and the exec renderer stay root-side;
   nothing replaced there. *)

module J = Codex_json
module Cfg = Codex_user_config_defaults

type exec_root_supply = {
  (* model_instructions_file hard error (missing/empty file,
     upstream wording without the "Error: " prefix); root
     prints it and exits nonzero before any request. The
     happy path is already spliced by assemble_exec_request,
     as are the include_* instruction gates and the
     personality-none section strip. *)
  instructions_file_error : string option;
  (* Warning items (item.completed error) in oracle order:
     unsupported service tier first, then synthetic-origin
     model metadata; ids increment from the supplied first
     item id. Empty when neither applies. *)
  warning_items : J.t list;
  (* First warning item, for single-warning consumers. *)
  warning_item : J.t option;
  (* zstd request compression for this turn. *)
  compression : bool;
  (* Unbounded connection-retry gate for this turn. *)
  unbounded_connection_retries : bool;
  (* Retry options with the gate and root callbacks bound. *)
  retry_options : Codex_transport.stream_retry_options;
}

let warning_event_json ~item_id ~message =
  J.obj
    [
      ("type", J.str "item.completed");
      ( "item",
        J.obj
          [
            ("id", J.str item_id);
            ("type", J.str "error");
            ("message", J.str message);
          ] );
    ]

(* session/mod.rs unsupported_service_tier_warning. *)
let service_tier_warning_message ~model =
  match Codex_responses.configured_service_tier () with
  | Some tier
    when tier <> "default"
         && not (Codex_responses.service_tier_supported model tier) ->
      Some
        (Printf.sprintf
           "Configured service tier `%s` is not advertised as \
            supported for model `%s` and will be omitted from \
            requests."
           tier model)
  | _ -> None

let model_warning_message ~model =
  if
    Codex_models.model_origin_is_synthetic
      ~catalog_slugs:(Codex_models.bundled_catalog_slugs ()) model
  then Some (Codex_models.model_metadata_warning_message model)
  else None

let model_warning_item ~item_id ~model =
  match model_warning_message ~model with
  | Some message -> Some (warning_event_json ~item_id ~message)
  | None -> None

(* Ids increment from the root's first item id ("item_0" ->
   item_0, item_1, ...); a non-numeric suffix is kept
   verbatim for the first item and suffixed after. *)
let warning_items ~item_id ~model =
  let messages =
    List.filter_map
      (fun message -> message)
      [ service_tier_warning_message ~model;
        model_warning_message ~model ]
  in
  let prefix, start =
    let len = String.length item_id in
    let rec scan i =
      if i > 0 && item_id.[i - 1] >= '0' && item_id.[i - 1] <= '9'
      then scan (i - 1)
      else i
    in
    let cut = scan len in
    if cut = len then (item_id, None)
    else
      ( String.sub item_id 0 cut,
        int_of_string_opt (String.sub item_id cut (len - cut)) )
  in
  List.mapi
    (fun index message ->
      let id =
        match start with
        | Some start -> prefix ^ string_of_int (start + index)
        | None ->
            if index = 0 then item_id
            else item_id ^ "_" ^ string_of_int index
      in
      warning_event_json ~item_id:id ~message)
    messages

let request_compression ~auth ~provider =
  Codex_transport.responses_request_compression
    ~enable_request_compression:
      (Cfg.feature_enabled ~key:"enable_request_compression"
         ~default:true)
    ~auth ~provider

let unbounded_connection_retries ~provider ~internal_session
    ~post_turn_compaction =
  Cfg.feature_enabled ~key:"unbounded_connection_retries" ~default:true
  && (not post_turn_compaction)
  && (not internal_session)
  && not (Codex_provider_info.is_amazon_bedrock provider)

let supply ~model ~item_id ~auth ~provider ~internal_session
    ~post_turn_compaction ?on_retry ?sleep_ms () =
  let unbounded =
    unbounded_connection_retries ~provider ~internal_session
      ~post_turn_compaction
  in
  let retry_options =
    let base = Codex_transport.default_stream_retry_options in
    let base =
      { base with unbounded_connection_retries = unbounded }
    in
    let base =
      match on_retry with
      | Some on_retry -> { base with on_retry }
      | None -> base
    in
    match sleep_ms with
    | Some sleep_ms -> { base with sleep_ms }
    | None -> base
  in
  let warnings = warning_items ~item_id ~model in
  {
    instructions_file_error =
      (match Codex_responses.model_instructions_file_result () with
       | Error message -> Some message
       | Ok _ -> None);
    warning_items = warnings;
    warning_item =
      (match warnings with [] -> None | first :: _ -> Some first);
    compression = request_compression ~auth ~provider;
    unbounded_connection_retries = unbounded;
    retry_options;
  }

(* The streaming call with both gates already applied; the
   root supplies only transport coordinates and callbacks. *)
let stream_exec_turn supply ~base_url ~headers ~request ~on_event =
  Codex_transport.stream_responses_with_options_and_compression
    supply.retry_options ~compression:supply.compression ~base_url
    ~headers ~request ~on_event ()

(* Final exec --json error rendering (oracle err401): the
   bare error line, then turn.failed carrying the same
   message. Reconnecting... notices arrive through on_retry
   and render as exec_error_event_json lines. *)
let exec_error_event_json ~message =
  J.obj [ ("type", J.str "error"); ("message", J.str message) ]

let exec_turn_failed_event_json ~message =
  J.obj
    [
      ("type", J.str "turn.failed");
      ("error", J.obj [ ("message", J.str message) ]);
    ]

let final_error_lines ~message =
  [
    J.to_string (exec_error_event_json ~message);
    J.to_string (exec_turn_failed_event_json ~message);
  ]

(* Sandbox mode resolution the provider default cannot see:
   explicit root supply wins, then CLI override, then
   project config, then $CODEX_HOME/config.toml (already
   applied by assemble_exec_request when root passes
   nothing), then the identity as handed in. An explicit
   read-only from any layer stamps read-only even over a
   configured mode -- the case the config-default supply
   cannot distinguish. Workspace-write picks up the
   configured network flag unless root overrides it. *)
let resolve_sandbox_identity identity ?explicit_mode ?cli_mode
    ?project_mode ?network_enabled () =
  let mode =
    match explicit_mode with
    | Some _ as mode -> mode
    | None -> (
        match cli_mode with
        | Some _ as mode -> mode
        | None -> (
            match project_mode with
            | Some _ as mode -> mode
            | None -> Cfg.sandbox_mode ()))
  in
  match mode with
  | None -> identity
  | Some mode ->
      let network_enabled =
        match network_enabled with
        | Some enabled -> enabled
        | None -> (
            match Cfg.workspace_write_network_access () with
            | Some enabled -> enabled
            | None -> false)
      in
      (match
         Codex_responses.with_sandbox_mode identity ~mode
           ~network_enabled ()
       with
       | Some stamped -> stamped
       | None -> identity)

(* Native engine-session binding: the frame executor the
   root installs where sqrequest frames were dispatched. *)
let engine_frame_executor = Codex_engine_session.execute_frame
