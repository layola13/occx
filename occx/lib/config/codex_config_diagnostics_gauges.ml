(* Round 20 T1 config: precision corners under the
   round-20 live bodies, plus the diagnostics crate
   body earlier rounds never transcribed:

   - diagnostics/src/lib.rs (210 lines at 52baeae):
     process-wide Gauge registry.  Registration happens
     on first increment/track only (decrement never
     registers, so a decrement-only gauge is invisible
     to snapshot), increment is a wrapping u64 fetch_add,
     decrement saturates at zero, the guard decrements
     on drop, snapshot sorts gauges by name
     (sort_unstable: equal names have unspecified
     relative order), and the per-platform process
     snapshot: Linux reads resident pages from field 2
     of /proc/self/statm times the sysconf page size
     (saturating multiply, physical footprint always
     None), macOS proc_pid_rusage resident + physical
     footprint, Windows K32GetProcessMemoryInfo working
     set, every failure collapsing to id-only, other
     platforms id-only unconditionally.
   - serde_json deserialize_map into Vec<(String,String)>
     as http-headers-helper's HeaderEntries visitor
     drives it: wire order and exact duplicates are
     preserved (that is the point of the visitor),
     keys and values must both be JSON strings (a
     number/bool/null/array/object value is a data
     error), string escapes incl. surrogate-pair rules
     (lone leading or trailing surrogate both fail),
     raw control characters in strings fail, trailing
     commas fail, and Deserializer::end rejects any
     trailing non-whitespace.  JSON whitespace is
     exactly space/tab/LF/CR; the Unicode trim the
     caller applies first is Codex_config_fingerprint_precision
     rust_trim, so e.g. a U+00A0-wrapped object parses
     while a U+FEFF BOM (not White_Space) does not.
   - std::process::ExitStatus Display on Unix
     ("exit status: exit code: N" / "exit status:
     signal: S (SIG...)"), which the headers helper
     interpolates into its failure wording.
   - http crate HeaderMap Debug redaction shape:
     sensitive values render as the bare word Sensitive
     (upstream test asserts the secret never appears);
     non-sensitive values render quoted.

   No network, no process spawn, no /proc read
   (hard instruction to 2026-12-24 07:36 CST):
   platform facts arrive injected.

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): header name/
   value validation from Codex_config_http_client_surface (the
   header_map/http-crate body), Unicode White_Space
   and rust_trim from Codex_config_fingerprint_precision over
   Codex_config_unicode, surrogate-error semantics
   from Codex_config_http_transport_decisions's serde_json scanner.  ococ
   has no diagnostics gauge registry, no serde
   string-map visitor and no ExitStatus rendering;
   those bodies are new, transcribed from upstream.
   照抄登记: gauge/snapshot field names, statm field
   choice, error/Display wordings; values live in
   code only. *)

module Exec_http = Codex_config_http_client_surface
module FingerprintPrecision = Codex_config_fingerprint_precision

let precision20_coverage =
  [ ("diagnostics gauge registry",
     "register-on-increment, wrap/saturate, guard drop");
    ("diagnostics snapshot",
     "sort by name, per-platform process snapshot");
    ("linux statm resident bytes",
     "field 2 pages, page-size filter, saturating mul");
    ("serde string-map scanner",
     "wire order, duplicates, string-only entries");
    ("exit status display",
     "unix exit code / signal wording");
    ("header map debug redaction",
     "sensitive values render as Sensitive") ]

(* ---------- diagnostics: gauges ---------- *)

(* One static Gauge: identity is the declaration site,
   modelled by an explicit id so two statics sharing a
   name stay distinct registry entries upstream. *)
type gauge20 = {
  g20_id : int;
  g20_name : string;
  g20_value : int64; (* AtomicU64 *)
  g20_registered : bool; (* Once *)
}

type diag20_state = {
  d20_gauges : gauge20 list; (* declaration-side state *)
  d20_registry : int list; (* GAUGES push order, by id *)
}

let diag20_empty = { d20_gauges = []; d20_registry = [] }

let diag20_declare state ~id ~name =
  if List.exists (fun g -> g.g20_id = id) state.d20_gauges then
    state
  else
    { state with
      d20_gauges =
        state.d20_gauges
        @ [ { g20_id = id; g20_name = name; g20_value = 0L;
              g20_registered = false } ] }

