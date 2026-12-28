(* Small tools-adjacent crates body, round 20
   (tools side).  Semantic transcription of upstream
   codex-rs ansi-escape/src/lib.rs, thread-context-ids/
   src/lib.rs, http-headers-helper/src/lib.rs,
   turn-milestones/src/lib.rs, diagnostics/src/lib.rs,
   build-info/{build.rs,src/lib.rs} and attachment-store/
   src/lib.rs, plus their test goldens where they pin
   wording/order.  Pure shapes + decisions over injected
   effects (UUID source, header-helper process outcome,
   process-memory probe, SHA-256 oracle); no spawn,
   socket, fs or network effect here (hard rule to
   2026-12-24 07:36 CST).
   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_json for JSON object/string shapes,
   Codex_truncation UTF-8 boundary helpers, and
   Codex_utils_path_body lexical prefix helpers reused
   unchanged.  ococ has no equivalent of these crates
   (opencode shapes not carried).  All 1:1 copied
   first, masking later; header values and attachment
   bytes/URLs are sensitive/redacted exactly as
   upstream, values never logged here. *)

module Json = Codex_json
module Trunc = Codex_truncation
module Path_body = Codex_utils_path_body

let starts_with = Path_body.starts_with
let ends_with = Path_body.ends_with

let replace_all s needle replacement =
  if needle = "" then s
  else
    let buf = Buffer.create (String.length s) in
    let n = String.length needle in
    let rec go i =
      if i >= String.length s then ()
      else if i + n <= String.length s && String.sub s i n = needle
      then begin
        Buffer.add_string buf replacement;
        go (i + n)
      end
      else begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
    in
    go 0;
    Buffer.contents buf

let trim s =
  let is_ws = function ' ' | '\t' | '\n' | '\r' | '\x0c' -> true | _ -> false in
  let len = String.length s in
  let rec lo i = if i < len && is_ws s.[i] then lo (i + 1) else i in
  let rec hi i = if i > 0 && is_ws s.[i - 1] then hi (i - 1) else i in
  let a = lo 0 in
  let b = hi len in
  if b <= a then "" else String.sub s a (b - a)

let trim_end_chars s chars =
  let len = String.length s in
  let rec hi i =
    if i > 0 && String.contains chars s.[i - 1] then hi (i - 1) else i
  in
  String.sub s 0 (hi len)

let lowercase_ascii = String.lowercase_ascii

let contains_sub s needle =
  let n = String.length needle in
  let rec go i =
    i + n <= String.length s
    && (String.sub s i n = needle || go (i + 1))
  in
  n = 0 || go 0

(* ============================================================ *)
(* ansi-escape: expand_tabs + ansi_escape_line + ansi_escape    *)
(* ansi_to_tui / ratatui are injected oracles: a styled line is  *)
(* modelled as (text, sgr_codes) spans in order.                *)
(* ============================================================ *)

type styled_span = { span_text : string; span_sgr : int list }
type styled_line = styled_span list
type styled_text = styled_line list

(* Best-effort tab expansion for transcript rendering: each tab
   becomes exactly 4 spaces, no tab-stop alignment; borrowed
   (identity) when no tab is present. *)
let expand_tabs s =
  if String.contains s '\t' then replace_all s "\t" "    " else s

type ansi_parse_error =
  | Nom_error of string
  | Utf8_error of string

(* ansi_escape: into_text() failure logs then panics; the two
   log wordings are pinned, payload only in the Nom arm. *)
let ansi_escape_error_log input = function
  | Nom_error message ->
      Printf.sprintf
        "ansi_to_tui NomError docs claim should never happen \
         when parsing `%s`: %s"
        input message
  | Utf8_error message -> Printf.sprintf "Utf8Error: %s" message

let ansi_escape_panics_on_error = true

(* Minimal SGR-aware stand-in for the ansi_to_tui oracle:
   CSI ... m sequences set/reset the running SGR code list,
   other CSI/OSC sequences are dropped, '\n' splits lines.
   Byte-exact span splitting vs ansi_to_tui is a registered
   differential (small-crates-policy scan), not claimed here. *)
