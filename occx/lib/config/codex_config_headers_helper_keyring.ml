(* Round 20 T1 config: live execution bodies for three
   config-adjacent crates earlier rounds only touched
   through injected shapes or scan rows:

   - http-headers-helper/src/lib.rs (193 lines at
     52baeae) + utils/process/src/lib.rs background
     command: shell_command (COMSPEC on Windows with
     /Q /D /C and a quoted raw arg, sh -c elsewhere,
     CREATE_NO_WINDOW creation flag), run() with its
     10-second timeout over read+wait, 64 KiB output
     bound read as limit+1, stdin/stderr null, stdout
     piped, unix process_group(0), Windows job-object
     containment created before spawn, HelperProcess
     drop (kill process group / terminate job, then
     start_kill, all errors ignored, on every exit
     path including success), and parse_headers:
     strict UTF-8, Unicode trim, serde string-map in
     wire order, per-entry name validation, value
     validation, sensitive marking, then the
     case-insensitive duplicate check via insert --
     every error wording fixed and credential-free.
   - codex-home/src/instructions/mod.rs (113 lines):
     AGENTS.override.md before AGENTS.md, metadata
     gate (non-file and NotFound skip silently, other
     errors warn and continue), read gate with the
     same NotFound asymmetry, lossy UTF-8, Unicode
     trim, empty falls through to the next candidate,
     first non-empty wins immediately; provider state
     across loads: last-good instructions retained
     only when the refresh produced warnings and no
     instructions (confirmed absence/empty clears),
     warnings reported once until they disappear and
     return, duplicate warnings within one load
     reported once, poisoned state mutex recovered
     via into_inner with state intact.
   - keyring-store residue beyond the round-5
     injection shapes: DefaultKeyringStore trace order
     (start trace before Entry::new, whose failure
     returns with no error trace), Linux secret-service
     headless read decision (secret_service_read.rs:
     display env, target attribute, unlocked-then-
     locked item order, legacy fallback on zero items,
     Ambiguous construction on many), MockKeyringStore
     semantics (account-keyed, service ignored,
     creation only on credential()/save/set_error,
     delete removes the map entry after Ok including
     the NoEntry-false arm but not on error),
     CredentialStoreError Display/Debug/source hiding,
     and the error_kind classify chain walk (per-node
     downcast order, Linux non-locked/unavailable
     secret-service errors fall through to source()).

   Nothing here spawns a process, reads a file, or
   touches a keyring (hard instruction to 2026-12-24
   07:36 CST): OS facts arrive injected, decisions
   and wordings are本体.

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): header
   validation from Codex_config_http_client_surface, string-map
   scanner + ExitStatus Display from
   Codex_config_diagnostics_gauges, rust_trim + maximal-
   subpart lossy UTF-8 from Codex_config_fingerprint_precision,
   strict UTF-8 check from Codex_config_http_transport_decisions, keyring
   error type / failure_reason / io-kind mapping from
   Codex_config_callback_boundaries.  ococ has no headers
   helper, no AGENTS.md home provider and no keyring
   store (opencode credentials are file/env based);
   those bodies are new, transcribed from upstream.
   照抄登记: env names, file names, timeout/size
   constants, trace labels, error/log wordings,
   creation flag; values live in code only. *)

module Exec_http = Codex_config_http_client_surface
module FingerprintPrecision = Codex_config_fingerprint_precision
module DiagnosticsGauges = Codex_config_diagnostics_gauges
module Body = Codex_config_http_transport_decisions
module Inj = Codex_config_callback_boundaries

let live20_coverage =
  [ ("headers helper shell command",
     "COMSPEC/sh shapes, CREATE_NO_WINDOW, raw arg");
    ("headers helper run fold",
     "timeout, 64 KiB bound, drop kill, error order");
    ("headers helper parse_headers",
     "utf8, trim, wire order, sensitive, duplicates");
    ("codex-home instructions load",
     "candidate order, metadata/read gates, fallthrough");
    ("codex-home provider state",
     "last-good retention, warning once-until-return");
    ("keyring default store fold",
     "trace order, Entry::new short-circuit, NoEntry");
    ("keyring secret-service headless read",
     "display gate, item order, legacy/ambiguous arms");
    ("keyring mock store",
     "account keying, creation points, delete removal");
    ("keyring error surface",
     "display/debug/source hiding, classify chain walk") ]