let diag20_map_gauge state id f =
  { state with
    d20_gauges =
      List.map
        (fun g -> if g.g20_id = id then f g else g)
        state.d20_gauges }

let diag20_find state id =
  List.find_opt (fun g -> g.g20_id = id) state.d20_gauges

(* register(): call_once push under the registry mutex;
   a poisoned mutex recovers via into_inner, so the
   push still happens exactly once. *)
let diag20_register state id =
  match diag20_find state id with
  | None -> state
  | Some gauge when gauge.g20_registered -> state
  | Some _ ->
      let state =
        diag20_map_gauge state id (fun g ->
            { g with g20_registered = true })
      in
      { state with d20_registry = state.d20_registry @ [ id ] }

(* increment(): register first, then wrapping fetch_add.
   Registration order therefore follows first use, not
   declaration. *)
let diag20_increment state id =
  let state = diag20_register state id in
  diag20_map_gauge state id (fun g ->
      { g with g20_value = Int64.add g.g20_value 1L })

(* decrement(): saturating_sub via try_update; notably
   does NOT register, so decrementing a fresh gauge
   leaves it at zero and absent from snapshot. *)
let diag20_decrement state id =
  diag20_map_gauge state id (fun g ->
      { g with
        g20_value =
          (if g.g20_value = 0L then 0L
           else Int64.sub g.g20_value 1L) })

(* track(): increment and hand back the guard; dropping
   the guard decrements.  A guard dropped twice is
   impossible upstream (move semantics); the token is
   modelled spent after one drop. *)
type gauge_guard20 = { gg20_id : int; gg20_spent : bool }

let diag20_track state id =
  (diag20_increment state id, { gg20_id = id; gg20_spent = false })

let diag20_drop_guard state guard =
  if guard.gg20_spent then (state, guard)
  else
    ( diag20_decrement state guard.gg20_id,
      { guard with gg20_spent = true } )

type gauge_snapshot20 = {
  gs20_name : string;
  gs20_value : int64;
}

type process_snapshot20 = {
  ps20_id : int;
  ps20_resident_memory_bytes : int64 option; (* u64 *)
  ps20_physical_footprint_bytes : int64 option;
}

type diagnostics_snapshot20 = {
  ds20_process : process_snapshot20;
  ds20_gauges : gauge_snapshot20 list;
}

(* snapshot(): registered gauges only, sorted by name.
   sort_unstable_by_key leaves equal names in
   unspecified order; this body is stable, and the
   equal-name order is a pending differential. *)
let diag20_snapshot_gauges state =
  let snapshots =
    List.filter_map
      (fun id ->
        match diag20_find state id with
        | Some gauge ->
            Some
              { gs20_name = gauge.g20_name;
                gs20_value = gauge.g20_value }
        | None -> None)
      state.d20_registry
  in
  List.sort
    (fun a b -> String.compare a.gs20_name b.gs20_name)
    snapshots

let diag20_snapshot state process =
  { ds20_process = process;
    ds20_gauges = diag20_snapshot_gauges state }

(* ---------- diagnostics: process snapshot ---------- *)

let empty_process_snapshot20 id =
  { ps20_id = id; ps20_resident_memory_bytes = None;
    ps20_physical_footprint_bytes = None }

(* Rust u64::from_str: optional leading '+', then ASCII
   digits only, overflow is an error.  No whitespace,
   no sign minus, no underscores. *)
let parse_u64_20 text =
  let n = String.length text in
  let start = if n > 0 && text.[0] = '+' then 1 else 0 in
  if start >= n then None
  else
    let rec go i acc =
      if i >= n then Some acc
      else
        let c = text.[i] in
        if c < '0' || c > '9' then None
        else
          let digit = Int64.of_int (Char.code c - Char.code '0') in
          (* acc * 10 + digit, checked against u64::MAX *)
          if
            Int64.unsigned_compare acc
              (Int64.unsigned_div
                 (Int64.sub (-1L) digit) 10L)
            > 0
          then None
          else go (i + 1) (Int64.add (Int64.mul acc 10L) digit)
    in
    go start 0L

