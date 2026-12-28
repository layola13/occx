(* V8/code-mode host surface semantics, round 5 (tools side).
   Upstream: code-mode-runtime/src/runtime/{mod,globals,
   callbacks,timers,module_loader,value,mcp_result,audio,
   event_channel}.rs + runtime/{settled,content}.js,
   code-mode-runtime/src/output/{mod,output_collection,
   output_render}.rs, code-mode-runtime/src/cell_actor/
   {mod,types,callbacks}.rs.
   No JS engine is embedded or run (hard rule + AGENTS.md:
   no new JS hosts); this module transcribes the observable
   host semantics a JS engine must reproduce: which globals
   exist, argument validation and error wording of every
   helper, timer id/delay normalization, import rejection,
   MCP-result fallback omission, bounded-output retention
   accounting, and cell completion classification. The
   engine itself is host injection (codex_code_mode_host.ml
   carries the wire protocol; codex_code_mode_runtime.ml
   carries exec/wait handler semantics).
   ococ reuse: ococ lib/codemode*.ml is the opencode JS host
   (legacy, to be removed) with opencode helper names; not
   reused. JSON value shape reuses codex_json.ml. *)

module Json = Codex_json

(* ---- globals.rs: install_globals ---- *)

(* Deleted before helpers are installed, in this order. *)
let deleted_globals = [ "console"; "Atomics"; "SharedArrayBuffer"; "WebAssembly" ]

(* Helper functions installed as writable globals, in install
   order. [content] is later wrapped by content.js. *)
let helper_globals =
  [
    "clearTimeout";
    "setTimeout";
    "text";
    "content";
    "image";
    "audio";
    "generatedImage";
    "store";
    "load";
    "notify";
    "yield_control";
    "exit";
  ]

(* Lazy data properties: first read materializes the value and
   V8 replaces the lazy property with a writable data
   property, so later reads (and user writes) do not rebuild
   the catalog. *)
let lazy_catalog_globals = [ "tools"; "ALL_TOOLS" ]

let max_preload_binding_chars = 96

let catalog_unavailable_error = "code-mode catalog is unavailable"
let runtime_state_unavailable_error = "runtime state unavailable"
let unknown_exception_error = "unknown code mode exception"
let execution_terminated_error = "JavaScript execution terminated"

type global_install_step =
  | Delete_global of string
  | Install_lazy_catalog of string
  | Install_helper of string
  | Run_builtin_helpers (* settled.js ^ "\n" ^ content.js *)
  | Run_tool_preload of int (* 1-based index *)

(* Exact install order: deletions, helper function objects are
   created, lazy catalog properties, helper globals, built-in
   JS helpers, then enabled tool preloads in catalog order. *)
let install_plan preload_count =
  List.map (fun name -> Delete_global name) deleted_globals
  @ List.map (fun name -> Install_lazy_catalog name) lazy_catalog_globals
  @ List.map (fun name -> Install_helper name) helper_globals
  @ [ Run_builtin_helpers ]
  @ List.init preload_count (fun i -> Run_tool_preload (i + 1))

let allocate_error what = Printf.sprintf "failed to allocate %s" what
let install_error name = Printf.sprintf "failed to install %s" name
let set_global_error name = Printf.sprintf "failed to set global `%s`" name
let remove_global_error name = Printf.sprintf "failed to remove global `%s`" name

(* run_helpers: TryCatch is non-verbose and does not capture
   the message, so uncaught V8 diagnostics never reach stdout
   (which may carry the host protocol); the reported error is
   bounded to the label and never invokes thrown getters. *)
let helper_compile_error label = Printf.sprintf "failed to compile %s" label
let helper_execute_error label = Printf.sprintf "failed to execute %s" label
let builtin_helpers_label = "built-in JavaScript helpers"

(* Tool preload binding label truncates the tool name to 96
   *chars* (not bytes) for the diagnostic only. *)
