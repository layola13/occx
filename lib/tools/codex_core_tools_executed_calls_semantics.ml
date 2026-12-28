(* Completeness deepening round 4 (2026-12-24, tools line):
   semantic 1:1 bodies for 30 registry-only core/tools
   occurrences: context 6 (boxed_tool_output, ToolEnvironments
   single_executor/single_id/hook_ids, FunctionToolOutput and
   ApplyPatchToolOutput from_text), executed_tool_calls 12 +
   request_metadata 5 + seen_ids 5 + direct_tests
   connector_result_turn 1, user_messaging capture_delivery 1
   (upstream codex 52baeae).  Root-owned session/auth/host
   effects are parameters; decision sequence and error
   wording are upstream-verbatim. *)

module Base = Codex_mcp_binding_catalog_auth_semantics
module Catalog_cache = Codex_mcp_catalog_cache_body

let eq_ignore_case = Base.eq_ignore_case

(* ============ context.rs ============ *)

module Context = struct
  (* ToolOutput is a trait object upstream; the box is the
     identity over the concrete output value. *)
  let boxed_tool_output output = output

  type turn_environment = { environment_id : string }

  type tool_environments =
    | Arguments of (string * turn_environment) list
    | Terminal of turn_environment
    | Mcp of { owner : string option }
    | All

  let single_executor env =
    Arguments [ ("environment_id", env) ]

  let single_id = function
    | Arguments args -> (
        match args with
        | [] -> None
        | (_, first) :: rest ->
            if
              List.for_all
                (fun (_, env) ->
                  env.environment_id = first.environment_id)
                rest
            then Some first.environment_id
            else None)
    | Terminal terminal -> Some terminal.environment_id
    | Mcp { owner } -> owner
    | All -> None

  let hook_ids environments =
    match single_id environments with
    | Some id -> [ id ]
    | None -> (
        match environments with
        | Arguments args ->
            List.map (fun (_, env) -> env.environment_id) args
        | _ -> [])

  type content_item = Input_text of string

  module Function_tool_output = struct
    type t = {
      body : content_item list;
      success : bool option;
      post_tool_use_response : string option;
    }

    let from_text text success =
      {
        body = [ Input_text text ];
        success;
        post_tool_use_response = None;
      }
  end

  module Apply_patch_tool_output = struct
    type t = { text : string }

    let from_text text = { text }
  end
end

(* ============ executed_tool_calls/seen_ids.rs ============ *)

