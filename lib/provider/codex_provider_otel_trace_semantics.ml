(* Completeness deepening round 3 (2026-12-24): OTel trace
   context + tool-result shallow surface, semantic 1:1 at
   baseline 52baeae.

   Registry recheck (see COVERAGE.md): the 3,102 figure does not
   reproduce; production census is 3,103 (indent<=4) / 3,107
   (any indent), missing 0 under both.  This module deepens the
   next shallow cluster the generic naming-contract engine only
   pinned: otel/src/trace_context.rs in full (SpanLink capture /
   verified callback parent wire checks, W3C traceparent and
   tracestate parse/validate/merge, configured tracestate
   install, header injection replace/remove rules, env parent
   load-once with its log decisions, parent installation),
   otel/src/tool_result.rs (result sequence, telemetry preview
   byte truncation at a char boundary, the common/log/trace
   field split of codex.tool_result), otel/src/
   additional_context.rs (selection / key-source mapping and
   the event field set), otel/src/config.rs
   validate_span_attributes, otel/src/metrics/tags.rs into_tags
   delegation, and otel/src/auth_storage/originator.rs
   from_client_name / current / sync_scope scoping.

   The OpenTelemetry SDK propagator and TraceState grammar are
   transcribed as decision logic: traceparent version/id/flags
   validation (version ff rejected, zero ids rejected, version
   00 exactly four fields, later versions may carry extra
   fields), tracestate member key/value grammar, the 32-member
   cap, duplicate-key rejection, insert-at-front upsert, and
   header rendering.  Span identity itself is a typed record;
   effectful span parenting is returned as the decision the
   wiring layer applies.  Copy complete first; literals and
   error wording verbatim.  Embedded constants live only in
   this code. *)

module J = Codex_json

(* ---------- small helpers (copy-style) ---------- *)

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with suffix s =
  let ls = String.length suffix and n = String.length s in
  n >= ls && String.sub s (n - ls) ls = suffix

let trim_ows s =
  let n = String.length s in
  let rec first i =
    if i < n && (s.[i] = ' ' || s.[i] = '\t') then first (i + 1) else i
  in
  let rec last i =
    if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t') then last (i - 1)
    else i
  in
  let a = first 0 and b = last n in
  if b <= a then "" else String.sub s a (b - a)