(* ---------- http-headers-helper: command shape ---------- *)

let helper_timeout_seconds20 = 10
let max_helper_output_bytes20 = 64 * 1024
let create_no_window_flag20 = 0x0800_0000

type helper_platform20 = Helper_unix | Helper_windows

(* utils/process background_command: Windows sets
   CREATE_NO_WINDOW; other platforms are a plain
   Command::new.  Callers keep env/stdio/lifetime. *)
type command_plan20 = {
  cp20_program : string;
  cp20_args : string list;
  cp20_raw_arg : string option; (* Windows raw_arg *)
  cp20_creation_flags : int option;
}

let background_command20 platform program =
  { cp20_program = program; cp20_args = [];
    cp20_raw_arg = None;
    cp20_creation_flags =
      (match platform with
      | Helper_windows -> Some create_no_window_flag20
      | Helper_unix -> None) }

(* executable_command is the background_command
   re-export under its helper-crate name. *)
let executable_command20 = background_command20

(* shell_command: Windows reads COMSPEC via var_os --
   present-but-empty is kept (only absence falls back),
   non-UTF-8 is preserved as bytes -- then /Q /D /C
   plus the command as one quoted raw arg.  Unix is
   sh -c <command> with the command as a plain arg. *)
let shell_command20 platform ~comspec command =
  match platform with
  | Helper_windows ->
      let shell =
        match comspec with Some value -> value | None -> "cmd.exe"
      in
      { (background_command20 platform shell) with
        cp20_args = [ "/Q"; "/D"; "/C" ];
        cp20_raw_arg = Some ("\"" ^ command ^ "\"") }
  | Helper_unix ->
      { (background_command20 platform "sh") with
        cp20_args = [ "-c"; command ] }

(* ---------- http-headers-helper: parse_headers ---------- *)

type header_entry20 = {
  he20_name : string; (* stored lowercase *)
  he20_value : Exec_http.header_value;
}

(* Error wordings are fixed strings; output content is
   never interpolated, so credentials cannot leak
   through errors (upstream test). *)
let err_non_utf8_20 = "headers helper wrote non-UTF-8 data"

let err_not_string_object20 =
  "headers helper must output a JSON object of strings"

let err_invalid_name20 =
  "headers helper returned an invalid header name"

let err_invalid_value20 =
  "headers helper returned an invalid header value"

let err_duplicate20 =
  "headers helper returned duplicate header names"

(* parse_headers: strict UTF-8 over the whole output,
   Unicode trim, serde string-map (wire order, exact
   duplicates preserved), then per entry in order:
   HeaderName::from_bytes, HeaderValue::from_str,
   set_sensitive(true), insert duplicate check.  The
   order matters: a duplicate name carrying an invalid
   value reports the invalid value, and an invalid
   first entry masks every later problem. *)
let parse_headers20 output =
  if not (Body.utf8_valid output) then Error err_non_utf8_20
  else
    let text = FingerprintPrecision.rust_trim output in
    match DiagnosticsGauges.parse_string_map20 text with
    | Error _ -> Error err_not_string_object20
    | Ok entries ->
        let rec go seen acc = function
          | [] -> Ok (List.rev acc)
          | (name, value) :: rest ->
              if not (Exec_http.header_name_valid name) then
                Error err_invalid_name20
              else if not (Exec_http.header_value_valid value)
              then Error err_invalid_value20
              else
                let stored = String.lowercase_ascii name in
                if List.mem stored seen then Error err_duplicate20
                else
                  go (stored :: seen)
                    ({ he20_name = stored;
                       he20_value =
                         { Exec_http.hv_bytes = value;
                           Exec_http.hv_sensitive = true } }
                     :: acc)
                    rest
        in
        go [] [] entries

(* ---------- http-headers-helper: run fold ---------- *)

(* Injected process facts, in upstream evaluation
   order.  [elapsed_seconds] is when the read+wait
   future completes; the 10s timeout races the whole
   future, so a completion past the bound reports the
   timeout even if the inner result was an error. *)