module Seen_ids = struct
  (* Bounded-memory bloom filter: bits are never cleared;
     collisions can withhold a proof, but cannot make an
     observed ID appear fresh again. *)
  let id_filter_words = 8 * 1024
  let max_history_entries = 100_000
  let max_history_id_bytes = 4 * 1024 * 1024
  (* IDs are untrusted strings. A longer ID cannot prove
     freshness without unbounded hashing. *)
  let max_id_bytes = 1024

  type t = {
    bits : int64 array;
    mutable history_ids_indexed : bool;
  }

  let default () =
    {
      bits = Array.make id_filter_words 0L;
      history_ids_indexed = true;
    }

  (* Recording started after session initialization, so
     earlier IDs are unknown. *)
  let unobserved_history () =
    { (default ()) with history_ids_indexed = false }

  (* DefaultHasher (SipHasher13, keys 0/0) over the tuple
     (namespace: u8, id: &str): write_u8, then the str
     bytes and the 0xff terminator, as one byte stream.
     siphash13_zero_key is copy-style reused from
     codex_mcp_catalog_cache_body (registered overlap). *)
  let hash_namespace_id namespace id =
    Catalog_cache.siphash13_zero_key
      (String.make 1 (Char.chr namespace) ^ id ^ "\xff")

  let observe tracker namespace id =
    if String.length id > max_id_bytes then false
    else
      let hash = hash_namespace_id namespace id in
      (* first = hash as usize; step = (hash >> 32) | 1;
         4 probes wrapping over ID_FILTER_WORDS * 64 bits. *)
      let total_bits = id_filter_words * 64 in
      let first =
        Int64.to_int (Int64.rem hash (Int64.of_int total_bits))
      in
      let first = if first < 0 then first + total_bits else first in
      let step =
        Int64.to_int
          (Int64.logor
             (Int64.shift_right_logical hash 32)
             1L)
      in
      let fresh = ref false in
      for probe = 0 to 3 do
        let bit = (first + (probe * step)) mod total_bits in
        let word = tracker.bits.(bit / 64) in
        let mask = Int64.shift_left 1L (bit mod 64) in
        if Int64.logand word mask = 0L then fresh := true;
        tracker.bits.(bit / 64) <- Int64.logor word mask
      done;
      !fresh

  (* Fresh relative to IDs observed in the supplied
     history and this recorder. *)
  let observe_call_id tracker id = observe tracker 0 id

  (* Runtime handles are tracked only within this
     recorder's lifetime. *)
  let observe_runtime_cell_id tracker id = observe tracker 1 id

  let history_ids_indexed tracker = tracker.history_ids_indexed

  (* One history item as seen by observe_history_item:
     the input-or-output call id and the executed-tool-call
     metadata cell_id (the originating exec call, not a
     runtime handle). *)
  type history_item = {
    call_id : string option;
    exec_origin : string option;
  }

  let observe_history_item tracker item bytes_left =
    let ids =
      List.filter_map
        (fun x -> x)
        [ item.call_id; item.exec_origin ]
    in
    let rec go = function
      | [] -> true
      | id :: rest ->
          if
            String.length id > max_id_bytes
            || String.length id > !bytes_left
          then false
          else begin
            bytes_left := !bytes_left - String.length id;
            ignore (observe_call_id tracker id);
            go rest
          end
    in
    go ids

  type rollout_item =
    | Response_item of history_item
    | Compacted of history_item list option
    | Other

  (* Index the supplied history, including paginated
     context. Missing older pages do not invalidate a new
     cell whose calls and outputs are observed locally. *)
  let from_history history =
    let tracker = default () in
    let entries_left = ref max_history_entries in
    let id_bytes_left = ref max_history_id_bytes in
    let stop = ref false in
    let rec go = function
      | [] -> ()
      | _ when !stop -> ()
      | item :: rest ->
          if !entries_left = 0 then begin
            tracker.history_ids_indexed <- false;
            stop := true
          end
          else begin
            decr entries_left;
            (match item with
            | Response_item item ->
                if
                  not
                    (observe_history_item tracker item
                       id_bytes_left)
                then begin
                  tracker.history_ids_indexed <- false;
                  stop := true
                end
            | Compacted replacement ->
                let items =
                  match replacement with
                  | Some items -> items
                  | None -> []
                in
                let rec inner = function
                  | [] -> ()
                  | _ when !stop -> ()
                  | item :: rest ->
                      if !entries_left = 0 then begin
                        tracker.history_ids_indexed <- false;
                        stop := true
                      end
                      else begin
                        decr entries_left;
                        if
                          not
                            (observe_history_item tracker item
                               id_bytes_left)
                        then begin
                          tracker.history_ids_indexed <- false;
                          stop := true
                        end
                        else inner rest
                      end
                in
                inner items
            | Other -> ());
            go rest
          end
    in
    go history;
    tracker
end

(* ============ executed_tool_calls.rs ============ *)

module Executed_tool_calls = struct
  let max_pending_executed_tool_calls = 256
  let openai_organization_header = "openai-organization"
  let openai_project_header = "openai-project"

  let is_result_body_provider_header name =
    eq_ignore_case name "version"
    || eq_ignore_case name "x-openai-originator"

  type result_body_turn = {
    owner : string;
    auth_mode : string;
    turn_id : string;
  }

  type retained_record = {
    complete : bool;
    cell_id : string option;
    runtime_cell_id : string option;
    truncated_call_index_by_id : (string * int) list;
    calls : string list;
  }

  type cell_completion = Recording | Unobserved | Incomplete | Complete

  type cell = {
    mutable dispatch_closed : bool;
    mutable completion : cell_completion;
    pending_calls : string list;
  }

  type state = {
    mutable body_turn : result_body_turn option;
    seen_ids : Seen_ids.t;
    mutable pending_wrapper_origins : string list;
    mutable retained_calls :
      ((string * string) * retained_record) list;
    mutable cells : (string * cell) list;
    mutable invalidated_origins : string list;
  }

  type t = {
    captures_result_bodies_flag : bool;
    mutable state : state option;
  }

  let captures_result_bodies self = self.captures_result_bodies_flag

  (* Provider/turn facts begin_turn gates on, in upstream
     order.  [auth_manager_present] is turn.auth_manager;
     [provider_auth_manager_same] is the Arc::ptr_eq check
     against provider.auth_manager(). *)
  type begin_turn_input = {
    connector_tool_result_passthrough : bool;
    auth_manager_present : bool;
    include_internal_metadata : bool;
    is_amazon_bedrock : bool;
    is_gcp : bool;
    provider_uses_first_party_auth_path : bool;
    gateway_oauth_present : bool;
    provider_auth_manager_same : bool;
    query_params_nonempty : bool;
    (* (name, static value) pairs: http_headers chained
       with env_http_headers (value None). *)
    headers : (string * string option) list;
    owner : string;
    owner_is_current : bool;
    auth_mode : string option;
    base_url : string option;
    is_local_connector_result_gateway : string -> bool;
    turn_id : string;
  }

  let begin_turn self input =
    if
      (not self.captures_result_bodies_flag)
      || not input.connector_tool_result_passthrough
    then None
    else if not input.auth_manager_present then None
    else if
      (not input.include_internal_metadata)
      || input.is_amazon_bedrock || input.is_gcp
      || not input.provider_uses_first_party_auth_path
      || input.gateway_oauth_present
      || not input.provider_auth_manager_same
      || input.query_params_nonempty
      || List.exists
           (fun (name, _static_value) ->
             (not (is_result_body_provider_header name))
             && (not
                   (eq_ignore_case name
                      openai_organization_header))
             && not (eq_ignore_case name openai_project_header))
           input.headers
    then None
    else
      (* auth_mode filtered on owner.is_current(). *)
      let auth_mode =
        if input.owner_is_current then input.auth_mode else None
      in
      match auth_mode with
      | None -> None
      | Some auth_mode ->
          let allowed =
            (auth_mode = "Chatgpt"
            || auth_mode = "ChatgptAuthTokens")
            &&
            match input.base_url with
            | None -> true
            | Some url ->
                input.is_local_connector_result_gateway url
          in
          if not allowed then None
          else
            let capture =
              {
                owner = input.owner;
                auth_mode;
                turn_id = input.turn_id;
              }
            in
            (match self.state with
            | None -> None
            | Some state ->
                state.body_turn <- Some capture;
                Some capture)

  let result_body_turn self turn_id =
    if not self.captures_result_bodies_flag then None
    else
      match self.state with
      | None -> None
      | Some state -> (
          match state.body_turn with
          | Some capture when capture.turn_id = turn_id ->
              Some capture
          | _ -> None)

  (* current_result_turn + permits_result_body gate, then
     start_capture on the turn. *)
  let start_mcp_result_capture ~current_result_turn
      ~permits_result_body ~start_capture nested_call_id =
    match current_result_turn with
    | None -> None
    | Some capture ->
        if permits_result_body capture.auth_mode then
          start_capture nested_call_id
        else None

  (* output is a ResponseItem; only CustomToolCallOutput
     can match.  [discriminant] keys retained_calls with
     the call id. *)
  type response_item =
    | Function_call of { call_id : string }
    | Custom_tool_call of { call_id : string }
    | Tool_search_call of { call_id : string option }
    | Local_shell_call of { call_id : string option }
    | Function_call_output of {
        call_id : string;
        mutable metadata : string option;
      }
    | Custom_tool_call_output of {
        call_id : string;
        mutable metadata : string option;
      }
    | Tool_search_output of {
        call_id : string;
        mutable metadata : string option;
      }
    | Other_item

  let input_call_id = function
    | Function_call { call_id } | Custom_tool_call { call_id } ->
        Some call_id
    | Tool_search_call { call_id }
    | Local_shell_call { call_id } ->
        call_id
    | _ -> None

  let output_call_id = function
    | Function_call_output { call_id; _ }
    | Custom_tool_call_output { call_id; _ }
    | Tool_search_output { call_id; _ } ->
        Some call_id
    | _ -> None

  let is_matching_tool_output call output =
    match input_call_id call with
    | None -> false
    | Some call_id ->
        output_call_id output = Some call_id
        &&
        (match (call, output) with
        | ( (Function_call _ | Local_shell_call _),
            Function_call_output _ )
        | Custom_tool_call _, Custom_tool_call_output _
        | Tool_search_call _, Tool_search_output _ ->
            true
        | _ -> false)

  let exec_output_matches self output nested_tool_names =
    match output with
    | Custom_tool_call_output { call_id; _ } -> (
        match self.state with
        | None -> false
        | Some state -> (
            match
              List.assoc_opt
                ("CustomToolCallOutput", call_id)
                state.retained_calls
            with
            | None -> false
            | Some record ->
                record.complete
                && record.cell_id = Some call_id
                && List.exists
                     (fun name ->
                       List.mem name nested_tool_names
                       || List.mem
                            (Codex_code_mode_runtime
                             .normalize_code_mode_identifier name)
                            nested_tool_names)
                     record.calls))
    | _ -> false

  (* Request bounding clones the same items in the same
     order; it only edits metadata. *)
  type inventory_item = {
    metadata_cell_id : string option;
    executed_calls : string list option;
    has_same_tool_call_inventory : string list -> bool;
  }

  let invalidate_wire_inventory_loss self original bounded =
    match self.state with
    | None -> ()
    | Some state ->
        let rec go originals bounds =
          match (originals, bounds) with
          | original :: originals, bounded :: bounds ->
              (match original.metadata_cell_id with
              | None -> ()
              | Some origin -> (
                  match original.executed_calls with
                  | Some calls when calls <> [] ->
                      if
                        not
                          (bounded
                             .has_same_tool_call_inventory calls)
                      then
                        state.invalidated_origins <-
                          origin :: state.invalidated_origins
                  | _ -> ()));
              go originals bounds
          | _ -> ()
        in
        go original bounded

  type tool_call_source =
    | Direct
    | Direct_plaintext_message
    | Code_mode of { cell_id : string }

  (* Only code-mode results are recorded; the recorder
     lock is released before reading the output, and only
     this turn is refunded on failure (discard). *)
  let record_accepted_result self ~source ~call_id
      ~tool_result_metadata ~result_id_of
      ~record_result_metadata ~discard =
    match source with
    | Code_mode _ -> (
        match self.state with
        | None -> ()
        | Some state ->
            let turn = state.body_turn in
            let metadata = tool_result_metadata () in
            let id = result_id_of metadata in
            if not (record_result_metadata source call_id metadata)
            then discard turn id)
    | Direct | Direct_plaintext_message -> ()

  type record_tool_call_input = {
    call_id : string;
    tool_name : string;
    default_namespace : bool;
    is_code_mode_wrapper : bool;
    (* Hook names checked for exec_command/apply_patch:
       patch name + matcher aliases, plus shell name for
       exec_command; true when a blocking pre-tool-use
       hook matches. *)
    has_blocking_pre_tool_use : string list -> bool;
    patch_hook_name : string;
    patch_matcher_aliases : string list;
    shell_hook_name : string;
    recorded_call_name : string;
    original_bytes : int;
    truncate_recorded : string -> int -> int -> string;
    record_nested_tool_call :
      string -> string -> string -> int -> unit;
  }

  let record_tool_call self ~source input =
    match self.state with
    | None -> ()
    | Some state -> (
        match source with
        | Direct | Direct_plaintext_message ->
            let fresh =
              Seen_ids.observe_call_id state.seen_ids input.call_id
            in
            if not fresh then
              state.invalidated_origins <-
                input.call_id :: state.invalidated_origins;
            if
              fresh && input.is_code_mode_wrapper
              && List.length state.pending_wrapper_origins
                 < max_pending_executed_tool_calls
              && not
                   (List.mem input.call_id
                      state.pending_wrapper_origins)
            then
              state.pending_wrapper_origins <-
                input.call_id :: state.pending_wrapper_origins
        | Code_mode { cell_id } ->
            let recorded_call = ref input.recorded_call_name in
            if
              input.default_namespace
              && (input.tool_name = "exec_command"
                 || input.tool_name = "apply_patch")
            then begin
              (* exec_command can also reach a patch hook
                 after shell interception. *)
              let names =
                input.patch_hook_name
                :: input.patch_matcher_aliases
              in
              let names =
                if input.tool_name = "exec_command" then
                  names @ [ input.shell_hook_name ]
                else names
              in
              if input.has_blocking_pre_tool_use names then
                recorded_call :=
                  input.truncate_recorded !recorded_call
                    input.original_bytes 0
            end;
            input.record_nested_tool_call cell_id input.call_id
              !recorded_call input.original_bytes)

  let finish_cell_recording self cell_id =
    match self.state with
    | None -> ()
    | Some state ->
        (* A closed cell may still be referenced by the
           final wait output. Keep its original binding
           while late truncated results remain eligible
           for backfill. *)
        let has_retained_truncated_calls =
          List.exists
            (fun (_, retained) ->
              retained.runtime_cell_id = Some cell_id
              && retained.truncated_call_index_by_id <> [])
            state.retained_calls
        in
        (match List.assoc_opt cell_id state.cells with
        | None -> ()
        | Some cell ->
            cell.dispatch_closed <- true;
            (match cell.completion with
            | Recording ->
                (* The closed dispatch gate makes this
                   lossless inventory final, even if
                   empty. *)
                cell.completion <- Complete
            | Unobserved | Incomplete ->
                (* Drop unverified cells only after
                   emitting any partial records. *)
                if
                  cell.pending_calls = []
                  && not has_retained_truncated_calls
                then
                  state.cells <-
                    List.remove_assoc cell_id state.cells
            | Complete -> ()))

  (* ---- request_metadata.rs ---- *)

  type request_kind = Compaction | Sampling

  (* project_request_metadata / attach_to_request are the
     root-owned projection; these are the upstream entry
     sequences over it. *)
  let scope_request_metadata ~project_request_metadata items =
    project_request_metadata items None

  let scope_request_metadata_for_reuse ~project_request_metadata
      items =
    let originals = ref [] in
    project_request_metadata items (Some originals);
    !originals

  let restore_request_metadata items originals =
    let items = Array.of_list items in
    List.iter
      (fun (index, original) ->
        match items.(index) with
        | Function_call_output r -> r.metadata <- Some original
        | Custom_tool_call_output r -> r.metadata <- Some original
        | Tool_search_output r -> r.metadata <- Some original
        | _ -> ())
      originals;
    Array.to_list items

  let attach_to_compaction_prompt ~attach_to_request items =
    attach_to_request items [] Compaction

  let attach_to_prompt ~attach_to_request items retry_cache =
    attach_to_request items retry_cache Sampling
end

(* executed_tool_calls_direct_tests.rs: the connector
   result turn fixture: dummy ChatGPT auth, OpenAI
   provider with no base_url, auth manager installed on
   both provider and turn, ConnectorToolResultPassthrough
   enabled. *)
let connector_result_turn ~make_session_and_context
    ~create_dummy_chatgpt_auth ~create_openai_provider
    ~enable_connector_tool_result_passthrough =
  let turn = make_session_and_context () in
  let manager = create_dummy_chatgpt_auth () in
  let provider =
    create_openai_provider ~base_url:None ~auth_manager:manager
  in
  enable_connector_tool_result_passthrough turn;
  (turn, manager, provider)

(* ============ user_messaging.rs ============ *)

module User_messaging = struct
  let capture_delivery ~success_for_logging
      ~is_builtin_async_send ~parse_message ~source_is_code_mode
      ~record_code_mode_delivery ~record_direct_delivery
      ~delivered_mcp_message =
    if not success_for_logging then ()
    else if is_builtin_async_send then
      (* The built-in only produces a hook payload when a
         post-tool hook matches. *)
      match parse_message () with
      | Error _ -> ()
      | Ok message ->
          if source_is_code_mode then
            (* Nested results go back to JavaScript without
               a tool output in history. *)
            record_code_mode_delivery message
          else record_direct_delivery message
    else
      match delivered_mcp_message with
      | Some text -> record_direct_delivery text
      | None -> ()
end