(* Rust split_whitespace: Unicode White_Space runs. *)
let split_whitespace20 text =
  let n = String.length text in
  let rec skip i =
    if i >= n then i
    else
      match FingerprintPrecision.utf8_decode_at text i with
      | Some (cp, len) when FingerprintPrecision.is_unicode_whitespace cp ->
          skip (i + len)
      | _ -> i
  in
  let rec take i =
    if i >= n then i
    else
      match FingerprintPrecision.utf8_decode_at text i with
      | Some (cp, _len) when FingerprintPrecision.is_unicode_whitespace cp -> i
      | Some (_, len) -> take (i + len)
      | None -> take (i + 1)
  in
  let rec go i acc =
    let i = skip i in
    if i >= n then List.rev acc
    else
      let j = take i in
      go j (String.sub text i (j - i) :: acc)
  in
  go 0 []

(* Linux: page_size = sysconf(_SC_PAGESIZE) as i64,
   u64::try_from, filter > 0 (so -1 and 0 both drop);
   resident_pages = statm.split_whitespace().nth(1)
   parsed as u64; resident = pages.saturating_mul
   (page_size); any missing piece -> None.  Physical
   footprint is always None on Linux. *)
let linux_process_snapshot20 ~id ~sysconf_page_size ~statm =
  let page_size =
    if sysconf_page_size > 0L then Some sysconf_page_size
    else None
  in
  let resident_pages =
    match statm with
    | None -> None
    | Some text -> (
        match split_whitespace20 text with
        | _ :: resident :: _ -> parse_u64_20 resident
        | _ -> None)
  in
  let resident =
    match (resident_pages, page_size) with
    | Some pages, Some size ->
        (* saturating_mul on u64 *)
        if
          size <> 0L
          && Int64.unsigned_compare pages
               (Int64.unsigned_div (-1L) size)
             > 0
        then Some (-1L)
        else Some (Int64.mul pages size)
    | _ -> None
  in
  { ps20_id = id; ps20_resident_memory_bytes = resident;
    ps20_physical_footprint_bytes = None }

(* macOS: proc_pid_rusage(RUSAGE_INFO_V0) nonzero return
   -> empty snapshot; success carries ri_resident_size
   and ri_phys_footprint verbatim. *)
let macos_process_snapshot20 ~id ~rusage =
  match rusage with
  | None -> empty_process_snapshot20 id
  | Some (resident, footprint) ->
      { ps20_id = id;
        ps20_resident_memory_bytes = Some resident;
        ps20_physical_footprint_bytes = Some footprint }

(* Windows: K32GetProcessMemoryInfo zero return -> empty;
   success carries working_set_size (usize -> u64,
   infallible on 64-bit, modelled checked); physical
   footprint always None.  The counters struct size is
   passed in the size field, u32::MAX on overflow. *)
let windows_counters_size20 struct_size =
  if struct_size > 0xffffffff then 0xffffffff else struct_size

let windows_process_snapshot20 ~id ~working_set_size =
  match working_set_size with
  | None -> empty_process_snapshot20 id
  | Some bytes ->
      { ps20_id = id;
        ps20_resident_memory_bytes = Some bytes;
        ps20_physical_footprint_bytes = None }

type diag_platform20 =
  | Diag_linux
  | Diag_macos
  | Diag_windows
  | Diag_other

(* ---------- serde_json string-map scanner ---------- *)

(* deserialize_map(HeaderEntries) + end(): the whole
   input must be one JSON object whose keys and values
   are strings.  Entries keep wire order and exact
   duplicates.  Every failure is the same collapsed
   error upstream, so the scanner returns unit error;
   the classification below exists for the scan
   registry, not for user wording. *)
type string_map_error20 =
  | Sm_not_object
  | Sm_key_not_string
  | Sm_value_not_string
  | Sm_bad_string
  | Sm_expected_colon
  | Sm_expected_comma_or_end
  | Sm_trailing_characters
  | Sm_eof