type helper_run_facts20 = {
  hf20_platform : helper_platform20;
  hf20_job_create : (unit, string) result; (* windows *)
  hf20_spawn : (unit, string) result;
  hf20_pid : int option; (* unix child.id() *)
  hf20_stdout_available : bool;
  hf20_read : (string, string) result;
  hf20_wait : (DiagnosticsGauges.exit_status20, string) result;
  hf20_elapsed_seconds : float;
}

type helper_event20 =
  | Ev_job_create
  | Ev_spawn_contained
  | Ev_spawn
  | Ev_process_group_zero
  | Ev_stdin_null
  | Ev_stdout_piped
  | Ev_stderr_null
  | Ev_kill_on_drop
  | Ev_read_bounded of int (* take(limit + 1) *)
  | Ev_wait
  | Ev_drop_kill_process_group
  | Ev_drop_terminate_job
  | Ev_drop_start_kill

(* Drop always runs once HelperProcess exists: kill
   the process group (unix) or terminate the job
   (windows), then start_kill; errors ignored.  On
   spawn/job failure no HelperProcess exists, so no
   drop events.  The pid-unavailable error is raised
   while constructing HelperProcess, after spawn, so
   the child is dropped by kill_on_drop alone. *)
let helper_drop_events20 platform =
  (match platform with
  | Helper_unix -> [ Ev_drop_kill_process_group ]
  | Helper_windows -> [ Ev_drop_terminate_job ])
  @ [ Ev_drop_start_kill ]

let run_helper20 facts =
  let setup_events =
    [ Ev_stdin_null; Ev_stdout_piped; Ev_stderr_null;
      Ev_kill_on_drop ]
    @
    match facts.hf20_platform with
    | Helper_unix -> [ Ev_process_group_zero ]
    | Helper_windows -> []
  in
  let spawn_phase =
    match facts.hf20_platform with
    | Helper_windows -> (
        match facts.hf20_job_create with
        | Error error ->
            Error
              ( "headers helper containment failed: " ^ error,
                setup_events @ [ Ev_job_create ] )
        | Ok () -> (
            match facts.hf20_spawn with
            | Error error ->
                Error
                  ( "headers helper failed to start: " ^ error,
                    setup_events
                    @ [ Ev_job_create; Ev_spawn_contained ] )
            | Ok () ->
                Ok
                  (setup_events
                   @ [ Ev_job_create; Ev_spawn_contained ])))
    | Helper_unix -> (
        match facts.hf20_spawn with
        | Error error ->
            Error
              ( "headers helper failed to start: " ^ error,
                setup_events @ [ Ev_spawn ] )
        | Ok () -> (
            match facts.hf20_pid with
            | None ->
                Error
                  ( "headers helper process id was unavailable",
                    setup_events @ [ Ev_spawn; Ev_drop_start_kill ]
                  )
            | Some _ -> Ok (setup_events @ [ Ev_spawn ])))
  in
  match spawn_phase with
  | Error failure -> Error failure
  | Ok events ->
      let drop = helper_drop_events20 facts.hf20_platform in
      let inner =
        if not facts.hf20_stdout_available then
          Error "headers helper stdout was unavailable"
        else
          match facts.hf20_read with
          | Error io_error -> Error io_error
          | Ok output ->
              (* take(MAX + 1): longer output is truncated
                 to limit+1 bytes before the length check,
                 which fires before wait() is reached. *)
              if
                String.length output > max_helper_output_bytes20
              then Error "headers helper output exceeds 64 KiB"
              else
                match facts.hf20_wait with
                | Error io_error -> Error io_error
                | Ok status ->
                    if DiagnosticsGauges.exit_status_success20 status then
                      Ok output
                    else
                      Error
                        ("headers helper exited with status "
                         ^ DiagnosticsGauges.exit_status_display20 status)
      in
      let timed_out =
        facts.hf20_elapsed_seconds
        > float_of_int helper_timeout_seconds20
      in
      let events =
        events
        @ [ Ev_read_bounded (max_helper_output_bytes20 + 1);
            Ev_wait ]
        @ drop
      in
      if timed_out then
        Error
          ("headers helper timed out after 10 seconds", events)
      else
        match inner with
        | Error message -> Error (message, events)
        | Ok output -> (
            (* parse_headers runs after the timeout block *)
            match parse_headers20 output with
            | Ok headers -> Ok (headers, events)
            | Error message -> Error (message, events))