let ansi_escape_oracle s =
  let lines = ref [] in
  let spans = ref [] in
  let buf = Buffer.create 64 in
  let sgr = ref [] in
  let flush_span () =
    if Buffer.length buf > 0 then begin
      spans :=
        { span_text = Buffer.contents buf; span_sgr = !sgr } :: !spans;
      Buffer.clear buf
    end
  in
  let flush_line () =
    flush_span ();
    lines := List.rev !spans :: !lines;
    spans := []
  in
  let len = String.length s in
  let rec go i =
    if i >= len then ()
    else if s.[i] = '\x1b' && i + 1 < len && s.[i + 1] = '[' then begin
      let rec scan j =
        if j >= len then j
        else
          let c = s.[j] in
          if c >= '@' && c <= '~' then j else scan (j + 1)
      in
      let j = scan (i + 2) in
      if j < len && s.[j] = 'm' then begin
        flush_span ();
        let params = String.sub s (i + 2) (j - i - 2) in
        let codes =
          if params = "" then [ 0 ]
          else
            List.filter_map int_of_string_opt
              (String.split_on_char ';' params)
        in
        List.iter
          (fun code ->
            if code = 0 then sgr := [] else sgr := !sgr @ [ code ])
          codes
      end;
      go (min len (j + 1))
    end
    else if s.[i] = '\n' then begin
      flush_line ();
      go (i + 1)
    end
    else begin
      Buffer.add_char buf s.[i];
      go (i + 1)
    end
  in
  go 0;
  flush_line ();
  (* into_text of "" yields zero lines upstream; a trailing
     newline yields a final empty line.  Model: empty input
     -> [], otherwise the flushed lines. *)
  if s = "" then [] else List.rev !lines

type ansi_line_outcome = {
  line : styled_line;
  warning : (int * int * string) option;
    (* (input_bytes, line_count, message) when >1 line *)
}

let ansi_escape_line_with parse s =
  let s = expand_tabs s in
  match parse s with
  | [] -> { line = []; warning = None }
  | [ only ] -> { line = only; warning = None }
  | first :: rest ->
      (* Payload is omitted from the warning on purpose:
         only byte/line counts are logged. *)
      {
        line = first;
        warning =
          Some
            ( String.length s,
              List.length rest + 1,
              "ansi_escape_line: expected a single line" );
      }

let ansi_escape_line s = ansi_escape_line_with ansi_escape_oracle s

(* ============================================================ *)
(* thread-context-ids: UUID allocator only (seeded/model-facing *)
(* allocator lives in the test-support crate, not here).        *)
(* ============================================================ *)

(* ResponseItemId::with_suffix(kind, uuid) and
   for_admitted_user_input(uuid) shapes belong to the protocol
   line; modelled as opaque strings built by injected
   constructors so the allocation policy is exact. *)
type uuid = string

type thread_context_ids = Uuid_allocator

let thread_context_ids_for_thread () = Uuid_allocator

type id_constructors = {
  with_suffix : string -> uuid -> string;
  for_admitted_user_input : uuid -> string;
  new_context_window : uuid -> string;
}

let next_item ctors ~now_v7 kind =
  match Uuid_allocator with
  | Uuid_allocator -> ctors.with_suffix kind (now_v7 ())

(* Turn items always get fresh UUIDv7, even when model-facing
   IDs are seeded; allocating a display item must never
   advance the replayable Responses sequence. *)
let next_turn_item_id ~now_v7 = now_v7 ()

(* Admission UUID is reused for Responses in UUID mode. *)
let user_input_response_id ctors uuid =
  Some (ctors.for_admitted_user_input uuid)

let next_window ctors ~now_v7 = ctors.new_context_window (now_v7 ())

(* UUID mode: prefix items get no assigned IDs. *)
let assign_prefix_ids _items = ()

(* request_ids: namespace = UUIDv5(NAMESPACE_OID, thread id
   string bytes); per-item id = with_suffix(kind,
   UUIDv5(namespace, content)).  UUIDv5 itself (SHA-1 based)
   is an injected oracle. *)
let uuid_namespace_oid = "6ba7b812-9dad-11d1-80b4-00c04fd430c8"

type request_ids = { request_namespace : uuid }

let request_ids ~uuid_v5 thread_id =
  {
    request_namespace =
      uuid_v5 ~namespace:uuid_namespace_oid ~name:thread_id;
  }

let request_id_by_content ctors ~uuid_v5 ids kind content =
  ctors.with_suffix kind
    (uuid_v5 ~namespace:ids.request_namespace ~name:content)

(* ============================================================ *)
(* http-headers-helper: bounded helper process + strict JSON    *)
(* header map parsing.  Process spawn/kill is host wiring; the  *)
(* command shape, bounds and every error wording are here.      *)
(* ============================================================ *)

let headers_helper_timeout_secs = 10
let headers_helper_max_output_bytes = 64 * 1024