let parse_string_map20 text =
  let n = String.length text in
  let pos = ref 0 in
  let error = ref Sm_eof in
  let fail kind =
    error := kind;
    raise Exit
  in
  let peek () = if !pos < n then Some text.[!pos] else None in
  let skip_ws () =
    while
      !pos < n
      && (text.[!pos] = ' ' || text.[!pos] = '\t'
          || text.[!pos] = '\n' || text.[!pos] = '\r')
    do
      incr pos
    done
  in
  let add_utf8 buf cp =
    if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
    else if cp < 0x800 then begin
      Buffer.add_char buf (Char.chr (0xc0 lor (cp lsr 6)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
    end
    else if cp < 0x10000 then begin
      Buffer.add_char buf (Char.chr (0xe0 lor (cp lsr 12)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
    end
    else begin
      Buffer.add_char buf (Char.chr (0xf0 lor (cp lsr 18)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((cp lsr 12) land 0x3f)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
    end
  in
  let parse_hex4 () =
    if !pos + 4 > n then fail Sm_bad_string;
    let value = ref 0 in
    for i = 0 to 3 do
      let c = text.[!pos + i] in
      let digit =
        if c >= '0' && c <= '9' then Char.code c - Char.code '0'
        else if c >= 'a' && c <= 'f' then
          Char.code c - Char.code 'a' + 10
        else if c >= 'A' && c <= 'F' then
          Char.code c - Char.code 'A' + 10
        else fail Sm_bad_string
      in
      value := (!value lsl 4) lor digit
    done;
    pos := !pos + 4;
    !value
  in
  let parse_string () =
    (* pos at opening quote *)
    incr pos;
    let buf = Buffer.create 32 in
    let rec go () =
      if !pos >= n then fail Sm_bad_string
      else
        match text.[!pos] with
        | '"' -> incr pos
        | '\\' -> (
            incr pos;
            if !pos >= n then fail Sm_bad_string;
            let escaped = text.[!pos] in
            incr pos;
            (match escaped with
            | '"' -> Buffer.add_char buf '"'
            | '\\' -> Buffer.add_char buf '\\'
            | '/' -> Buffer.add_char buf '/'
            | 'b' -> Buffer.add_char buf '\b'
            | 'f' -> Buffer.add_char buf '\x0c'
            | 'n' -> Buffer.add_char buf '\n'
            | 'r' -> Buffer.add_char buf '\r'
            | 't' -> Buffer.add_char buf '\t'
            | 'u' ->
                let code = parse_hex4 () in
                if code >= 0xd800 && code <= 0xdbff then begin
                  (* leading surrogate must pair *)
                  if
                    !pos + 6 <= n
                    && text.[!pos] = '\\'
                    && text.[!pos + 1] = 'u'
                  then begin
                    pos := !pos + 2;
                    let low = parse_hex4 () in
                    if low < 0xdc00 || low > 0xdfff then
                      fail Sm_bad_string;
                    add_utf8 buf
                      (0x10000
                       + ((code - 0xd800) lsl 10)
                       + (low - 0xdc00))
                  end
                  else fail Sm_bad_string
                end
                else if code >= 0xdc00 && code <= 0xdfff then
                  (* lone trailing surrogate: same failure *)
                  fail Sm_bad_string
                else add_utf8 buf code
            | _ -> fail Sm_bad_string);
            go ())
        | c when c < '\x20' -> fail Sm_bad_string
        | c ->
            Buffer.add_char buf c;
            incr pos;
            go ()
    in
    go ();
    Buffer.contents buf
  in
  try
    skip_ws ();
    (match peek () with
    | Some '{' -> incr pos
    | Some _ -> fail Sm_not_object
    | None -> fail Sm_eof);
    skip_ws ();
    let entries = ref [] in
    (match peek () with
    | Some '}' -> incr pos
    | _ ->
        let rec entry_loop () =
          skip_ws ();
          (match peek () with
          | Some '"' -> ()
          | Some _ -> fail Sm_key_not_string
          | None -> fail Sm_eof);
          let key = parse_string () in
          skip_ws ();
          (match peek () with
          | Some ':' -> incr pos
          | Some _ -> fail Sm_expected_colon
          | None -> fail Sm_eof);
          skip_ws ();
          (match peek () with
          | Some '"' -> ()
          | Some _ -> fail Sm_value_not_string
          | None -> fail Sm_eof);
          let value = parse_string () in
          entries := (key, value) :: !entries;
          skip_ws ();
          match peek () with
          | Some ',' ->
              incr pos;
              entry_loop ()
          | Some '}' -> incr pos
          | Some _ -> fail Sm_expected_comma_or_end
          | None -> fail Sm_eof
        in
        entry_loop ());
    (* Deserializer::end: trailing whitespace only *)
    skip_ws ();
    if !pos <> n then fail Sm_trailing_characters;
    Ok (List.rev !entries)
  with Exit -> Error !error

(* ---------- ExitStatus Display (Unix) ---------- *)

type exit_status20 =
  | Exit_code of int
  | Exit_signal of int * bool (* signal, core dumped *)
  | Exit_stopped of int
  | Exit_unknown_raw of int

let signal_name20 = function
  | 1 -> Some "SIGHUP"
  | 2 -> Some "SIGINT"
  | 3 -> Some "SIGQUIT"
  | 4 -> Some "SIGILL"
  | 5 -> Some "SIGTRAP"
  | 6 -> Some "SIGABRT"
  | 7 -> Some "SIGBUS"
  | 8 -> Some "SIGFPE"
  | 9 -> Some "SIGKILL"
  | 10 -> Some "SIGUSR1"
  | 11 -> Some "SIGSEGV"
  | 12 -> Some "SIGUSR2"
  | 13 -> Some "SIGPIPE"
  | 14 -> Some "SIGALRM"
  | 15 -> Some "SIGTERM"
  | 16 -> Some "SIGSTKFLT"
  | 17 -> Some "SIGCHLD"
  | 18 -> Some "SIGCONT"
  | 19 -> Some "SIGSTOP"
  | 20 -> Some "SIGTSTP"
  | 21 -> Some "SIGTTIN"
  | 22 -> Some "SIGTTOU"
  | 23 -> Some "SIGURG"
  | 24 -> Some "SIGXCPU"
  | 25 -> Some "SIGXFSZ"
  | 26 -> Some "SIGVTALRM"
  | 27 -> Some "SIGPROF"
  | 28 -> Some "SIGWINCH"
  | 29 -> Some "SIGIO"
  | 30 -> Some "SIGPWR"
  | 31 -> Some "SIGSYS"
  | _ -> None

(* std Display for ExitStatus on Unix.  The stopped and
   raw arms are unreachable from wait() without
   WUNTRACED; wording follows std and is a pending
   differential. *)
let exit_status_display20 = function
  | Exit_code code ->
      Printf.sprintf "exit status: exit code: %d" code
  | Exit_signal (signal, core_dumped) -> (
      let base =
        match signal_name20 signal with
        | Some name ->
            Printf.sprintf "exit status: signal: %d (%s)" signal
              name
        | None -> Printf.sprintf "exit status: signal: %d" signal
      in
      if core_dumped then base ^ " (core dumped)" else base)
  | Exit_stopped signal ->
      Printf.sprintf "exit status: stopped (signal %d)" signal
  | Exit_unknown_raw raw ->
      Printf.sprintf "exit status: %d" raw

let exit_status_success20 = function
  | Exit_code 0 -> true
  | _ -> false

(* ---------- HeaderMap Debug redaction ---------- *)

(* http crate Debug: {"name": "value", ...} with
   sensitive values as the bare word Sensitive.  Names
   are stored lowercase by HeaderName. *)
let header_map_debug20 entries =
  let render (name, value) =
    let value_text =
      if value.Exec_http.hv_sensitive then "Sensitive"
      else Printf.sprintf "%S" value.Exec_http.hv_bytes
    in
    Printf.sprintf "%s: %s"
      (Codex_toml.rust_debug_string (String.lowercase_ascii name))
      value_text
  in
  "{" ^ String.concat ", " (List.map render entries) ^ "}"

let precision20_remaining_long_tail =
  [ "sort_unstable equal-name gauge order (stable here)";
    "ExitStatus stopped/raw and Windows Display wording";
    "HeaderMap Debug exact spacing/quoting vs http crate";
    "HeaderValue::from_str leading/trailing OWS handling \
     (no trim modelled, matching Exec_http body)" ]