let preload_binding tool =
  let buf = Buffer.create 96 in
  let count = ref 0 in
  let i = ref 0 in
  let len = String.length tool in
  while !i < len && !count < max_preload_binding_chars do
    let c = Char.code tool.[!i] in
    let step =
      if c < 0x80 then 1
      else if c < 0xE0 then 2
      else if c < 0xF0 then 3
      else 4
    in
    let step = min step (len - !i) in
    Buffer.add_substring buf tool !i step;
    i := !i + step;
    incr count
  done;
  Buffer.contents buf

let preload_label index tool =
  Printf.sprintf "tool preload #%d for `%s`" (index + 1) (preload_binding tool)

type preload_decision =
  | Preload_run
  | Preload_skip (* no enabled tool with that global name, or name mismatch *)
  | Preload_ambiguous of string (* error wording *)

(* A preload runs only when exactly one enabled tool has the
   preload's global name AND its (namespace, name) equals the
   preload's declared tool identity. Two enabled tools sharing
   the global name is a hard error even if neither matches. *)
let preload_decision ~index ~preload_tool ~preload_name ~preload_namespace
    enabled =
  let matches =
    List.filter (fun (global_name, _, _) -> global_name = preload_tool) enabled
  in
  match matches with
  | _ :: _ :: _ ->
      Preload_ambiguous
        (Printf.sprintf "ambiguous binding: %s"
           (preload_label index preload_tool))
  | [ (_, name, namespace) ]
    when name = preload_name && namespace = preload_namespace ->
      Preload_run
  | _ -> Preload_skip

(* ---- globals.rs: tools / ALL_TOOLS materialization ---- *)

type enabled_tool = {
  global_name : string;
  namespace : string option;
  name : string;
  description : string;
  signature : string option;
  namespace_instructions : string option;
}

(* tools: plain object with Object.prototype, one function
   property per enabled tool keyed by global_name, in catalog
   order. Duplicate global names collapse to the last
   function (Object::with_prototype_and_properties). *)
let tools_object_keys tools =
  List.fold_left
    (fun acc tool ->
      if List.mem tool.global_name acc then acc else acc @ [ tool.global_name ])
    [] tools

(* ALL_TOOLS description assembly: when both namespace and
   namespace instructions exist, the declaration suffix is
   split off the description, "\n\n" ^ guidance is inserted
   before it; otherwise the description is verbatim. The
   signature key is present only when a signature exists. *)
let all_tools_description ~split_declaration tool =
  match (tool.namespace, tool.namespace_instructions) with
  | Some _, Some guidance ->
      let text, declaration =
        split_declaration tool.description tool.signature
      in
      text ^ "\n\n" ^ guidance ^ declaration
  | _ -> tool.description

let all_tools_item ~split_declaration tool =
  let fields =
    [
      ("name", Json.String tool.global_name);
      ("description", Json.String (all_tools_description ~split_declaration tool));
    ]
  in
  let fields =
    match tool.signature with
    | Some signature -> fields @ [ ("signature", Json.String signature) ]
    | None -> fields
  in
  Json.Object fields

let all_tools_value ~split_declaration tools =
  Json.Array (List.map (all_tools_item ~split_declaration) tools)

(* ---- timers.rs ---- *)

(* normalize_delay_ms: non-finite or <= 0 collapses to 0;
   otherwise truncate toward zero, saturating at u64::MAX.
   Note there is no 1ms floor and no 2^31-1 clamp (unlike
   browsers/Node). *)
let normalize_delay_ms delay =
  if (not (Float.is_finite delay)) || delay <= 0. then 0L
  else if delay >= 18446744073709551616.0 (* 2^64 *) then Int64.minus_one
  else Int64.of_float (Float.trunc delay)

(* clearTimeout id parsing: no argument / null / undefined is
   a silent no-op; a non-numeric argument is a TypeError;
   non-finite or <= 0 is a silent no-op; otherwise truncate
   and saturate. *)
type timeout_id_arg =
  | Timeout_arg_missing
  | Timeout_arg_null_or_undefined
  | Timeout_arg_non_numeric
  | Timeout_arg_number of float

let timeout_id_from_arg = function
  | Timeout_arg_missing | Timeout_arg_null_or_undefined -> Ok None
  | Timeout_arg_non_numeric ->
      Error "clearTimeout expects a numeric timeout id"
  | Timeout_arg_number value ->
      if (not (Float.is_finite value)) || value <= 0. then Ok None
      else if value >= 18446744073709551616.0 then Ok (Some Int64.minus_one)
      else Ok (Some (Int64.of_float (Float.trunc value)))