type helper_command = {
  program : string;
  args : string list;
  raw_arg : string option; (* windows quoted command *)
}

(* shell_command: windows uses %COMSPEC% or cmd.exe with
   /Q /D /C and a raw "\"<command>\"" argument; elsewhere
   sh -c <command>.  Built via background_command
   (CREATE_NO_WINDOW on windows). *)
let headers_shell_command ~windows ~comspec command =
  if windows then
    let shell = match comspec with Some s -> s | None -> "cmd.exe" in
    {
      program = shell;
      args = [ "/Q"; "/D"; "/C" ];
      raw_arg = Some ("\"" ^ command ^ "\"");
    }
  else { program = "sh"; args = [ "-c"; command ]; raw_arg = None }

(* executable_command is a re-export of
   codex_utils_process::background_command. *)
let headers_executable_command program =
  { program; args = []; raw_arg = None }

type helper_run_plan = {
  stdin : [ `Null ];
  stdout : [ `Piped ];
  stderr : [ `Null ];
  kill_on_drop : bool;
  process_group_zero : bool; (* unix *)
  windows_job_without_breakaway : bool;
  read_cap_bytes : int; (* MAX + 1 so overflow is detectable *)
  timeout_secs : int;
}

let headers_helper_run_plan ~windows =
  {
    stdin = `Null;
    stdout = `Piped;
    stderr = `Null;
    kill_on_drop = true;
    process_group_zero = not windows;
    windows_job_without_breakaway = windows;
    read_cap_bytes = headers_helper_max_output_bytes + 1;
    timeout_secs = headers_helper_timeout_secs;
  }

(* Drop order: kill process group (unix) / terminate job
   (windows), then start_kill the child; errors ignored. *)
let headers_helper_drop_steps ~windows =
  (if windows then [ "job.terminate" ]
   else [ "kill_process_group" ])
  @ [ "child.start_kill" ]

type helper_outcome =
  | Helper_spawn_failed of string
  | Helper_containment_failed of string (* windows job create *)
  | Helper_pid_unavailable
  | Helper_stdout_unavailable
  | Helper_timed_out
  | Helper_output_too_large
  | Helper_exited of string (* rendered ExitStatus *)
  | Helper_output of string

(* Error wordings verbatim; helper output is never exposed
   in any error.  Check order inside the timeout: read up
   to cap, size check, wait, status check; timeout wraps
   the whole read+wait. *)
let headers_helper_error = function
  | Helper_spawn_failed e ->
      Some ("headers helper failed to start: " ^ e)
  | Helper_containment_failed e ->
      Some ("headers helper containment failed: " ^ e)
  | Helper_pid_unavailable ->
      Some "headers helper process id was unavailable"
  | Helper_stdout_unavailable ->
      Some "headers helper stdout was unavailable"
  | Helper_timed_out ->
      Some "headers helper timed out after 10 seconds"
  | Helper_output_too_large ->
      Some "headers helper output exceeds 64 KiB"
  | Helper_exited status ->
      Some ("headers helper exited with status " ^ status)
  | Helper_output _ -> None

let headers_helper_output_accepted_len len =
  len <= headers_helper_max_output_bytes

(* parse_headers: UTF-8, trim, JSON object of strings in
   wire order (duplicates must not be silently overwritten
   before the case-insensitive name check), no trailing
   data, valid header name/value, value marked sensitive,
   case-insensitive duplicate name is an error. *)
let is_header_name_char c =
  let code = Char.code c in
  (code >= 33 && code <= 126)
  && not
       (String.contains "()<>@,;:\\\"/[]?={} \t" c)

let valid_header_name name =
  name <> "" && String.for_all is_header_name_char name

(* HeaderValue::from_str: visible ASCII, obs-text and
   HTAB/SP allowed; CR/LF/NUL and other controls rejected;
   leading/trailing whitespace is trimmed by the http
   crate only for obs-fold cases -- modelled as: reject
   control chars except HTAB, reject DEL. *)
let valid_header_value value =
  String.for_all
    (fun c ->
      let code = Char.code c in
      c = '\t' || (code >= 32 && code <> 127))
    value

type parsed_header = {
  header_name : string; (* lowercased, as HeaderName stores *)
  header_value : string;
  header_sensitive : bool; (* always true from the helper *)
}

let parse_headers output =
  (* from_utf8 first: invalid UTF-8 is its own wording.
     OCaml strings are bytes; validate UTF-8 strictly. *)
  let valid_utf8 s =
    let len = String.length s in
    let rec go i =
      if i >= len then true
      else
        let c = Char.code s.[i] in
        let width =
          if c < 0x80 then 1
          else if c >= 0xC2 && c <= 0xDF then 2
          else if c >= 0xE0 && c <= 0xEF then 3
          else if c >= 0xF0 && c <= 0xF4 then 4
          else 0
        in
        width > 0 && i + width <= len
        && (let rec cont j =
              j >= i + width
              || (Char.code s.[j] land 0xC0 = 0x80 && cont (j + 1))
            in
            cont (i + 1))
        && go (i + width)
    in
    go 0
  in
  if not (valid_utf8 output) then
    Error "headers helper wrote non-UTF-8 data"
  else
    match Json.of_string (trim output) with
    | Ok (Json.Object entries) ->
        let rec go seen acc = function
          | [] -> Ok (List.rev acc)
          | (name, Json.String value) :: rest ->
              if not (valid_header_name name) then
                Error "headers helper returned an invalid header name"
              else if not (valid_header_value value) then
                Error "headers helper returned an invalid header value"
              else
                let lowered = lowercase_ascii name in
                if List.mem lowered seen then
                  Error "headers helper returned duplicate header names"
                else
                  go (lowered :: seen)
                    ({
                       header_name = lowered;
                       header_value = value;
                       header_sensitive = true;
                     }
                    :: acc)
                    rest
          | _ :: _ ->
              Error "headers helper must output a JSON object of strings"
        in
        go [] [] entries
    | _ -> Error "headers helper must output a JSON object of strings"

let headers_entries_expecting =
  "a JSON object of string header names and values"

(* ============================================================ *)
(* turn-milestones: one optional watch per source per turn.     *)
(* Predicate is evaluated before the timing lock, claim under    *)
(* the lock, delivery after releasing it.                       *)
(* ============================================================ *)

type assistant_text_candidate = {
  candidate_text : string;
  candidate_response_id : string option;
  candidate_item_id : string;
}

type milestone_source_id =
  | Assistant_text_source of {
      source_response_id : string option;
      source_item_id : string;
    }
  | Direct_tool_start_source of {
      source_call_id : string;
      source_resource_uri : string;
    }

type 'a milestone_observation = {
  obs_thread_id : string;
  obs_turn_id : string;
  obs_source : milestone_source_id;
  obs_cutoff : float; (* monotonic, process-local only *)
  obs_elapsed_secs : float;
  obs_critical_path : 'a;
}