let is_lower_hex c =
  (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')

let all_chars pred s =
  let rec go i = i >= String.length s || (pred s.[i] && go (i + 1)) in
  go 0

let hex_value s =
  let v = ref 0 in
  String.iter
    (fun c ->
      let d =
        if c >= '0' && c <= '9' then Char.code c - Char.code '0'
        else Char.code c - Char.code 'a' + 10
      in
      v := (!v * 16) + d)
    s;
  !v

let sort_assoc pairs =
  List.sort (fun (a, _) (b, _) -> String.compare a b) pairs

(* ---------- span context ---------- *)

type trace_state = (string * string) list

type span_context = {
  trace_id : string;
  span_id : string;
  trace_flags : int;
  is_remote : bool;
  trace_state : trace_state;
}

let invalid_span_context =
  {
    trace_id = "00000000000000000000000000000000";
    span_id = "0000000000000000";
    trace_flags = 0;
    is_remote = false;
    trace_state = [];
  }

(* SpanContext::is_valid: both ids non-zero. *)
let span_context_is_valid ctx =
  ctx.trace_id <> invalid_span_context.trace_id
  && ctx.span_id <> invalid_span_context.span_id

let sampled ctx = ctx.trace_flags land 1 = 1

(* ---------- tracestate grammar (W3C / SDK TraceState) ---------- *)

let tracestate_max_members = 32

let is_lcalpha c = c >= 'a' && c <= 'z'
let is_digit c = c >= '0' && c <= '9'

let is_tracestate_key_char c =
  is_lcalpha c || is_digit c || c = '_' || c = '-' || c = '*' || c = '/'

(* key = lcalpha 0*255(keychar)
       / (lcalpha / DIGIT) 0*240(keychar) "@" lcalpha 0*13(keychar) *)
let tracestate_key_valid key =
  let n = String.length key in
  if n = 0 then false
  else
    match String.index_opt key '@' with
    | None ->
        n <= 256 && is_lcalpha key.[0]
        && all_chars is_tracestate_key_char key
    | Some at ->
        let tenant = String.sub key 0 at in
        let system = String.sub key (at + 1) (n - at - 1) in
        String.length tenant >= 1
        && String.length tenant <= 241
        && (is_lcalpha tenant.[0] || is_digit tenant.[0])
        && all_chars is_tracestate_key_char tenant
        && String.length system >= 1
        && String.length system <= 14
        && is_lcalpha system.[0]
        && all_chars is_tracestate_key_char system

(* value = 0*255(chr) nblk-chr; chr = %x20-2B / %x2D-3C /
   %x3E-7E, nblk-chr excludes the leading space.  Empty values
   are rejected by the SDK list grammar. *)
let is_tracestate_value_char c =
  let code = Char.code c in
  (code >= 0x20 && code <= 0x2b)
  || (code >= 0x2d && code <= 0x3c)
  || (code >= 0x3e && code <= 0x7e)

let tracestate_value_valid value =
  let n = String.length value in
  n >= 1 && n <= 256
  && all_chars is_tracestate_value_char value
  && value.[n - 1] <> ' '

let tracestate_header state =
  String.concat "," (List.map (fun (k, v) -> k ^ "=" ^ v) state)

(* TraceState::from_str: comma-separated key=value members with
   optional whitespace around members; duplicate keys, more
   than 32 members, or any malformed member reject the whole
   header. *)
let parse_tracestate header =
  if trim_ows header = "" then Some []
  else
    let members = String.split_on_char ',' header in
    if List.length members > tracestate_max_members then None
    else
      let rec go seen acc = function
        | [] -> Some (List.rev acc)
        | member :: rest -> (
            let member = trim_ows member in
            match String.index_opt member '=' with
            | None -> None
            | Some eq ->
                let key = String.sub member 0 eq in
                let value =
                  String.sub member (eq + 1)
                    (String.length member - eq - 1)
                in
                if
                  (not (tracestate_key_valid key))
                  || (not (tracestate_value_valid value))
                  || List.mem key seen
                then None
                else go (key :: seen) ((key, value) :: acc) rest)
      in
      go [] [] members

(* TraceState::from_key_value over an ordered member list. *)
let tracestate_from_key_value pairs =
  if List.length pairs > tracestate_max_members then
    Error "tracestate has more than 32 members"
  else
    let rec go seen = function
      | [] -> Ok pairs
      | (key, value) :: rest ->
          if not (tracestate_key_valid key) then
            Error ("invalid tracestate key: " ^ key)
          else if not (tracestate_value_valid value) then
            Error ("invalid tracestate value for key: " ^ key)
          else if List.mem key seen then
            Error ("duplicate tracestate key: " ^ key)
          else go (key :: seen) rest
    in
    go [] pairs

(* TraceState::insert: the member moves to the front; a new
   member beyond the 32 cap and malformed key/value are
   errors (the merge loop upstream breaks on them). *)
let tracestate_insert state key value =
  if not (tracestate_key_valid key) then
    Error ("invalid tracestate key: " ^ key)
  else if not (tracestate_value_valid value) then
    Error ("invalid tracestate value for key: " ^ key)
  else if
    (not (List.mem_assoc key state))
    && List.length state >= tracestate_max_members
  then Error "tracestate has more than 32 members"
  else
    Ok ((key, value) :: List.remove_assoc key state)

let tracestate_get state key = List.assoc_opt key state

(* ---------- traceparent ---------- *)

type parsed_traceparent = {
  version : string;
  parent : span_context;
  extra_fields : string list;
}

(* TraceContextPropagator extraction grammar: lowercase hex
   fields; version "ff" invalid; zero trace/span ids invalid;
   version "00" carries exactly four fields, later versions
   may append fields. *)
let parse_traceparent traceparent =
  match String.split_on_char '-' traceparent with
  | version :: trace_id :: span_id :: flags :: extra ->
      if
        String.length version <> 2
        || (not (all_chars is_lower_hex version))
        || version = "ff"
        || String.length trace_id <> 32
        || (not (all_chars is_lower_hex trace_id))
        || trace_id = invalid_span_context.trace_id
        || String.length span_id <> 16
        || (not (all_chars is_lower_hex span_id))
        || span_id = invalid_span_context.span_id
        || String.length flags <> 2
        || not (all_chars is_lower_hex flags)
        || (version = "00" && extra <> [])
      then None
      else
        Some
          {
            version;
            parent =
              {
                trace_id;
                span_id;
                trace_flags = hex_value flags;
                is_remote = true;
                trace_state = [];
              };
            extra_fields = extra;
          }
  | _ -> None

let format_traceparent ctx =
  Printf.sprintf "00-%s-%s-%02x" ctx.trace_id ctx.span_id
    (ctx.trace_flags land 0xff)

(* context_from_trace_headers: traceparent is required;
   extraction starts from an empty context so invalid headers
   never fall back to an unrelated active span; an invalid
   tracestate is dropped, the parent still stands. *)
let context_from_trace_headers ~traceparent ~tracestate =
  match traceparent with
  | None -> None
  | Some traceparent -> (
      match parse_traceparent traceparent with
      | None -> None
      | Some parsed ->
          let state =
            match tracestate with
            | None -> []
            | Some header -> (
                match parse_tracestate header with
                | Some state -> state
                | None -> [])
          in
          let parent = { parsed.parent with trace_state = state } in
          if span_context_is_valid parent then Some parent else None)

type w3c_trace_context = {
  traceparent : string option;
  tracestate : string option;
}

let context_from_w3c_trace_context trace =
  context_from_trace_headers ~traceparent:trace.traceparent
    ~tracestate:trace.tracestate

(* ---------- configured tracestate ---------- *)

type configured_entries = (string * (string * string) list) list

let is_configured_tracestate_field_key field_key =
  field_key <> ""
  && all_chars
       (fun c ->
         c >= '!' && c <= '~' && c <> ':' && c <> ';' && c <> ','
         && c <> '=')
       field_key

let is_tracestate_member_value_byte c =
  c >= ' ' && c <= '~' && c <> ',' && c <> '='

let is_configured_tracestate_field_value value =
  all_chars
    (fun c -> is_tracestate_member_value_byte c && c <> ';')
    value

let is_header_safe_tracestate_member_value value =
  value = ""
  || (all_chars is_tracestate_member_value_byte value
     && value.[String.length value - 1] <> ' ')

(* encode_tracestate_member_fields: fields are BTreeMap-ordered
   (sorted by field key) and joined "key:value;...". *)
let encode_tracestate_member_fields member_key fields =
  let fields = sort_assoc fields in
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (field_key, value) :: rest ->
        if not (is_configured_tracestate_field_key field_key) then
          Error
            ("invalid configured tracestate field key " ^ member_key
           ^ "." ^ field_key)
        else if not (is_configured_tracestate_field_value value) then
          Error
            ("invalid configured tracestate value for " ^ member_key
           ^ "." ^ field_key)
        else go ((field_key ^ ":" ^ value) :: acc) rest
  in
  match go [] fields with
  | Error _ as e -> e
  | Ok encoded ->
      let value = String.concat ";" encoded in
      if not (is_header_safe_tracestate_member_value value) then
        Error ("invalid configured tracestate value for " ^ member_key)
      else Ok (member_key, value)

(* validate_tracestate_entries: encode every member first (in
   BTreeMap member order), then SDK list validation wrapped as
   "invalid configured tracestate: {err}".  A member with no
   fields encodes to an empty value, which the SDK grammar
   rejects. *)
let validate_tracestate_entries entries =
  let entries =
    List.sort (fun (a, _) (b, _) -> String.compare a b) entries
  in
  let rec encode acc = function
    | [] -> Ok (List.rev acc)
    | (key, fields) :: rest -> (
        match encode_tracestate_member_fields key fields with
        | Error _ as e -> e
        | Ok pair -> encode (pair :: acc) rest)
  in
  match encode [] entries with
  | Error _ as e -> e
  | Ok pairs -> (
      match tracestate_from_key_value pairs with
      | Ok _ -> Ok ()
      | Error err -> Error ("invalid configured tracestate: " ^ err))

let validate_tracestate_member member_key fields =
  match encode_tracestate_member_fields member_key fields with
  | Error _ as e -> e
  | Ok pair -> (
      match tracestate_from_key_value [ pair ] with
      | Ok _ -> Ok ()
      | Error err -> Error ("invalid configured tracestate: " ^ err))

(* Process-global configured entries beside the tracer
   provider; set validates before replacing, so a rejected
   install leaves the previous entries untouched. *)
let configured_tracestate_entries : configured_entries ref = ref []

let set_tracestate_entries entries =
  match validate_tracestate_entries entries with
  | Error _ as e -> e
  | Ok () ->
      configured_tracestate_entries :=
        List.sort (fun (a, _) (b, _) -> String.compare a b) entries;
      Ok ()

let get_tracestate_entries () = !configured_tracestate_entries

(* merge_tracestate_member_fields: existing fields keep their
   positions, configured values upsert in place (first
   occurrence wins the slot, later duplicates of a configured
   key drop), unseen configured fields append in map order;
   fields without ':' pass through verbatim. *)
let merge_tracestate_member_fields existing configured_fields =
  let configured_fields = sort_assoc configured_fields in
  let fields = ref [] in
  let seen = ref [] in
  (match existing with
   | None -> ()
   | Some existing ->
       String.split_on_char ';' existing
       |> List.filter (fun field -> field <> "")
       |> List.iter (fun field ->
              match String.index_opt field ':' with
              | Some colon ->
                  let field_key = String.sub field 0 colon in
                  (match List.assoc_opt field_key configured_fields with
                   | Some value ->
                       if not (List.mem field_key !seen) then begin
                         seen := field_key :: !seen;
                         fields :=
                           !fields @ [ field_key ^ ":" ^ value ]
                       end
                   | None ->
                       seen := field_key :: !seen;
                       fields := !fields @ [ field ])
              | None -> fields := !fields @ [ field ]));
  let appended =
    configured_fields
    |> List.filter (fun (field_key, _) -> not (List.mem field_key !seen))
    |> List.map (fun (field_key, value) -> field_key ^ ":" ^ value)
  in
  String.concat ";" (!fields @ appended)

(* merge_tracestate_entries: an unparsable incoming tracestate
   is ignored with a warning; configured members iterate in
   reverse map order because insert places members at the
   front, keeping deterministic order; the first insert error
   breaks the loop with a warning.  Returns the header (None
   when empty) plus the warnings upstream would log. *)
let merge_tracestate_entries_with_warnings tracestate configured =
  let warnings = ref [] in
  let state =
    match tracestate with
    | None -> []
    | Some header -> (
        match parse_tracestate header with
        | Some state -> state
        | None ->
            warnings :=
              !warnings
              @ [
                  "ignoring invalid tracestate while propagating \
                   trace context";
                ];
            [])
  in
  let configured =
    List.sort (fun (a, _) (b, _) -> String.compare a b) configured
  in
  let rec go state = function
    | [] -> state
    | (key, fields) :: rest -> (
        let value =
          merge_tracestate_member_fields (tracestate_get state key)
            fields
        in
        match tracestate_insert state key value with
        | Ok state -> go state rest
        | Error _ ->
            warnings :=
              !warnings
              @ [
                  "ignoring configured tracestate while propagating \
                   trace context";
                ];
            state)
  in
  let state = go state (List.rev configured) in
  let header = tracestate_header state in
  ((if header = "" then None else Some header), !warnings)

let merge_tracestate_entries tracestate configured =
  fst (merge_tracestate_entries_with_warnings tracestate configured)

(* ---------- serializing a context ---------- *)

(* w3c_trace_context_from_context: an invalid span context
   serializes to None; otherwise the propagator emits
   traceparent and the span's tracestate, and configured
   entries merge over it. *)
let w3c_trace_context_from_context_with configured ctx =
  if not (span_context_is_valid ctx) then None
  else
    let incoming =
      let header = tracestate_header ctx.trace_state in
      if header = "" then None else Some header
    in
    Some
      {
        traceparent = Some (format_traceparent ctx);
        tracestate = merge_tracestate_entries incoming configured;
      }

let w3c_trace_context_from_context ctx =
  w3c_trace_context_from_context_with (get_tracestate_entries ()) ctx

let span_w3c_trace_context span = w3c_trace_context_from_context span

(* The current span is process state the wiring layer owns;
   the decision is span_w3c_trace_context over it. *)
let current_span_w3c_trace_context current =
  match current with
  | None -> None
  | Some span -> span_w3c_trace_context span

let current_span_trace_id current =
  match current with
  | Some ctx when span_context_is_valid ctx -> Some ctx.trace_id
  | _ -> None

(* ---------- header injection ---------- *)

(* http::HeaderValue::from_str accepts visible ASCII, spaces
   and tabs inside, and obs-text; control bytes reject. *)
let header_value_valid value =
  all_chars
    (fun c ->
      let code = Char.code c in
      code = 0x09 || (code >= 0x20 && code <= 0x7e) || code >= 0x80)
    value

(* inject_span_w3c_trace_headers: no trace context leaves the
   map untouched and returns false; otherwise each component
   replaces the existing value, a missing component removes
   the header, and a component that is not a valid header
   value leaves the existing value in place.  Returns true
   whenever a trace context existed. *)
let inject_w3c_trace_headers trace headers =
  match trace with
  | None -> (headers, false)
  | Some trace ->
      let apply name component headers =
        match component with
        | Some value ->
            if header_value_valid value then
              (name, value) :: List.remove_assoc name headers
            else headers
        | None -> List.remove_assoc name headers
      in
      let headers = apply "traceparent" trace.traceparent headers in
      let headers = apply "tracestate" trace.tracestate headers in
      (headers, true)

let inject_span_w3c_trace_headers span headers =
  inject_w3c_trace_headers (span_w3c_trace_context span) headers

(* ---------- SpanLink ---------- *)

type span_link = { captured : span_context }

(* SpanLink::capture: only valid span contexts are captured. *)
let span_link_capture ctx =
  if span_context_is_valid ctx then Some { captured = ctx } else None

(* SpanLink::add_to: the link target joins the destination
   span's links without changing its parent. *)
let span_link_add_to link links = links @ [ link.captured ]

(* SpanLink::verified_callback_parent: trust only the
   callback's span id, and only within the captured trace.
   The wire format is checked field by field (widths
   2/32/16/2, lowercase hex) before parsing, because the SDK
   parses ids as numbers and silently zero-pads short ids; a
   version-00 header with a fifth field is rejected here even
   before the trace-id comparison.  The result keeps the
   captured trace id, flags and tracestate, takes the
   callback span id, and is marked remote. *)
let verified_callback_parent link traceparent =
  let fields = String.split_on_char '-' traceparent in
  let widths = [ 2; 32; 16; 2 ] in
  let rec check fields widths =
    match (fields, widths) with
    | [], [] -> Some []
    | field :: fields, width :: widths ->
        if
          String.length field = width && all_chars is_lower_hex field
        then
          match check fields widths with
          | None -> None
          | Some rest -> Some (field :: rest)
        else None
    | _ -> None
  in
  let first_four, extra =
    let rec split n acc = function
      | rest when n = 0 -> (List.rev acc, rest)
      | [] -> (List.rev acc, [])
      | field :: rest -> split (n - 1) (field :: acc) rest
    in
    split 4 [] fields
  in
  match check first_four widths with
  | None -> None
  | Some _ ->
      if starts_with "00-" traceparent && extra <> [] then None
      else
        match
          context_from_trace_headers ~traceparent:(Some traceparent)
            ~tracestate:None
        with
        | None -> None
        | Some parent ->
            if link.captured.trace_id <> parent.trace_id then None
            else
              Some
                {
                  trace_id = link.captured.trace_id;
                  span_id = parent.span_id;
                  trace_flags = link.captured.trace_flags;
                  is_remote = true;
                  trace_state = link.captured.trace_state;
                }

(* ---------- parent installation ---------- *)

(* set_parent_from_context: parenting is applied by the
   wiring layer; the decision carries the parent context. *)
let set_parent_from_context parent = parent

let set_parent_from_w3c_trace_context trace =
  match context_from_w3c_trace_context trace with
  | Some parent -> (Some (set_parent_from_context parent), true)
  | None -> (None, false)

(* ---------- env parent (load once) ---------- *)

let traceparent_env_var = "TRACEPARENT"
let tracestate_env_var = "TRACESTATE"

type env_parent_log =
  | Env_parent_absent
  | Env_parent_detected
  | Env_parent_invalid

let env_parent_log_message = function
  | Env_parent_absent -> None
  | Env_parent_detected ->
      Some "TRACEPARENT detected; continuing trace from parent context"
  | Env_parent_invalid ->
      Some "TRACEPARENT is set but invalid; ignoring trace context"

(* load_traceparent_context: TRACEPARENT unset is silent;
   set-but-invalid warns and yields no parent; TRACESTATE is
   read only alongside a present TRACEPARENT. *)
let load_traceparent_context getenv =
  match getenv traceparent_env_var with
  | None -> (None, Env_parent_absent)
  | Some traceparent -> (
      let tracestate = getenv tracestate_env_var in
      match
        context_from_trace_headers ~traceparent:(Some traceparent)
          ~tracestate
      with
      | Some parent -> (Some parent, Env_parent_detected)
      | None -> (None, Env_parent_invalid))

(* TRACEPARENT_CONTEXT OnceLock: the first load wins for the
   process, including a negative result. *)
let traceparent_context_cache :
    (span_context option * env_parent_log) option ref =
  ref None

let traceparent_context_from_env_with getenv =
  match !traceparent_context_cache with
  | Some cached -> cached
  | None ->
      let loaded = load_traceparent_context getenv in
      traceparent_context_cache := Some loaded;
      loaded

let traceparent_context_from_env () =
  fst (traceparent_context_from_env_with Sys.getenv_opt)

(* Test seam mirroring a fresh process for the OnceLock and
   the configured entries. *)
let reset_trace_context_state_for_test () =
  traceparent_context_cache := None;
  configured_tracestate_entries := []

(* ---------- validate_span_attributes (config.rs) ---------- *)

let validate_span_attributes attributes =
  if List.exists (fun (key, _) -> key = "") attributes then
    Error "configured span attribute key must not be empty"
  else Ok ()

(* ---------- auth-storage originator ---------- *)

(* AuthStorageOriginator::from_client_name: the desktop
   display name maps before bounding; everything else bounds
   directly to a known originator or "other". *)
let auth_storage_originator_from_client_name name =
  let name = if name = "Codex Desktop" then "codex_desktop" else name in
  Codex_provider_shallow_semantics.bounded_originator_tag_value name

(* Task-local current originator: unattributed work reads
   "none" and never borrows another task's identity;
   sync_scope installs for the operation and restores after,
   including on exception. *)
let current_auth_storage_originator : string option ref = ref None

let auth_storage_originator_current () =
  match !current_auth_storage_originator with
  | Some originator -> originator
  | None -> "none"

let auth_storage_originator_sync_scope originator operation =
  let previous = !current_auth_storage_originator in
  current_auth_storage_originator := Some originator;
  match operation () with
  | result ->
      current_auth_storage_originator := previous;
      result
  | exception exn ->
      current_auth_storage_originator := previous;
      raise exn

(* ---------- tool result (tool_result.rs) ---------- *)

let truncation_notice = "[... telemetry preview truncated ...]"

(* Result-recording order across all sessions in this process,
   starting at 1, reset only on process restart. *)
let next_tool_result_seq_counter = ref 1

let next_tool_result_seq () =
  let seq = !next_tool_result_seq_counter in
  incr next_tool_result_seq_counter;
  seq

let reset_tool_result_seq_for_test () =
  next_tool_result_seq_counter := 1

type tool_result_log_config = { max_bytes : int }

let tool_result_log_config_default = { max_bytes = 2 * 1024 }

type tool_result_preview = { text : string; truncated : bool }

(* telemetry_preview: the byte budget cuts at a char boundary
   (copy-style reuse of the string truncation transcription);
   content within budget returns verbatim with truncated
   false even when it contains the notice itself; the notice
   joins with a newline unless the prefix is empty or already
   ends with one. *)
let telemetry_preview content limits =
  let prefix =
    Codex_string_truncation.take_bytes_at_char_boundary content
      limits.max_bytes
  in
  if String.length prefix = String.length content then
    { text = content; truncated = false }
  else
    let separator =
      if prefix = "" || ends_with "\n" prefix then "" else "\n"
    in
    {
      text = prefix ^ separator ^ truncation_notice;
      truncated = true;
    }

(* Rust str::lines().count(): splits on \n and \r\n, a final
   terminator adds no empty line, empty input is zero. *)
let rust_lines_count s =
  let n = String.length s in
  if n = 0 then 0
  else
    let rec go i count =
      if i >= n then count
      else if s.[i] = '\n' then go (i + 1) (count + 1)
      else go (i + 1) count
    in
    let newlines = go 0 0 in
    if s.[n - 1] = '\n' then newlines else newlines + 1

let default_function_namespace = "functions"

(* events::shared::tool_namespace: a missing or empty
   namespace reads as the default function namespace. *)
let tool_namespace namespace =
  match namespace with
  | Some namespace when namespace <> "" -> namespace
  | _ -> default_function_namespace

type tool_result_event = {
  tool_name : string;
  tool_name_namespace : string option;
  call_id : string;
  arguments : string;
  mcp_server : string;
  mcp_server_origin : string;
  duration_ms : int;
  success : bool;
  output : string;
}

type tool_result_metadata = {
  product_sku : string option;
  agent_name : string option;
}

(* emit_tool_result field split: common fields ride both the
   log and trace records, log-only fields carry arguments and
   the preview text, trace-only fields carry lengths and the
   builtin/mcp origin without content.  The sequence is taken
   after the preview, in upstream order. *)
let emit_tool_result_fields metadata limits event =
  let namespace = tool_namespace event.tool_name_namespace in
  let preview = telemetry_preview event.output limits in
  let seq = next_tool_result_seq () in
  let common =
    [
      ("event.name", J.str "codex.tool_result");
      ("tool_result_seq", J.int seq);
      ("tool_name", J.str event.tool_name);
      ("tool_namespace", J.str namespace);
      ("call_id", J.str event.call_id);
      ( "product_sku",
        match metadata.product_sku with
        | Some sku -> J.str sku
        | None -> J.Null );
      ("duration_ms", J.str (string_of_int event.duration_ms));
      ("success", J.str (string_of_bool event.success));
      ("output_truncated", J.bool preview.truncated);
    ]
  in
  let log_fields =
    [
      ( "agent_name",
        match metadata.agent_name with
        | Some name -> J.str name
        | None -> J.Null );
      ("arguments", J.str event.arguments);
      ("output", J.str preview.text);
      ("mcp_server", J.str event.mcp_server);
      ("mcp_server_origin", J.str event.mcp_server_origin);
    ]
  in
  let trace_fields =
    [
      ("arguments_length", J.int (String.length event.arguments));
      ("output_length", J.int (String.length event.output));
      ("output_line_count", J.int (rust_lines_count event.output));
      ( "tool_origin",
        J.str (if event.mcp_server = "" then "builtin" else "mcp") );
      ("mcp_tool", J.bool (event.mcp_server <> ""));
    ]
  in
  (common, log_fields, trace_fields)

(* ---------- additional context key ---------- *)

type additional_context_key_event = {
  turn_id : string;
  slug : string;
  getter_enabled : bool;
  key : string;
  listed : bool option;
  can_defer : bool;
  submitted_value_bytes : int option;
}

(* additional_context_key: listed tri-state and the submitted
   vs world-state source are the only derivations; values
   never ride this event, only the submitted byte count. *)
let additional_context_key_fields event =
  let selection =
    match event.listed with
    | Some true -> "listed"
    | Some false -> "unlisted"
    | None -> "missing_list"
  in
  let key_source =
    if event.submitted_value_bytes <> None then "additional_context"
    else "world_state"
  in
  [
    ("event.name", J.str "codex.additional_context_key");
    ("turn.id", J.str event.turn_id);
    ("slug", J.str event.slug);
    ("getter_enabled", J.bool event.getter_enabled);
    ("key", J.str event.key);
    ("selection", J.str selection);
    ("key_source", J.str key_source);
    ("can_defer", J.bool event.can_defer);
    ( "value_bytes",
      match event.submitted_value_bytes with
      | Some bytes -> J.int bytes
      | None -> J.Null );
  ]

(* ---------- JSON adapters for surface delegation ---------- *)

let string_of_json = function J.Str s -> Some s | _ -> None

let opt_string_json = function
  | Some s -> J.str s
  | None -> J.Null

let w3c_trace_context_to_json = function
  | None -> J.Null
  | Some trace ->
      J.obj
        [
          ("traceparent", opt_string_json trace.traceparent);
          ("tracestate", opt_string_json trace.tracestate);
        ]

let w3c_trace_context_of_json json =
  {
    traceparent = J.get_string "traceparent" json;
    tracestate = J.get_string "tracestate" json;
  }

let span_context_to_json ctx =
  J.obj
    [
      ("trace_id", J.str ctx.trace_id);
      ("span_id", J.str ctx.span_id);
      ("trace_flags", J.int ctx.trace_flags);
      ("sampled", J.bool (sampled ctx));
      ("is_remote", J.bool ctx.is_remote);
      ("is_valid", J.bool (span_context_is_valid ctx));
      ( "tracestate",
        let header = tracestate_header ctx.trace_state in
        if header = "" then J.Null else J.str header );
      ("traceparent", J.str (format_traceparent ctx));
    ]

(* A span/context argument over the JSON boundary is either a
   traceparent string, a W3C carrier object, or a span-context
   object; anything else is the invalid context. *)
let span_context_of_json json =
  match json with
  | J.Str traceparent -> (
      match
        context_from_trace_headers ~traceparent:(Some traceparent)
          ~tracestate:None
      with
      | Some ctx -> ctx
      | None -> invalid_span_context)
  | J.Obj _ -> (
      match (J.get_string "trace_id" json, J.get_string "span_id" json) with
      | Some trace_id, Some span_id ->
          let state =
            match J.get_string "tracestate" json with
            | Some header -> (
                match parse_tracestate header with
                | Some state -> state
                | None -> [])
            | None -> []
          in
          {
            trace_id;
            span_id;
            trace_flags =
              (match J.get_int "trace_flags" json with
               | Some flags -> flags
               | None -> (
                   match J.get_bool "sampled" json with
                   | Some true -> 1
                   | _ -> 0));
            is_remote =
              (match J.get_bool "is_remote" json with
               | Some remote -> remote
               | None -> false);
            trace_state = state;
          }
      | _ -> (
          match
            context_from_w3c_trace_context
              (w3c_trace_context_of_json json)
          with
          | Some ctx -> ctx
          | None -> invalid_span_context))
  | _ -> invalid_span_context

let entries_of_json json =
  match json with
  | J.Obj members ->
      List.map
        (fun (member, fields) ->
          let fields =
            match fields with
            | J.Obj pairs ->
                List.filter_map
                  (fun (key, value) ->
                    match value with
                    | J.Str value -> Some (key, value)
                    | _ -> None)
                  pairs
            | _ -> []
          in
          (member, sort_assoc fields))
        members
      |> List.sort (fun (a, _) (b, _) -> String.compare a b)
  | _ -> []

let validation_result_to_json = function
  | Ok () -> J.obj [ ("ok", J.bool true) ]
  | Error message ->
      J.obj [ ("ok", J.bool false); ("error", J.str message) ]

let headers_of_json json =
  match json with
  | J.Obj fields ->
      List.filter_map
        (fun (key, value) ->
          match value with J.Str v -> Some (key, v) | _ -> None)
        fields
  | J.Arr pairs ->
      List.filter_map
        (function
          | J.Arr [ J.Str key; J.Str value ] -> Some (key, value)
          | _ -> None)
        pairs
  | _ -> []

let headers_to_json headers =
  J.obj (List.map (fun (key, value) -> (key, J.str value)) headers)

let tool_result_limits_of_json json =
  match json with
  | J.Num _ -> (
      match J.get_int "max_bytes" (J.obj [ ("max_bytes", json) ]) with
      | Some max_bytes -> { max_bytes }
      | None -> tool_result_log_config_default)
  | J.Obj _ -> (
      match J.get_int "max_bytes" json with
      | Some max_bytes -> { max_bytes }
      | None -> tool_result_log_config_default)
  | _ -> tool_result_log_config_default

let telemetry_preview_json content limits =
  let content =
    match string_of_json content with Some s -> s | None -> ""
  in
  let preview =
    telemetry_preview content (tool_result_limits_of_json limits)
  in
  J.obj
    [ ("text", J.str preview.text); ("truncated", J.bool preview.truncated) ]

let emit_tool_result_json telemetry limits event =
  let metadata =
    {
      product_sku = J.get_string "product_sku" telemetry;
      agent_name = J.get_string "agent_name" telemetry;
    }
  in
  let tool_name_json = J.get "tool_name" event in
  let tool_name, namespace =
    match tool_name_json with
    | Some (J.Str name) -> (name, J.get_string "tool_namespace" event)
    | Some (J.Obj _ as name_obj) ->
        ( (match J.get_string "name" name_obj with
           | Some name -> name
           | None -> ""),
          J.get_string "namespace" name_obj )
    | _ -> ("", J.get_string "tool_namespace" event)
  in
  let str_field key =
    match J.get_string key event with Some s -> s | None -> ""
  in
  let event =
    {
      tool_name;
      tool_name_namespace = namespace;
      call_id = str_field "call_id";
      arguments = str_field "arguments";
      mcp_server = str_field "mcp_server";
      mcp_server_origin = str_field "mcp_server_origin";
      duration_ms =
        (match J.get_int "duration_ms" event with
         | Some ms -> ms
         | None -> 0);
      success =
        (match J.get_bool "success" event with
         | Some success -> success
         | None -> false);
      output = str_field "output";
    }
  in
  let common, log_fields, trace_fields =
    emit_tool_result_fields metadata
      (tool_result_limits_of_json limits)
      event
  in
  J.obj
    [
      ("common", J.obj common);
      ("log", J.obj log_fields);
      ("trace", J.obj trace_fields);
    ]

let additional_context_key_json event =
  let str_field key =
    match J.get_string key event with Some s -> s | None -> ""
  in
  let bool_field key =
    match J.get_bool key event with Some b -> b | None -> false
  in
  let event =
    {
      turn_id = str_field "turn_id";
      slug = str_field "slug";
      getter_enabled = bool_field "getter_enabled";
      key = str_field "key";
      listed = J.get_bool "listed" event;
      can_defer = bool_field "can_defer";
      submitted_value_bytes = J.get_int "submitted_value_bytes" event;
    }
  in
  J.obj (additional_context_key_fields event)

(* into_tags over the JSON boundary, delegating to the shallow
   ontology transcription of SessionMetricTagValues. *)
let into_tags_json values =
  let module S = Codex_provider_shallow_semantics in
  let str_field key =
    match J.get_string key values with Some s -> s | None -> ""
  in
  let values =
    {
      S.auth_mode = J.get_string "auth_mode" values;
      session_source = str_field "session_source";
      originator = str_field "originator";
      service_name = J.get_string "service_name" values;
      model = str_field "model";
      app_version = str_field "app_version";
    }
  in
  match S.session_metric_into_tags values with
  | Ok tags ->
      J.obj
        [
          ("ok", J.bool true);
          ( "tags",
            J.arr
              (List.map
                 (fun (key, value) -> J.arr [ J.str key; J.str value ])
                 tags) );
        ]
  | Error error -> S.validation_to_json (Error error)

(* Registry of the deepened surface functions: (crate, file,
   upstream name). *)
let codex_provider_otel_trace_semantics_registry =
  [
    ("otel", "otel/src/trace_context.rs", "verified_callback_parent");
    ("otel", "otel/src/trace_context.rs", "capture");
    ("otel", "otel/src/trace_context.rs", "add_to");
    ("otel", "otel/src/trace_context.rs", "current_span_w3c_trace_context");
    ("otel", "otel/src/trace_context.rs", "span_w3c_trace_context");
    ("otel", "otel/src/trace_context.rs", "w3c_trace_context_from_context");
    ("otel", "otel/src/trace_context.rs", "inject_span_w3c_trace_headers");
    ("otel", "otel/src/trace_context.rs", "set_tracestate_entries");
    ("otel", "otel/src/trace_context.rs", "current_span_trace_id");
    ("otel", "otel/src/trace_context.rs", "context_from_w3c_trace_context");
    ("otel", "otel/src/trace_context.rs", "set_parent_from_w3c_trace_context");
    ("otel", "otel/src/trace_context.rs", "set_parent_from_context");
    ("otel", "otel/src/trace_context.rs", "traceparent_context_from_env");
    ("otel", "otel/src/trace_context.rs", "context_from_trace_headers");
    ("otel", "otel/src/trace_context.rs", "validate_tracestate_entries");
    ("otel", "otel/src/trace_context.rs", "validate_tracestate_member");
    ("otel", "otel/src/tool_result.rs", "next_tool_result_seq");
    ("otel", "otel/src/tool_result.rs", "emit_tool_result");
    ("otel", "otel/src/tool_result.rs", "telemetry_preview");
    ("otel", "otel/src/additional_context.rs", "additional_context_key");
    ("otel", "otel/src/config.rs", "validate_span_attributes");
    ("otel", "otel/src/metrics/tags.rs", "into_tags");
    ("otel", "otel/src/auth_storage/originator.rs", "from_client_name");
    ("otel", "otel/src/auth_storage/originator.rs", "current");
    ("otel", "otel/src/auth_storage/originator.rs", "sync_scope");
  ]

let codex_provider_otel_trace_semantics_registry_count =
  List.length codex_provider_otel_trace_semantics_registry