let set_timeout_callback_error = "setTimeout expects a function callback"

type timer_state = {
  mutable next_timeout_id : int64;
  mutable pending : int64 list;
  mutable exit_requested : bool;
}

let create_timer_state () =
  { next_timeout_id = 1L; pending = []; exit_requested = false }

(* schedule_timeout: callback type is checked before the delay
   is converted (delay conversion may run user JS via
   valueOf, which may call exit()); after conversion, an
   exit request makes setTimeout return undefined and
   schedule nothing. Ids are monotonic u64, saturating. *)
let schedule_timeout state ~callback_is_function ~delay_ms =
  if not callback_is_function then Error set_timeout_callback_error
  else if state.exit_requested then Ok None
  else begin
    let id = state.next_timeout_id in
    state.next_timeout_id <-
      (if id = Int64.minus_one then id else Int64.succ id);
    ignore (normalize_delay_ms delay_ms);
    state.pending <- state.pending @ [ id ];
    Ok (Some id)
  end

(* clear_timeout: after exit() the pending table is left
   untouched (the isolate is being torn down anyway). *)
let clear_timeout state id =
  if not state.exit_requested then
    state.pending <- List.filter (fun pending -> pending <> id) state.pending

(* invoke_timeout_callback: the entry is removed before the
   callback runs, so a callback clearing its own id is a
   no-op and re-entrant firing cannot double-invoke. Unknown
   or already-cleared ids are silent no-ops. The receiver is
   undefined. *)
let take_timeout_callback state id =
  if List.mem id state.pending then begin
    state.pending <- List.filter (fun pending -> pending <> id) state.pending;
    true
  end
  else false

(* ---- module_loader.rs ---- *)

let exec_module_resource_name = "exec_main.mjs"
let unsupported_import_error specifier =
  Printf.sprintf "Unsupported import in exec: %s" specifier

let dynamic_import_rejection = "unsupported import in exec"
let instantiate_module_error = "failed to instantiate module"
let evaluate_module_error = "failed to evaluate module"
let read_exec_promise_error = "failed to read exec promise"
let allocate_exec_source_error = "failed to allocate exec source"

(* Static imports always throw at instantiation; dynamic
   import() always rejects. There is no module resolution at
   all: no node:, no relative paths, no data: URLs. *)
type import_kind = Static_import | Dynamic_import

let import_outcome kind specifier =
  match kind with
  | Static_import -> Error (unsupported_import_error specifier)
  | Dynamic_import -> Error dynamic_import_rejection

type promise_state = Promise_pending | Promise_fulfilled | Promise_rejected of string

type completion_state = Completed of string option | Still_pending

(* completion_state: exit() wins over a pending module
   promise (termination during a microtask can leave it
   pending forever; it is never pumped again). A fulfilled
   or absent promise is success; rejection carries the
   error text. *)
let completion_state ~exit_requested promise =
  if exit_requested then Completed None
  else
    match promise with
    | None -> Completed None
    | Some Promise_pending -> Still_pending
    | Some Promise_fulfilled -> Completed None
    | Some (Promise_rejected error) -> Completed (Some error)

(* resolve_tool_response: unknown id is an error naming the
   id; Ok results resolve with the JSON value (MCP results
   additionally get the private marker), Err rejects with a
   plain string, not an Error object. *)
let unknown_tool_call_error id = Printf.sprintf "unknown tool call `%s`" id
let serialize_tool_response_error = "failed to serialize tool response"
let allocate_tool_error_error = "failed to allocate tool error"

(* ---- callbacks.rs: tool bridge ---- *)

let invalid_tool_callback_data_error = "invalid tool callback data"
let tool_callback_out_of_range_error = "tool callback data is out of range"
let create_tool_promise_error = "failed to create tool promise"

(* Tool call ids are "tool-<n>" with a per-cell counter
   starting at 0, saturating. *)
let tool_call_id counter = Printf.sprintf "tool-%d" counter