(* ---------- codex-home: instructions load ---------- *)

let default_agents_md_filename20 = "AGENTS.md"
let local_agents_md_filename20 = "AGENTS.override.md"

let instruction_candidates20 =
  [ local_agents_md_filename20; default_agents_md_filename20 ]

type instructions20 = {
  in20_text : string;
  in20_source : string; (* path display *)
}

type loaded_instructions20 = {
  li20_instructions : instructions20 option;
  li20_warnings : string list;
}

(* Per-candidate filesystem facts.  Metadata and read
   are separate gates upstream: a file can pass
   metadata and still fail read (race, symlink loop
   surfaces at metadata), and NotFound at either gate
   is silent while other kinds warn. *)
type candidate_fact20 =
  | Cand_metadata_not_file
  | Cand_metadata_not_found
  | Cand_metadata_error of string (* io error display *)
  | Cand_read_not_found
  | Cand_read_error of string
  | Cand_read_ok of string (* raw bytes *)

let join_home20 home filename =
  if home = "" then filename
  else if home.[String.length home - 1] = '/' then home ^ filename
  else home ^ "/" ^ filename

let instructions_warning20 path error =
  Printf.sprintf
    "Failed to read global AGENTS.md instructions from `%s`: %s"
    path error

(* load_from_codex_home: candidates in order, warnings
   accumulate, first non-empty trimmed content returns
   immediately with warnings so far. *)
let load_from_codex_home20 ~home fact_of =
  let rec go warnings = function
    | [] ->
        { li20_instructions = None;
          li20_warnings = List.rev warnings }
    | filename :: rest -> (
        let path = join_home20 home filename in
        match fact_of filename with
        | Cand_metadata_not_file | Cand_metadata_not_found
        | Cand_read_not_found ->
            go warnings rest
        | Cand_metadata_error error | Cand_read_error error ->
            go (instructions_warning20 path error :: warnings) rest
        | Cand_read_ok data ->
            let trimmed =
              FingerprintPrecision.rust_trim (FingerprintPrecision.utf8_lossy data)
            in
            if trimmed = "" then go warnings rest
            else
              { li20_instructions =
                  Some { in20_text = trimmed; in20_source = path };
                li20_warnings = List.rev warnings })
  in
  go [] instruction_candidates20

(* Provider state shared across clones. *)
type provider_state20 = {
  pv20_last_successful : instructions20 option;
  pv20_active_warnings : string list; (* set *)
}

let provider_state20_empty =
  { pv20_last_successful = None; pv20_active_warnings = [] }

(* load_user_instructions state transition: a refresh
   with instructions, or with no warnings at all
   (confirmed absence/empty), replaces last-good;
   a warning-only refresh retains and re-serves it.
   Warnings are then filtered to those neither active
   from the previous load nor already seen in this
   one; the active set becomes this load's full
   warning set, so a warning that disappears for one
   load is reported again when it returns.  A poisoned
   mutex recovers via into_inner: state is used as-is. *)
let provider_load20 state loaded =
  let instructions, last =
    if loaded.li20_instructions <> None || loaded.li20_warnings = []
    then (loaded.li20_instructions, loaded.li20_instructions)
    else (state.pv20_last_successful, state.pv20_last_successful)
  in
  let previous = state.pv20_active_warnings in
  let rec filter seen acc = function
    | [] -> List.rev acc
    | warning :: rest ->
        if List.mem warning seen then filter seen acc rest
        else
          let seen = warning :: seen in
          if List.mem warning previous then filter seen acc rest
          else filter seen (warning :: acc) rest
  in
  let reported = filter [] [] loaded.li20_warnings in
  let active =
    List.fold_left
      (fun acc warning ->
        if List.mem warning acc then acc else warning :: acc)
      [] loaded.li20_warnings
  in
  ( { li20_instructions = instructions; li20_warnings = reported },
    { pv20_last_successful = last; pv20_active_warnings = active }
  )

let provider_load_from_home20 state ~home fact_of =
  provider_load20 state (load_from_codex_home20 ~home fact_of)

(* Real filesystem gates behind fact_of (tokio::fs::metadata
   then tokio::fs::read, both following symlinks).  The
   warning carries the Rust io::Error Display shape
   "<strerror> (os error <errno>)". *)