(* Watch: predicate + independent one-shot latch, initially
   pending.  try_claim swaps pending to false and returns
   the previous value: exactly one concurrent claimant
   wins.  matches() does not consume the latch. *)
type 'p watch = { predicate : 'p; mutable pending : bool }

let watch_new predicate = { predicate; pending = true }
let watch_is_pending w = w.pending

let watch_try_claim w =
  let was = w.pending in
  w.pending <- false;
  was

type milestone_watches = {
  assistant_text_pred :
    (assistant_text_candidate -> bool) option;
  direct_apps_tool_start_pred : (string -> bool) option;
}

let milestone_watches_default =
  { assistant_text_pred = None; direct_apps_tool_start_pred = None }

type 'a active_milestone_watches = {
  active_assistant_text :
    (assistant_text_candidate -> bool) watch option;
  active_direct_apps : (string -> bool) watch option;
  observer : 'a milestone_observation -> unit;
}

(* Debug for ActiveMilestoneWatches is non-exhaustive:
   predicates/observer never rendered. *)
let active_watches_debug = "ActiveMilestoneWatches { .. }"

type 'a turn_milestone_watches = {
  mutable registration : 'a active_milestone_watches option;
}

let turn_milestone_watches_new watches observer =
  {
    registration =
      Some
        {
          active_assistant_text =
            Option.map watch_new watches.assistant_text_pred;
          active_direct_apps =
            Option.map watch_new watches.direct_apps_tool_start_pred;
          observer;
        };
  }

(* take(): transfers the registration to at most one turn;
   poisoned lock still yields the inner value upstream. *)
let turn_milestone_watches_take t =
  let taken = t.registration in
  t.registration <- None;
  taken

(* Accessors filter out claimed (non-pending) watches. *)
let active_assistant_text_watch active =
  match active.active_assistant_text with
  | Some w when watch_is_pending w -> Some w
  | _ -> None

let active_direct_apps_watch active =
  match active.active_direct_apps with
  | Some w when watch_is_pending w -> Some w
  | _ -> None

let watch_matches_assistant_text w candidate = w.predicate candidate
let watch_matches_direct_apps w uri = w.predicate uri