(* Argument handling: zero arguments means input=None (not
   JSON null); one argument is JSON-serialized (undefined
   also becomes None); extra arguments are ignored. Input
   serialization runs user getters/toJSON, which may call
   exit(): after serialization an exit request silently
   drops the call and returns undefined (no promise). *)
type tool_call_dispatch =
  | Dispatch_tool_call of { id : string; input : Json.t option }
  | Dispatch_dropped_after_exit
  | Dispatch_type_error of string

let dispatch_tool_call ~counter ~exit_requested_after_serialize ~tool_index
    ~enabled_count ~input =
  (* Upstream order (callbacks.rs tool_callback): the
     exit_requested bare return fires before the
     enabled_tools lookup, so an exit during input
     serialization drops the call silently even when
     tool_index is out of range. *)
  if exit_requested_after_serialize then Dispatch_dropped_after_exit
  else if tool_index < 0 || tool_index >= enabled_count then
    Dispatch_type_error tool_callback_out_of_range_error
  else Dispatch_tool_call { id = tool_call_id counter; input }

(* ---- callbacks.rs: output helpers ---- *)

type output_item =
  | Input_text of string
  | Input_image of { image_url : string; detail : string option }
  | Input_audio of string

(* emit_output_item drops output after exit() and ignores
   channel closure. *)
let emit_output ~exit_requested item =
  if exit_requested then None else Some item

let notify_empty_error = "notify expects non-empty text"

(* notify: text is serialized like text(), then must be
   non-empty after trim; the *untrimmed* text is sent. *)
let notify_text serialized =
  let trimmed =
    let len = String.length serialized in
    let start = ref 0 in
    while
      !start < len
      && (match serialized.[!start] with ' ' | '\t' | '\n' | '\r' -> true | _ -> false)
    do
      incr start
    done;
    let stop = ref len in
    while
      !stop > !start
      && (match serialized.[!stop - 1] with
          | ' ' | '\t' | '\n' | '\r' -> true
          | _ -> false)
    do
      decr stop
    done;
    String.sub serialized !start (!stop - !start)
  in
  if trimmed = "" then Error notify_empty_error else Ok serialized

let store_key_error = "store key must be a string"
let load_key_error = "load key must be a string"

let store_unserializable_error key =
  Printf.sprintf
    "Unable to store %S. Only plain serializable objects can be stored." key

let load_stored_value_error = "failed to load stored value"

(* store/load: keys go through ToString (so store(1, v) and
   load("1") alias); values must JSON-serialize to a defined
   value. Writes land in both the live map and the writes
   journal (persisted at cell end); after exit() the write
   is silently dropped. load of a missing key is undefined;
   load returns a fresh JSON round-trip copy each time. *)
type store_state = {
  mutable values : (string * Json.t) list;
  mutable writes : (string * Json.t) list;
}

let create_store_state () = { values = []; writes = [] }

let store_value state ~exit_requested ~key value =
  match value with
  | None -> Error (store_unserializable_error key)
  | Some value ->
      if not exit_requested then begin
        state.values <-
          (key, value) :: List.filter (fun (k, _) -> k <> key) state.values;
        state.writes <-
          (key, value) :: List.filter (fun (k, _) -> k <> key) state.writes
      end;
      Ok ()

let load_value state key = List.assoc_opt key state.values

(* yield_control / exit: yield emits YieldRequested unless
   exiting; exit sets the flag then terminates execution
   (uncatchable). Both return undefined. *)
type control_event = Yield_requested | Exit_requested

let yield_control ~exit_requested =
  if exit_requested then None else Some Yield_requested

(* ---- value.rs: serialization ---- *)

(* serialize_output_text: primitives (undefined, null,
   boolean, number, bigint, string) use ToString; everything
   else JSON.stringify; if stringify yields undefined
   (functions, symbols) fall back to ToString; if stringify
   throws (cycles, BigInt in object, throwing toJSON) the
   exception propagates as a TypeError with its error text. *)
type js_value_kind =
  | Js_undefined
  | Js_null
  | Js_boolean of bool
  | Js_number of float
  | Js_bigint of string
  | Js_string of string
  | Js_object of Json.t
  | Js_function
  | Js_symbol of string