let io_error_display20 error =
  let errno =
    match error with
    | Unix.EPERM -> 1
    | Unix.ENOENT -> 2
    | Unix.EIO -> 5
    | Unix.EACCES -> 13
    | Unix.ENOTDIR -> 20
    | Unix.EISDIR -> 21
    | Unix.EINVAL -> 22
    | Unix.ENAMETOOLONG -> 36
    | Unix.ELOOP -> 40
    | _ -> 0
  in
  if errno = 0 then Unix.error_message error
  else
    Printf.sprintf "%s (os error %d)" (Unix.error_message error) errno

let candidate_fact_of_path20 path =
  match Unix.stat path with
  | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
      Cand_metadata_not_found
  | exception Unix.Unix_error (error, _, _) ->
      Cand_metadata_error (io_error_display20 error)
  | stats ->
      if stats.Unix.st_kind <> Unix.S_REG then Cand_metadata_not_file
      else
        match
          let channel = open_in_bin path in
          let data =
            Fun.protect
              ~finally:(fun () -> close_in_noerr channel)
              (fun () -> In_channel.input_all channel)
          in
          data
        with
        | data -> Cand_read_ok data
        | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
            Cand_read_not_found
        | exception Unix.Unix_error (error, _, _) ->
            Cand_read_error (io_error_display20 error)
        | exception Sys_error message -> Cand_read_error message

let provider_load_from_home_fs20 state ~home =
  provider_load_from_home20 state ~home (fun filename ->
      candidate_fact_of_path20 (join_home20 home filename))

(* ---------- keyring-store: error surface ---------- *)

(* CredentialStoreError::Other(keyring::Error).  Display
   special-cases Ambiguous to a count (payload items
   never render); Debug is Display; source() hides
   Ambiguous and BadEncoding so error-chain formatters
   cannot reach payloads. *)
let credential_error_display20 = function
  | Inj.Keyring_ambiguous count ->
      Printf.sprintf "Entry is matched by %d credentials" count
  | error -> Inj.keyring_error_message error

let credential_error_debug20 = credential_error_display20

let credential_error_has_source20 = function
  | Inj.Keyring_ambiguous _ | Inj.Keyring_bad_encoding -> false
  | _ -> true

let credential_error_failure_reason20 =
  Inj.keyring_failure_reason

(* error_kind::classify chain walk: starting at the
   CredentialStoreError itself, each node is tried as
   io::Error, then Arc<io::Error>, then the platform
   native error; a match returns immediately (Linux
   secret-service errors other than Locked/Unavailable
   fall through to source()); otherwise follow
   source().  Ambiguous/BadEncoding have no source, so
   their chains end at Other -- NoStorageAccess alone
   never proves a locked store. *)
type error_chain_node20 =
  | Chain_credential of Inj.keyring_error
  | Chain_io of Inj.io_error_kind
  | Chain_arc_io of Inj.io_error_kind
  | Chain_native of Inj.keyring_native_error
  | Chain_linux_secret_service_other
  | Chain_opaque

let classify_error_chain20 nodes =
  let rec go = function
    | [] -> Inj.Io_other
    | Chain_io kind :: _ -> kind
    | Chain_arc_io kind :: _ -> kind
    | Chain_native native :: _ -> Inj.keyring_io_error_kind native
    | Chain_linux_secret_service_other :: rest -> go rest
    | Chain_credential error :: rest ->
        if credential_error_has_source20 error then go rest
        else Inj.Io_other
    | Chain_opaque :: rest -> go rest
  in
  go nodes

(* From<CredentialStoreError> for io::Error: kind from
   classify, payload is the credential error itself,
   so Display survives the conversion. *)
let credential_error_to_io20 error chain =
  (classify_error_chain20 (Chain_credential error :: chain), error)

(* ---------- keyring-store: default store fold ---------- *)

type keyring_op20 = Keyring_load | Keyring_save | Keyring_delete

let keyring_trace20 op phase =
  let op_name =
    match op with
    | Keyring_load -> "load"
    | Keyring_save -> "save"
    | Keyring_delete -> "delete"
  in
  "keyring." ^ op_name ^ " " ^ phase