(* deliver(): observer runs synchronously outside timing
   locks; it should return promptly and queue async work. *)
let active_deliver active observation = active.observer observation

(* ============================================================ *)
(* diagnostics: process-wide gauges, register-on-first-use.     *)
(* ============================================================ *)

type gauge = {
  gauge_name : string;
  mutable gauge_value : int;
  mutable gauge_registered : bool;
}

let registered_gauges : gauge list ref = ref []

let gauge_new name =
  { gauge_name = name; gauge_value = 0; gauge_registered = false }

(* register(): Once -- first increment/track registers the
   gauge in the process list exactly once.  decrement does
   NOT register. *)
let gauge_register g =
  if not g.gauge_registered then begin
    g.gauge_registered <- true;
    registered_gauges := !registered_gauges @ [ g ]
  end

let gauge_increment g =
  gauge_register g;
  g.gauge_value <- g.gauge_value + 1

(* saturating_sub(1): never underflows. *)
let gauge_decrement g =
  g.gauge_value <- max 0 (g.gauge_value - 1)

type gauge_guard = { guard_gauge : gauge }

let gauge_track g =
  gauge_increment g;
  { guard_gauge = g }

let gauge_guard_drop guard = gauge_decrement guard.guard_gauge

type gauge_snapshot = { snap_name : string; snap_value : int }

type process_snapshot = {
  process_id : int;
  resident_memory_bytes : int option;
  physical_footprint_bytes : int option;
}

type diagnostics_snapshot = {
  diag_process : process_snapshot;
  diag_gauges : gauge_snapshot list;
}

(* snapshot(): gauges sorted unstable by name (names are
   unique per static, so order is total in practice). *)
let diagnostics_snapshot process =
  let gauges =
    List.map
      (fun g -> { snap_name = g.gauge_name; snap_value = g.gauge_value })
      !registered_gauges
  in
  let gauges =
    List.sort (fun a b -> String.compare a.snap_name b.snap_name) gauges
  in
  { diag_process = process; diag_gauges = gauges }

let empty_process_snapshot pid =
  {
    process_id = pid;
    resident_memory_bytes = None;
    physical_footprint_bytes = None;
  }

(* Linux: page size via sysconf (must be > 0), resident
   pages = field index 1 of /proc/self/statm, bytes =
   saturating_mul; physical footprint always None.
   macOS: proc_pid_rusage RUSAGE_INFO_V0 gives both
   resident + phys_footprint, failure -> empty.
   Windows: K32GetProcessMemoryInfo working_set_size,
   failure -> empty.  Other OS: empty. *)
let linux_process_snapshot ~pid ~page_size ~statm =
  let resident_pages =
    match statm with
    | None -> None
    | Some text -> (
        let fields =
          List.filter (fun f -> f <> "")
            (String.split_on_char ' ' (replace_all text "\t" " "))
        in
        match fields with
        | _ :: second :: _ -> int_of_string_opt (trim second)
        | _ -> None)
  in
  let page_size =
    match page_size with Some n when n > 0 -> Some n | _ -> None
  in
  {
    process_id = pid;
    resident_memory_bytes =
      (match (resident_pages, page_size) with
       | Some pages, Some size -> Some (pages * size)
       | _ -> None);
    physical_footprint_bytes = None;
  }

let macos_process_snapshot ~pid ~rusage =
  match rusage with
  | None -> empty_process_snapshot pid
  | Some (resident, footprint) ->
      {
        process_id = pid;
        resident_memory_bytes = Some resident;
        physical_footprint_bytes = Some footprint;
      }

let windows_process_snapshot ~pid ~working_set_size =
  match working_set_size with
  | None -> empty_process_snapshot pid
  | Some size ->
      {
        process_id = pid;
        resident_memory_bytes = Some size;
        physical_footprint_bytes = None;
      }

(* ============================================================ *)
(* build-info: packaged version / stamped commit / target.      *)
(* build.rs embeds TARGET as CODEX_BUILD_TARGET and reruns      *)
(* only when build.rs changes.                                  *)
(* ============================================================ *)

let build_rs_lines target =
  [
    "cargo:rustc-env=CODEX_BUILD_TARGET=" ^ target;
    "cargo:rerun-if-changed=build.rs";
  ]

(* initialize! macro: option_env!(STABLE_GIT_COMMIT)
   unwrap_or("dev"), expanded at the call site. *)
let stable_git_commit_or_dev = function
  | Some commit -> commit
  | None -> "dev"