let js_number_to_string value =
  if Float.is_nan value then "NaN"
  else if value = Float.infinity then "Infinity"
  else if value = Float.neg_infinity then "-Infinity"
  else if value = 0. then "0"
  else if Float.is_integer value && Float.abs value < 1e21 then
    Printf.sprintf "%.0f" value
  else
    let text = Printf.sprintf "%.15g" value in
    text

let serialize_output_text = function
  | Js_undefined -> Ok "undefined"
  | Js_null -> Ok "null"
  | Js_boolean true -> Ok "true"
  | Js_boolean false -> Ok "false"
  | Js_number value -> Ok (js_number_to_string value)
  | Js_bigint digits -> Ok digits
  | Js_string text -> Ok text
  | Js_object json -> Ok (Json.to_string json)
  | Js_function -> Ok "function () { [native code] }"
  | Js_symbol description -> Ok (Printf.sprintf "Symbol(%s)" description)

(* v8_value_to_json guards: terminating execution is an error
   before any re-entry; undefined maps to None; reserved
   serde_json private keys are rejected by substring scan of
   the compact serialization (object/comma prefix + colon
   distinguishes keys from string contents). *)
let reserved_json_keys =
  [
    "{\"$serde_json::private::RawValue\":";
    ",\"$serde_json::private::RawValue\":";
    "{\"$serde_json::private::Number\":";
    ",\"$serde_json::private::Number\":";
  ]

let reserved_key_error =
  "failed to serialize JavaScript value: reserved JSON object key"

let contains_substring haystack needle =
  let hlen = String.length haystack in
  let nlen = String.length needle in
  let rec go i =
    if i + nlen > hlen then false
    else if String.sub haystack i nlen = needle then true
    else go (i + 1)
  in
  nlen = 0 || go 0

let check_serialized_json serialized =
  if List.exists (contains_substring serialized) reserved_json_keys then
    Error reserved_key_error
  else Ok serialized

let serialize_value_error detail =
  Printf.sprintf "failed to serialize JavaScript value: %s" detail

(* value_to_error_text: an object with a string [stack]
   property reports the stack; after exit() the empty string
   is returned (successful exit, prior stores preserved) and
   user toString is never entered; otherwise ToString. *)
let error_text ~exit_requested ~stack ~to_string =
  match stack with
  | Some stack -> stack
  | None -> if exit_requested then "" else to_string

(* throw_type_error preserves uncatchable termination: while
   terminating it throws nothing. *)
let should_throw_type_error ~execution_terminating = not execution_terminating

(* ---- value.rs: image/audio/content normalization ---- *)

let content_expects_error = "content expects one MCP ContentBlock"
let content_encrypted_error = "content cannot emit encrypted MCP text"

let image_expects_error =
  "image expects a non-empty image URL string, an object with image_url and \
   optional detail, or a raw MCP image block"

let audio_expects_error =
  "audio expects a non-empty audio URL string, an object with audio_url, or \
   a raw MCP audio block"

let remote_image_url_error =
  "Tool call failed: remote image URLs are not supported in tool outputs. \
   Pass a base64 data URI instead"

let invalid_image_url_error =
  "Tool call failed: invalid image output. Pass a base64 data URI instead"

let invalid_audio_url_error =
  "Tool call failed: invalid audio output. Pass a base64 data URI instead"

let image_detail_type_error = "image detail must be a string when provided"
let image_detail_value_error =
  "image detail must be one of: auto, low, high, original"

let default_image_detail = "high"
let image_details = [ "auto"; "low"; "high"; "original" ]

let lower_ascii text =
  String.map
    (fun c ->
      if c >= 'A' && c <= 'Z' then Char.chr (Char.code c + 32) else c)
    text

let split_scheme url =
  match String.index_opt url ':' with
  | None -> None
  | Some index -> Some (String.sub url 0 index)

(* image(): string URL, {image_url, detail?} object, or raw
   MCP image block. Empty URL is the expects-error; http(s)
   is the remote error; any other non-data scheme (or no
   scheme) is the invalid error. Explicit detail (second
   argument wins over object detail; object detail wins over
   MCP block detail) is lowercased then validated. *)