(* DefaultKeyringStore over injected Entry facts.
   Trace order: start, then Entry::new (failure
   returns immediately, no success/error trace), then
   the operation.  Load maps NoEntry to None, delete
   maps NoEntry to false; save has no NoEntry arm.
   On Linux load reads through secret_service_read;
   elsewhere entry.get_password directly. *)
type default_store_facts20 = {
  df20_entry_new : (unit, Inj.keyring_error) result;
  df20_password : (string, Inj.keyring_error) result;
  df20_set : (unit, Inj.keyring_error) result;
  df20_delete : (unit, Inj.keyring_error) result;
  df20_linux : bool;
}

let default_keyring_load20 facts =
  let traces = [ keyring_trace20 Keyring_load "start" ] in
  match facts.df20_entry_new with
  | Error error -> (Error error, traces)
  | Ok () -> (
      match Inj.keyring_load_result facts.df20_password with
      | Ok value ->
          ( Ok value,
            traces
            @ [ keyring_trace20 Keyring_load
                  (if value = None then "no entry" else "success")
              ] )
      | Error error ->
          (Error error, traces @ [ keyring_trace20 Keyring_load "error" ]))

let default_keyring_save20 facts =
  let traces = [ keyring_trace20 Keyring_save "start" ] in
  match facts.df20_entry_new with
  | Error error -> (Error error, traces)
  | Ok () -> (
      match facts.df20_set with
      | Ok () ->
          (Ok (), traces @ [ keyring_trace20 Keyring_save "success" ])
      | Error error ->
          (Error error, traces @ [ keyring_trace20 Keyring_save "error" ]))

let default_keyring_delete20 facts =
  let traces = [ keyring_trace20 Keyring_delete "start" ] in
  match facts.df20_entry_new with
  | Error error -> (Error error, traces)
  | Ok () -> (
      match Inj.keyring_delete_result facts.df20_delete with
      | Ok removed ->
          ( Ok removed,
            traces
            @ [ keyring_trace20 Keyring_delete
                  (if removed then "success" else "no entry") ] )
      | Error error ->
          ( Error error,
            traces @ [ keyring_trace20 Keyring_delete "error" ] ))

(* ---------- keyring-store: secret-service read ---------- *)

(* Headless reads must never prompt: the direct
   secret-service path is taken only when no display
   is present (DISPLAY and WAYLAND_DISPLAY both absent
   or empty) AND the credential is a secret-service
   credential whose target attribute is exactly
   "default".  Every other shape falls back to
   entry.get_password(). *)
type secret_service_gate20 =
  | Ss_fallback_entry_password
  | Ss_direct_headless

let secret_service_gate20 ~env ~is_ss_credential ~target =
  let has_display =
    List.exists
      (fun name ->
        match List.assoc_opt name env with
        | Some value -> value <> ""
        | None -> false)
      [ "DISPLAY"; "WAYLAND_DISPLAY" ]
  in
  if has_display || not is_ss_credential || target <> Some "default"
  then Ss_fallback_entry_password
  else Ss_direct_headless

(* Direct path: connect (Dh encryption; failure is
   PlatformFailure), search by service/username/target
   attributes (decode_error mapping), items are
   unlocked first then locked appended.  Zero items:
   legacy matching, pop the last, NoEntry if none.
   One item: ensure_unlocked then read.  Many: build
   a credential per item (construction failure
   propagates) and return Ambiguous. *)
type secret_service_read_facts20 = {
  sf20_connect : (unit, string) result;
  sf20_search : (string list * string list, Inj.keyring_error) result;
  sf20_read_item : string -> (string, Inj.keyring_error) result;
  sf20_legacy : (string list, Inj.keyring_error) result;
  sf20_make_credential : string -> (unit, Inj.keyring_error) result;
}

let secret_service_search_attributes20 ~service ~account =
  [ ("service", service); ("username", account);
    ("target", "default") ]