type semver = {
  major : int;
  minor : int;
  patch : int;
  prerelease : string; (* "" when absent *)
  build_meta : string; (* "" when absent *)
}

let semver_to_string v =
  let base =
    Printf.sprintf "%d.%d.%d" v.major v.minor v.patch
  in
  let base =
    if v.prerelease = "" then base else base ^ "-" ^ v.prerelease
  in
  if v.build_meta = "" then base else base ^ "+" ^ v.build_meta

(* semver::Version::parse strictness, decision level:
   three numeric components (no leading zeros unless the
   component is exactly "0"), optional -prerelease and
   +build dot-separated identifiers [0-9A-Za-z-], numeric
   prerelease identifiers without leading zeros. *)
let parse_semver s =
  let is_digit c = c >= '0' && c <= '9' in
  let is_ident_char c =
    is_digit c || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || c = '-'
  in
  let valid_number text =
    text <> "" && String.for_all is_digit text
    && (text = "0" || text.[0] <> '0')
  in
  let valid_idents ~numeric_strict text =
    text <> ""
    && List.for_all
         (fun ident ->
           ident <> "" && String.for_all is_ident_char ident
           && ((not numeric_strict)
               || not (String.for_all is_digit ident)
               || valid_number ident))
         (String.split_on_char '.' text)
  in
  let core_pre, build_meta =
    match String.index_opt s '+' with
    | None -> (s, "")
    | Some i ->
        ( String.sub s 0 i,
          String.sub s (i + 1) (String.length s - i - 1) )
  in
  let core, prerelease =
    match String.index_opt core_pre '-' with
    | None -> (core_pre, "")
    | Some i ->
        ( String.sub core_pre 0 i,
          String.sub core_pre (i + 1)
            (String.length core_pre - i - 1) )
  in
  match String.split_on_char '.' core with
  | [ major; minor; patch ]
    when valid_number major && valid_number minor
         && valid_number patch
         && (prerelease = "" || valid_idents ~numeric_strict:true prerelease)
         && (build_meta = ""
             || valid_idents ~numeric_strict:false build_meta) ->
      Some
        {
          major = int_of_string major;
          minor = int_of_string minor;
          patch = int_of_string patch;
          prerelease;
          build_meta;
        }
  | _ -> None

type build_info = {
  info_version : semver;
  info_build_commit : string;
  info_target : string option;
    (* serde default + skip_serializing_if None *)
}

let zero_version =
  { major = 0; minor = 0; patch = 0; prerelease = ""; build_meta = "" }

let build_info_is_source_build info =
  info.info_version.major = 0 && info.info_version.minor = 0
  && info.info_version.patch = 0

(* from_version: parseable non-0.0.0 -> commit "unknown";
   parseable 0.0.0 keeps the raw string as commit (it may
   carry prerelease/build); unparseable -> 0.0.0 with the
   raw string as commit.  Target always None (historical
   metadata never infers the current target). *)
let build_info_from_version version =
  match parse_semver version with
  | Some parsed ->
      {
        info_version = parsed;
        info_build_commit =
          (if
             parsed.major = 0 && parsed.minor = 0 && parsed.patch = 0
           then version
           else "unknown");
        info_target = None;
      }
  | None ->
      {
        info_version = zero_version;
        info_build_commit = version;
        info_target = None;
      }

(* display_version: "dev" commit wins outright, then source
   builds show v<commit>, packaged show v<version>. *)
let build_info_display_version info =
  if info.info_build_commit = "dev" then "dev"
  else if build_info_is_source_build info then
    "v" ^ info.info_build_commit
  else "v" ^ semver_to_string info.info_version

(* Display: source build -> commit, else version (no v). *)
let build_info_to_string info =
  if build_info_is_source_build info then info.info_build_commit
  else semver_to_string info.info_version

(* resolve: package manifest version if present (invalid /
   missing manifest version falls through in install-context
   and yields None here), else 0.0.0; commit is the stamp,
   target is always Some(CODEX_BUILD_TARGET). *)
let build_info_resolve ~manifest_version ~build_commit ~target =
  {
    info_version =
      (match manifest_version with
       | Some v -> v
       | None -> zero_version);
    info_build_commit = build_commit;
    info_target = Some target;
  }

(* get()/initialize(): OnceLock, first writer wins;
   initialize with a stamp vs get() defaulting to "dev"
   race is resolved by whichever initializes first. *)
type build_info_cell = { mutable cell_value : build_info option }

let build_info_cell_new () = { cell_value = None }