let normalize_image_url ~explicit_detail ~mcp_detail url =
  if url = "" then Error image_expects_error
  else
    match split_scheme url with
    | None -> Error invalid_image_url_error
    | Some scheme ->
        let scheme = lower_ascii scheme in
        if scheme = "http" || scheme = "https" then
          Error remote_image_url_error
        else if scheme <> "data" then Error invalid_image_url_error
        else
          match explicit_detail with
          | Some detail ->
              let detail = lower_ascii detail in
              if List.mem detail image_details then
                Ok (Input_image { image_url = url; detail = Some detail })
              else Error image_detail_value_error
          | None ->
              let detail =
                match mcp_detail with
                | Some detail -> detail
                | None -> default_image_detail
              in
              Ok (Input_image { image_url = url; detail = Some detail })

(* audio(): same shape, but only data: is accepted (http is
   the generic invalid error, no remote variant). *)
let normalize_audio_url url =
  if url = "" then Error audio_expects_error
  else
    match split_scheme url with
    | Some scheme when lower_ascii scheme = "data" -> Ok (Input_audio url)
    | _ -> Error invalid_audio_url_error

(* Tiny WAV clips (< 25 ms by actual bytes present) are
   replaced with a text omission note. *)
let audio_too_short_text =
  "Audio output omitted because the clip is shorter than 25 ms; use a \
   longer clip."

let audio_item_of_url ~wav_duration_seconds url =
  match wav_duration_seconds with
  | Some duration when duration < 0.025 -> Input_text audio_too_short_text
  | _ -> Input_audio url

(* MCP media block validation (parse_mcp_media_block): type
   must match exactly, data must be a non-empty string,
   mime_type is an alias only when mimeType is absent, and
   an empty/non-string mimeType is treated as absent. *)
let mcp_block_type_error expected actual =
  Printf.sprintf "%s only accepts MCP %s blocks, got \"%s\"" expected expected
    actual

let mcp_block_data_error expected =
  Printf.sprintf "%s expected MCP %s data" expected expected

let normalize_mcp_media_block ~expected block =
  match Json.member "type" block with
  | Some (Json.String actual) ->
      if actual <> expected then Error (mcp_block_type_error expected actual)
      else begin
        match Json.member "data" block with
        | Some (Json.String data) when data <> "" -> (
            match block with
            | Json.Object fields ->
                let fields =
                  match (List.assoc_opt "mimeType" fields, List.assoc_opt "mime_type" fields) with
                  | None, Some alias -> fields @ [ ("mimeType", alias) ]
                  | _ -> fields
                in
                let fields =
                  List.filter (fun (key, _) -> key <> "mime_type") fields
                in
                let fields =
                  match List.assoc_opt "mimeType" fields with
                  | Some (Json.String mime) when mime <> "" -> fields
                  | Some _ ->
                      List.filter (fun (key, _) -> key <> "mimeType") fields
                  | None -> fields
                in
                Ok (Json.Object fields)
            | _ -> Error (mcp_block_data_error expected))
        | _ -> Error (mcp_block_data_error expected)
      end
  | _ ->
      Error
        (if expected = "image" then image_expects_error else audio_expects_error)

(* generatedImage(): object with optional string output_hint;
   the image item is emitted first, then the hint as a text
   item, both dropped after exit(). *)
let generated_image_object_error =
  "generatedImage expects an image generation result object"

let generated_image_hint_error =
  "generatedImage output_hint must be a string when provided"

let generated_image_hint_read_error =
  "failed to read generatedImage output_hint"

(* ---- mcp_result.rs: fallback omission ---- *)

let mcp_result_marker_name = "codex.mcp_result"

(* can_omit_fallback is checked before serialization (a
   toJSON hook could delete itself): the value must carry
   the private marker and no object on its prototype chain
   may be a proxy or own a toJSON property; a null prototype
   ends the walk successfully. *)
type proto_node = { is_proxy : bool; owns_to_json : bool }