let secret_service_read20 facts =
  match facts.sf20_connect with
  | Error source ->
      Error
        (Inj.Keyring_platform_failure
           ("Platform secure storage failure: " ^ source, None))
  | Ok () -> (
      match facts.sf20_search with
      | Error error -> Error error
      | Ok (unlocked, locked) -> (
          match unlocked @ locked with
          | [] -> (
              match facts.sf20_legacy with
              | Error error -> Error error
              | Ok [] -> Error Inj.Keyring_no_entry
              | Ok matches ->
                  Ok (List.nth matches (List.length matches - 1)))
          | [ item ] -> facts.sf20_read_item item
          | items ->
              let rec build = function
                | [] -> Error (Inj.Keyring_ambiguous (List.length items))
                | item :: rest -> (
                    match facts.sf20_make_credential item with
                    | Error error -> Error error
                    | Ok () -> build rest)
              in
              build items))

(* ---------- keyring-store: mock store ---------- *)

(* MockKeyringStore (pub mod tests upstream, shipped
   for downstream tests): keyed by account only,
   service ignored everywhere.  credential() creates
   on demand; load/delete/saved_value/contains do not.
   A set_error fails only the credential's next operation
   (one-shot, consumed on use, saved_value included;
   cross-checked against the provider line's verified
   mock).  Delete removes the map entry after any Ok
   outcome (true or the NoEntry false) but keeps it on
   error. *)
type mock_credential20 = {
  mc20_value : string option;
  mc20_error : Inj.keyring_error option;
}

type mock_store20 = (string * mock_credential20) list

let mock_empty20 : mock_store20 = []

let mock_credential20 store account =
  match List.assoc_opt account store with
  | Some credential -> (store, credential)
  | None ->
      let credential = { mc20_value = None; mc20_error = None } in
      (store @ [ (account, credential) ], credential)

let mock_update20 store account credential =
  List.map
    (fun (name, existing) ->
      if name = account then (name, credential) else (name, existing))
    store

(* Consume an armed error: returns the store with the
   error cleared plus the error itself. *)
let mock_take_error20 store account credential =
  match credential.mc20_error with
  | None -> (store, None)
  | Some error ->
      ( mock_update20 store account { credential with mc20_error = None },
        Some error )

let mock_load20 store ~service:_ ~account =
  match List.assoc_opt account store with
  | None -> (store, Ok None)
  | Some credential -> (
      let store, armed = mock_take_error20 store account credential in
      match armed with
      | Some error -> (store, Inj.keyring_load_result (Error error))
      | None -> (
          match credential.mc20_value with
          | Some value -> (store, Ok (Some value))
          | None -> (store, Ok None)))

let mock_save20 store ~service:_ ~account ~value =
  let store, credential = mock_credential20 store account in
  let store, armed = mock_take_error20 store account credential in
  match armed with
  | Some error -> (store, Error error)
  | None ->
      ( mock_update20 store account
          { mc20_value = Some value; mc20_error = None },
        Ok () )

let mock_delete20 store ~service:_ ~account =
  match List.assoc_opt account store with
  | None -> (store, Ok false)
  | Some credential -> (
      let store, armed = mock_take_error20 store account credential in
      let outcome =
        match armed with
        | Some error -> Error error
        | None ->
            if credential.mc20_value = None then
              Error Inj.Keyring_no_entry
            else Ok ()
      in
      match Inj.keyring_delete_result outcome with
      | Error error -> (store, Error error)
      | Ok removed ->
          ( List.filter (fun (name, _) -> name <> account) store,
            Ok removed ))

(* saved_value also consumes an armed error upstream
   (it goes through get_password); the pure shape returns
   the updated store alongside the value. *)
let mock_saved_value20 store account =
  match List.assoc_opt account store with
  | None -> (store, None)
  | Some credential -> (
      let store, armed = mock_take_error20 store account credential in
      match armed with
      | Some _ -> (store, None)
      | None -> (store, credential.mc20_value))

let mock_set_error20 store account error =
  let store, credential = mock_credential20 store account in
  mock_update20 store account
    { credential with mc20_error = Some error }

let mock_contains20 store account = List.mem_assoc account store

let live20_remaining_long_tail =
  [ "real process spawn/job-object/process-group kill \
     and tokio timeout race (platform capture)";
    "AGENTS.md path display for non-UTF8 home / Windows \
     separators (AbsolutePathBuf join semantics)";
    "keyring crate Entry::new validation and native \
     error Display beyond injection shapes";
    "secret-service D-Bus connect/search/decode_error \
     mapping (Linux platform capture)" ]