let build_info_cell_get_or_init cell init =
  match cell.cell_value with
  | Some value -> value
  | None ->
      let value = init () in
      cell.cell_value <- Some value;
      value

(* build_id: exactly 40 hex chars (any case) + non-empty
   target; SHA-256 of "git:<lowercase commit>:<target>",
   rendered "sha256:<lower hex>".  Version excluded.
   SHA-256 is an injected oracle (host crypto wiring). *)
let build_id ~sha256_hex build_commit target =
  let is_hex c =
    (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
    || (c >= 'A' && c <= 'F')
  in
  if
    String.length build_commit <> 40
    || not (String.for_all is_hex build_commit)
    || target = ""
  then None
  else
    let identity =
      "git:" ^ lowercase_ascii build_commit ^ ":" ^ target
    in
    Some ("sha256:" ^ sha256_hex identity)

(* serde shape: {version, build_commit, target?} in field
   order, target skipped when None. *)
let build_info_to_json info =
  let fields =
    [
      ("version", Json.String (semver_to_string info.info_version));
      ("build_commit", Json.String info.info_build_commit);
    ]
  in
  let fields =
    match info.info_target with
    | None -> fields
    | Some target -> fields @ [ ("target", Json.String target) ]
  in
  Json.Object fields

(* ============================================================ *)
(* attachment-store: storage-neutral persistence shapes.        *)
(* ============================================================ *)

type sanitized_image_color = Rgb8 | Rgba8 | L8 | La8 | Other_color

type prepared_image_info = {
  prepared_width : int;
  prepared_height : int;
  sanitized_color : sanitized_image_color option;
    (* present only when the sanitizer produced the bytes *)
}

type upload_content =
  | Image_content of {
      image_file_name : string option;
      image_tags : (string * string) list;
      image_data : string;
    }
  | Tool_audio_content of {
      declared_mime_type : string;
      audio_data : string;
    }

(* Debug redacts data bytes in both arms, verbatim shape. *)
let upload_content_debug = function
  | Image_content { image_file_name; image_tags; _ } ->
      let name =
        match image_file_name with
        | None -> "None"
        | Some name -> Printf.sprintf "Some(%S)" name
      in
      let tags =
        match image_tags with
        | [] -> "{}"
        | tags ->
            "{"
            ^ String.concat ", "
                (List.map
                   (fun (k, v) -> Printf.sprintf "%S: %S" k v)
                   tags)
            ^ "}"
      in
      Printf.sprintf
        "Image { file_name: %s, tags: %s, data: \"<redacted>\" }"
        name tags
  | Tool_audio_content { declared_mime_type; _ } ->
      Printf.sprintf
        "ToolAudio { declared_mime_type: %S, data: \"<redacted>\" }"
        declared_mime_type

type upload_request = {
  upload_thread_id : string;
  upload_ephemeral : bool;
  upload_content : upload_content;
}

let upload_request_debug req =
  Printf.sprintf
    "UploadRequest { thread_id: %S, ephemeral: %b, content: %s }"
    req.upload_thread_id req.upload_ephemeral
    (upload_content_debug req.upload_content)

type resolve_request = {
  resolve_file_id : string;
  resolve_tags : (string * string) list;
  download_url_ttl_secs : float option;
    (* None: omit file_url, cached metadata allowed.
       Some: URL must stay valid at least this long after
       resolve completes. *)
}

type image_metadata = {
  image_width : int option;
  image_height : int option;
}

type audio_metadata = { audio_duration_ms : int option }

(* serde tag="kind", rename_all lowercase: image/audio,
   flattened struct fields beside the tag. *)
type format_specific_metadata =
  | Format_image of image_metadata
  | Format_audio of audio_metadata

type attachment_metadata = {
  meta_file_name : string option;
  meta_digest : string option; (* MD5 digest *)
  meta_size_bytes : int option;
  meta_mime_type : string option;
  meta_format_specific : format_specific_metadata option;
  meta_file_url : string option;
}
(* every field: serde default + skip_serializing_if None *)

let attachment_metadata_default =
  {
    meta_file_name = None;
    meta_digest = None;
    meta_size_bytes = None;
    meta_mime_type = None;
    meta_format_specific = None;
    meta_file_url = None;
  }

(* Debug redacts file_url (credential-bearing) only. *)
let attachment_metadata_debug meta =
  let opt_string = function
    | None -> "None"
    | Some s -> Printf.sprintf "Some(%S)" s
  in
  let opt_int = function
    | None -> "None"
    | Some n -> Printf.sprintf "Some(%d)" n
  in
  let format_specific =
    match meta.meta_format_specific with
    | None -> "None"
    | Some (Format_image img) ->
        Printf.sprintf
          "Some(Image(ImageMetadata { width: %s, height: %s }))"
          (opt_int img.image_width) (opt_int img.image_height)
    | Some (Format_audio audio) ->
        Printf.sprintf
          "Some(Audio(AudioMetadata { duration_ms: %s }))"
          (opt_int audio.audio_duration_ms)
  in
  let file_url =
    match meta.meta_file_url with
    | None -> "None"
    | Some _ -> "Some(\"<redacted>\")"
  in
  Printf.sprintf
    "AttachmentMetadata { file_name: %s, digest: %s, \
     size_bytes: %s, mime_type: %s, format_specific: %s, \
     file_url: %s }"
    (opt_string meta.meta_file_name)
    (opt_string meta.meta_digest)
    (opt_int meta.meta_size_bytes)
    (opt_string meta.meta_mime_type) format_specific file_url

let attachment_metadata_to_json meta =
  let fields = ref [] in
  let push name value = fields := !fields @ [ (name, value) ] in
  Option.iter (fun v -> push "file_name" (Json.String v))
    meta.meta_file_name;
  Option.iter (fun v -> push "digest" (Json.String v)) meta.meta_digest;
  Option.iter (fun v -> push "size_bytes" (Json.Int v))
    meta.meta_size_bytes;
  Option.iter (fun v -> push "mime_type" (Json.String v))
    meta.meta_mime_type;
  Option.iter
    (fun format ->
      let inner =
        match format with
        | Format_image img ->
            let fields = [ ("kind", Json.String "image") ] in
            let fields =
              match img.image_width with
              | None -> fields
              | Some w -> fields @ [ ("width", Json.Int w) ]
            in
            (match img.image_height with
             | None -> fields
             | Some h -> fields @ [ ("height", Json.Int h) ])
        | Format_audio audio ->
            let fields = [ ("kind", Json.String "audio") ] in
            (match audio.audio_duration_ms with
             | None -> fields
             | Some d -> fields @ [ ("duration_ms", Json.Int d) ])
      in
      push "format_specific" (Json.Object inner))
    meta.meta_format_specific;
  Option.iter (fun v -> push "file_url" (Json.String v))
    meta.meta_file_url;
  Json.Object !fields

(* UploadResult serde: externally tagged, Inline{bytes} /
   File{file_id}; bytes serialize as a JSON number array. *)
type upload_result =
  | Inline_result of string
  | File_result of string

let upload_result_debug = function
  | Inline_result _ -> "Inline { bytes: \"<redacted>\" }"
  | File_result file_id ->
      Printf.sprintf "File { file_id: %S }" file_id

let upload_result_to_json = function
  | Inline_result bytes ->
      Json.Object
        [
          ( "Inline",
            Json.Object
              [
                ( "bytes",
                  Json.Array
                    (List.init (String.length bytes) (fun i ->
                         Json.Int (Char.code bytes.[i]))) );
              ] );
        ]
  | File_result file_id ->
      Json.Object
        [ ("File", Json.Object [ ("file_id", Json.String file_id) ]) ]

type attachment_store_error_kind =
  | Attachment_not_found
  | Invalid_attachment
  | Attachment_backend

type attachment_store_error = {
  error_kind : attachment_store_error_kind;
  error_message : string;
}

let attachment_error_new kind message =
  { error_kind = kind; error_message = message }

(* Display is the message alone; kind is for handling. *)
let attachment_error_display err = err.error_message

(* Trait defaults: upload_prepared_image delegates to
   upload ignoring info; is_resolvable defaults true for
   every reference (backend/access errors must retain;
   only a confirmed-missing authoritative store returns
   false). *)
let default_is_resolvable _file_id = true

let default_upload_prepared_image ~upload request _info =
  upload request

(* InlineAttachmentStore: upload returns the exact bytes
   (image or tool audio, uninterpreted); resolve always
   NotFound with pinned wording; is_resolvable inherits
   the default true even though resolve fails. *)
let inline_store_upload request =
  let bytes =
    match request.upload_content with
    | Image_content { image_data; _ } -> image_data
    | Tool_audio_content { audio_data; _ } -> audio_data
  in
  Ok (Inline_result bytes)

let inline_store_resolve request =
  Error
    (attachment_error_new Attachment_not_found
       (Printf.sprintf "attachment `%s` was not found"
          request.resolve_file_id))

let inline_store_is_resolvable = default_is_resolvable