let can_omit_fallback ~marked chain =
  if not marked then false
  else
    let rec walk = function
      | [] -> true (* reached null prototype *)
      | node :: rest ->
          if node.is_proxy || node.owns_to_json then false else walk rest
    in
    walk chain

(* without_fallback: on the single serialized envelope,
   drop [content] only when isError is absent or false,
   structuredContent is present and non-null, content is
   exactly one block with exactly {type:"text", text}, and
   the text parses as JSON equivalent to structuredContent.
   Field order/spelling of the rest is preserved (raw
   values); here the parsed form keeps insertion order. *)
let rec json_equivalent left right =
  match (left, right) with
  | Json.Object a, Json.Object b ->
      List.length a = List.length b
      && List.for_all
           (fun (key, value) ->
             match List.assoc_opt key b with
             | Some other -> json_equivalent value other
             | None -> false)
           a
  | Json.Array a, Json.Array b ->
      List.length a = List.length b && List.for_all2 json_equivalent a b
  | (Json.Int _ | Json.Float _ | Json.Raw_number _),
    (Json.Int _ | Json.Float _ | Json.Raw_number _) ->
      Json.number_equal left right
  | _ -> left = right

let without_fallback serialized =
  match Json.of_string serialized with
  | Error _ -> None
  | Ok (Json.Object fields) -> (
      let is_error_ok =
        match List.assoc_opt "isError" fields with
        | None -> true
        | Some (Json.Bool false) -> true
        | Some _ -> false
      in
      match (is_error_ok, List.assoc_opt "structuredContent" fields) with
      | true, Some structured when structured <> Json.Null -> (
          match List.assoc_opt "content" fields with
          | Some (Json.Array [ Json.Object block ])
            when List.length block = 2
                 && List.assoc_opt "type" block = Some (Json.String "text") -> (
              match List.assoc_opt "text" block with
              | Some (Json.String text) -> (
                  match Json.of_string text with
                  | Ok fallback when json_equivalent structured fallback ->
                      let kept =
                        List.filter (fun (key, _) -> key <> "content") fields
                      in
                      Some (Json.to_string (Json.Object kept))
                  | _ -> None)
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | Ok _ -> None

(* text() consults the marker: serialize once, then omit the
   fallback only when can_omit_fallback held beforehand. *)
let text_of_mcp_result ~can_omit serialized =
  if can_omit then
    match without_fallback serialized with
    | Some text -> text
    | None -> serialized
  else serialized

(* ---- settled.js / content.js helper semantics ---- *)

(* as_settled: Map inputs keep their keys as index, other
   iterables use 0-based position; each input is observed
   once; settlements queue in settle order and are yielded
   in batches; closing the generator drops later settlements;
   an iterator throw during setup closes and rethrows. *)
type settled_result =
  | Settled_fulfilled of { index : string; value : Json.t }
  | Settled_rejected of { index : string; reason : string }

let settled_index ~keyed ~position ~key =
  if keyed then key else string_of_int position

let stream_settled_callback_error = "stream_settled requires a callback"

(* content.js wrapper: strings are never iterated (a string
   is one block candidate, rejected by the host); any other
   value with a callable Symbol.iterator is iterated and
   each block emitted in order, reusing the getter's method
   with its original receiver; iterator close runs if the
   host rejects a block. Non-iterables pass through. *)
type content_dispatch = Content_single | Content_iterate

let content_dispatch ~is_string ~has_iterator =
  if (not is_string) && has_iterator then Content_iterate else Content_single

(* ---- event_channel.rs ---- *)

let bounded_event_capacity = 4
let legacy_event_capacity = -1 (* unbounded *)

(* Client truncation mode uses an unbounded (legacy) channel;
   server mode is bounded at 4 so raw payload backlog ahead
   of the bounded collector stays small. Bounded sends run
   only on the V8 thread (blocking_send), preserving order
   without making sync helpers return promises. *)
type truncation_mode = Truncation_client | Truncation_server

let event_channel_capacity = function
  | Truncation_client -> legacy_event_capacity
  | Truncation_server -> bounded_event_capacity

(* ---- output_collection.rs: bounded retention ---- *)

let max_output_bytes = 1024 * 1024
let max_image_bytes = 8 * 1024 * 1024
let max_audio_bytes = 62 * 1024 * 1024
let max_output_items = 32 * 1024
let text_block_bytes = 4096

type output_omission = {
  omitted_text_bytes : int;
  omitted_text_items : int;
  omitted_image_items : int;
  omitted_audio_items : int;
}

let empty_omission =
  {
    omitted_text_bytes = 0;
    omitted_text_items = 0;
    omitted_image_items = 0;
    omitted_audio_items = 0;
  }

let add_omission a b =
  {
    omitted_text_bytes = a.omitted_text_bytes + b.omitted_text_bytes;
    omitted_text_items = a.omitted_text_items + b.omitted_text_items;
    omitted_image_items = a.omitted_image_items + b.omitted_image_items;
    omitted_audio_items = a.omitted_audio_items + b.omitted_audio_items;
  }

(* Media admission: whole images/audio admitted in source
   order against independent byte allowances (URL length);
   text always admitted here (rolling allowance elsewhere).
   A rejected item counts one omission of its kind and
   consumes nothing, so later smaller media can still fit. *)
type media_budget = { mutable image_bytes : int; mutable audio_bytes : int }

let create_media_budget () = { image_bytes = 0; audio_bytes = 0 }

let admit_media budget item =
  match item with
  | Input_text _ -> Ok ()
  | Input_image { image_url; _ } ->
      let len = String.length image_url in
      if budget.image_bytes + len > max_image_bytes then
        Error { empty_omission with omitted_image_items = 1 }
      else begin
        budget.image_bytes <- budget.image_bytes + len;
        Ok ()
      end
  | Input_audio audio_url ->
      let len = String.length audio_url in
      if budget.audio_bytes + len > max_audio_bytes then
        Error { empty_omission with omitted_audio_items = 1 }
      else begin
        budget.audio_bytes <- budget.audio_bytes + len;
        Ok ()
      end

(* UTF-8 boundary helpers mirroring str::ceil_char_boundary /
   floor_char_boundary used by partial-text eviction. *)
let is_continuation_byte s i =
  i < String.length s && Char.code s.[i] land 0xC0 = 0x80

let ceil_char_boundary s index =
  let len = String.length s in
  let index = max 0 (min index len) in
  let rec go i = if i < len && is_continuation_byte s i then go (i + 1) else i in
  go index

let floor_char_boundary s index =
  let len = String.length s in
  let index = max 0 (min index len) in
  let rec go i =
    if i > 0 && i < len && is_continuation_byte s i then go (i - 1) else i
  in
  go index

(* text_suffix: evict [bytes_to_evict] from the tail after a
   retained prefix, rounding the cut up to a char boundary;
   an empty surviving suffix collapses to a gap counting the
   whole item, otherwise the suffix is stored in 4096-byte
   floor-boundary blocks. *)
type retained_text =
  | Retained_gap of output_omission
  | Retained_suffix of {
      blocks : string list;
      bytes : int;
      omitted : int;
      continues_prefix : bool;
    }

let text_suffix ~prefix_len ~bytes_to_evict text =
  let tail = String.sub text prefix_len (String.length text - prefix_len) in
  let omitted = ceil_char_boundary tail (min bytes_to_evict (String.length tail)) in
  let suffix = String.sub tail omitted (String.length tail - omitted) in
  if suffix = "" then
    Retained_gap
      {
        empty_omission with
        omitted_text_bytes = omitted;
        omitted_text_items = 1;
      }
  else begin
    let rec blocks acc rest =
      if rest = "" then List.rev acc
      else
        let end_index =
          floor_char_boundary rest (min (String.length rest) text_block_bytes)
        in
        let end_index = if end_index = 0 then String.length rest else end_index in
        blocks
          (String.sub rest 0 end_index :: acc)
          (String.sub rest end_index (String.length rest - end_index))
    in
    Retained_suffix
      {
        blocks = blocks [] suffix;
        bytes = String.length suffix;
        omitted;
        continues_prefix = prefix_len > 0;
      }
  end

(* Item-count pressure: logical items are capped at 32768
   independently of payload bytes. *)
let item_pressure_exceeded item_count = item_count > max_output_items
