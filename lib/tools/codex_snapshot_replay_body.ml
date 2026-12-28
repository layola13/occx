(* Shell-snapshot credential/replay live body semantics
   (tools side, round 14): prepare_snapshot_credentials,
   the exec-server snapshot cache/capture/replay bodies,
   and core snapshot cleanup/restore decision shapes.
   Transcribed 1:1 as pure steps over injected results
   (credential virtualization, env-policy filtering, CST
   parsing, process/FS effects are injected); nothing is
   spawned, sourced or written here (hard rule to
   2026-12-24 07:36 CST).

   Upstream, by section:
   1. shell-command/src/shell_snapshot_credentials.rs.
   2. exec-server/src/shell_snapshot{,_credentials,_file,
      _process}.rs.
   3. core/src/shell_snapshot.rs constants, cleanup and
      ShellSnapshotFile restore decisions.

   ococ reuse: Codex_shell_snapshot_body capture/render/
   restore + Codex_shell_snapshot_literals literal walk +
   Codex_shell_spawn_environment env names/non-inheritable rule,
   reused unchanged. *)

module Body = Codex_shell_snapshot_body
module Literals = Codex_shell_snapshot_literals
module Spawn_env = Codex_shell_spawn_environment

open Body

type env_map = (string * string) list

let env_get env key = List.assoc_opt key env
let env_mem env key = List.mem_assoc key env

let env_set env key value =
  (key, value) :: List.remove_assoc key env

let env_remove env key = List.remove_assoc key env

(* ============================================================ *)
(* 1. prepare_snapshot_credentials                              *)
(* ============================================================ *)

type snapshot_credential_environment = {
  original : env_map;
  restored : env_map;
  configured : env_map;
  discovered : env_map;
  allowed : env_map;
  is_allowed_unset : string -> bool;
  brokered_keys : string list;
  brokered_alias_keys : string list;
  allowed_brokered_keys : string list;
}

type prepared_snapshot = {
  script : string;
  aliases : env_map;
  rejected_alias_keys : string list;
}

(* Credential policy is applied before rendering. A
   rejected capture produces no script, including when
   executable source reconstructs a credential through
   shell quoting (the literal-words sweep at the end).
   virtualize_text mutates its argument to the brokered
   (dummy) form and returns false when the text cannot
   be safely virtualized. *)
let prepare_snapshot_credentials ~parse_shell captured environment
    virtualize_text =
  let original = environment.original in
  let restored = environment.restored in
  let configured = environment.configured in
  let discovered = environment.discovered in
  let allowed = environment.allowed in
  let brokered_keys = environment.brokered_keys in
  let brokered_alias_keys = environment.brokered_alias_keys in
  let allowed_brokered_keys = environment.allowed_brokered_keys in
  let real_credential_value key =
    match env_get restored key with
    | Some _ as v -> v
    | None -> env_get configured key
  in
  (* credential_aliases: original vars (not themselves
     brokered/alias keys, valid shell names) whose value
     equals or contains a real credential or a dummy.
     Containment of a short (<16) span needs confirmation:
     for real values, the discovered dummy form must
     differ and contain the dummy; for dummies, replacing
     dummy->real then virtualizing must reproduce the
     discovered form exactly. *)
  let credential_aliases = ref [] in
  List.iter
    (fun (key, value) ->
      if
        (not (List.mem key brokered_keys))
        && not (List.mem key brokered_alias_keys)
      then
        let credential_keys =
          List.filter
            (fun credential_key ->
              let real_match =
                match real_credential_value credential_key with
                | None -> false
                | Some real ->
                    value = real
                    || contains_sub value real
                       && (String.length real >= 16
                          || (match env_get discovered credential_key with
                             | None -> false
                             | Some dummy -> (
                                 match env_get discovered key with
                                 | None -> false
                                 | Some virtualized ->
                                     virtualized <> value
                                     && contains_sub virtualized dummy)))
              in
              let dummy_match =
                List.exists
                  (fun dummy_opt ->
                    match dummy_opt with
                    | None -> false
                    | Some dummy ->
                        dummy <> ""
                        && (value = dummy
                           || contains_sub value dummy
                              && (String.length dummy >= 16
                                 || (match
                                       real_credential_value credential_key
                                     with
                                    | None -> false
                                    | Some real ->
                                        let restored_text =
                                          ref
                                            (replace_all value ~from:dummy
                                               ~to_:real)
                                        in
                                        !restored_text <> value
                                        && virtualize_text restored_text
                                        && env_get discovered key
                                           = Some !restored_text))))
                  [ env_get original credential_key;
                    env_get discovered credential_key ]
              in
              real_match || dummy_match)
            brokered_keys
        in
        if credential_keys <> [] && is_valid_shell_variable_name key then
          credential_aliases := (key, credential_keys) :: !credential_aliases)
    original;
  (* credential_alias_assignment: split value at the
     earliest dummy occurrence (ties: first credential
     key in list order wins via min_by_key stability),
     emitting literal/credential parts; normalized is the
     value with dummies replaced by the allowed form.
     The allowed key is the credential key itself when
     allowed, else an allowed key with the same real
     value. Missing dummy/real/allowed/normalized piece
     rejects (None). *)
  let credential_alias_assignment value credential_keys =
    let rec go remaining parts normalized =
      if remaining = "" then Some (List.rev parts, normalized)
      else
        let candidates =
          List.filter_map
            (fun credential_key ->
              match env_get discovered credential_key with
              | None -> None
              | Some dummy ->
                  if dummy = "" then None
                  else
                    match real_credential_value credential_key with
                    | None -> None
                    | Some real ->
                        let allowed_key =
                          if List.mem credential_key allowed_brokered_keys
                          then Some credential_key
                          else
                            List.find_opt
                              (fun ak ->
                                real_credential_value ak = Some real)
                              allowed_brokered_keys
                        in
                        (match allowed_key with
                        | None -> None
                        | Some ak -> (
                            match find_sub remaining dummy with
                            | None -> None
                            | Some index -> Some (index, ak, dummy))))
            credential_keys
        in
        match candidates with
        | [] ->
            Some
              ( List.rev (Value_literal remaining :: parts),
                normalized ^ remaining )
        | first :: rest ->
            let index, credential_key, dummy =
              List.fold_left
                (fun ((bi, _, _) as best) ((i, _, _) as cand) ->
                  if i < bi then cand else best)
                first rest
            in
            let parts, normalized =
              if index <> 0 then
                ( Value_literal (String.sub remaining 0 index) :: parts,
                  normalized ^ String.sub remaining 0 index )
              else (parts, normalized)
            in
            (match env_get allowed credential_key with
            | None -> None
            | Some allowed_value ->
                go
                  (String.sub remaining
                     (index + String.length dummy)
                     (String.length remaining - index
                      - String.length dummy))
                  (Value_credential credential_key :: parts)
                  (normalized ^ allowed_value))
    in
    go value [] ""
  in
  let credential_alias_is_allowed credential_keys =
    List.for_all
      (fun credential_key ->
        match real_credential_value credential_key with
        | None -> false
        | Some real ->
            List.exists
              (fun ak -> real_credential_value ak = Some real)
              allowed_brokered_keys)
      credential_keys
  in
  let is_disallowed_credential_alias key =
    match env_get original key with
    | None -> false
    | Some value ->
        let virtualized = ref value in
        not (virtualize_text virtualized)
  in
  let alias_values = ref [] in
  let rejected_alias_keys = ref [] in
  let invalid_export = ref false in
  let bail = ref false in
  let exports = ref [] in
  let declaration_prefix line =
    match split_once line "=" with
    | Some (prefix, _) -> prefix
    | None -> trim line
  in
  let array_binding line key array =
    (* line[..span.start].strip_suffix('=') *)
    let before = String.sub line 0 array.span_start in
    if ends_with ~suffix:"=" before then
      Some
        (Render_array_binding
           { key;
             declaration =
               String.sub before 0 (String.length before - 1);
             suffix =
               String.sub line array.span_end
                 (String.length line - array.span_end) })
    else None
  in
  List.iter
    (fun export ->
      if not !bail then begin
        let line = export.source in
        let key = export.key in
        if
          ((not (env_mem allowed key))
           && (env_mem original key
              || not (environment.is_allowed_unset key)))
          || List.mem key brokered_keys
        then ()
        else if
          env_mem configured key
          && (match export.value with
             | Export_tied_array _ -> true
             | _ -> false)
        then begin
          let array =
            match export.value with
            | Export_tied_array a -> a
            | _ -> assert false
          in
          match env_get allowed key with
          | None -> bail := true
          | Some value ->
              let virtualized = ref value in
              if
                (not (virtualize_text virtualized))
                || !virtualized <> value
              then begin
                invalid_export := true;
                exports := Render_captured line :: !exports
              end
              else begin
                if List.mem_assoc key !credential_aliases then begin
                  credential_aliases :=
                    List.remove_assoc key !credential_aliases;
                  alias_values := env_set !alias_values key value
                end;
                (* An explicit scalar override replaces
                   captured elements, not the binding. *)
                match array_binding line key array with
                | None -> bail := true
                | Some e -> exports := e :: !exports
              end
        end
        else if is_disallowed_credential_alias key then ()
        else if List.mem key brokered_alias_keys then begin
          (* Source-less aliases keep their live scalar
             value, including explicit unsets. *)
          match export.value with
          | Export_tied_array array -> (
              match array_binding line key array with
              | None -> bail := true
              | Some e -> exports := e :: !exports)
          | Export_plain | Export_unparsed_array -> ()
        end
        else if List.mem_assoc key !credential_aliases then begin
          let credential_keys = List.assoc key !credential_aliases in
          credential_aliases := List.remove_assoc key !credential_aliases;
          if not (credential_alias_is_allowed credential_keys) then
            rejected_alias_keys := key :: !rejected_alias_keys
          else
            match env_get allowed key with
            | None -> bail := true
            | Some allowed_value -> (
                match
                  credential_alias_assignment allowed_value credential_keys
                with
                | None -> bail := true
                | Some (assignment, value) -> (
                    alias_values := env_set !alias_values key value;
                    match export.value with
                    | Export_tied_array array ->
                        let scalar =
                          String.concat array.separator array.values
                        in
                        (* Never replay a known credential
                           crossing array-element boundaries. *)
                        let crosses_element =
                          List.exists
                            (fun credential_key ->
                              List.exists
                                (fun credential_opt ->
                                  match credential_opt with
                                  | None -> false
                                  | Some credential ->
                                      credential <> ""
                                      &&
                                      let rec scan start =
                                        if
                                          start + String.length credential
                                          > String.length scalar
                                        then false
                                        else if
                                          String.sub scalar start
                                            (String.length credential)
                                          = credential
                                        then
                                          let rec contained offset = function
                                            | [] -> false
                                            | v :: rest ->
                                                (offset <= start
                                                 && start
                                                    + String.length credential
                                                    <= offset
                                                       + String.length v)
                                                || contained
                                                     (offset
                                                      + String.length v
                                                      + String.length
                                                          array.separator)
                                                     rest
                                          in
                                          (not (contained 0 array.values))
                                          || scan (start + 1)
                                        else scan (start + 1)
                                      in
                                      scan 0)
                                [ real_credential_value credential_key;
                                  env_get original credential_key;
                                  env_get discovered credential_key ])
                            credential_keys
                        in
                        if crosses_element then begin
                          invalid_export := true;
                          exports := Render_captured line :: !exports
                        end
                        else begin
                          let elements =
                            List.fold_left
                              (fun acc bytes ->
                                match acc with
                                | None -> None
                                | Some acc ->
                                    if not (utf8_valid bytes) then None
                                    else
                                      let text = ref bytes in
                                      if not (virtualize_text text) then
                                        None
                                      else
                                        (match
                                           credential_alias_assignment !text
                                             credential_keys
                                         with
                                        | None -> None
                                        | Some pair -> Some (pair :: acc)))
                              (Some []) array.values
                          in
                          match elements with
                          | None ->
                              invalid_export := true;
                              exports := Render_captured line :: !exports
                          | Some pairs ->
                              let pairs = List.rev pairs in
                              let elements = List.map fst pairs in
                              let normalized =
                                String.concat array.separator
                                  (List.map snd pairs)
                              in
                              if normalized <> allowed_value then begin
                                invalid_export := true;
                                exports := Render_captured line :: !exports
                              end
                              else
                                exports :=
                                  Render_array
                                    { prefix =
                                        String.sub line 0 array.span_start;
                                      elements;
                                      suffix =
                                        String.sub line array.span_end
                                          (String.length line
                                           - array.span_end) }
                                  :: !exports
                        end
                    | Export_unparsed_array ->
                        invalid_export := true;
                        exports := Render_captured line :: !exports
                    | Export_plain ->
                        exports :=
                          Render_assignment
                            { declaration =
                                (if
                                   captured.shell_type
                                   = Spawn_env.Shell_zsh
                                   && env_mem configured key
                                 then Printf.sprintf "export %s" key
                                 else declaration_prefix line);
                              value = assignment }
                          :: !exports))
        end
        else if
          (* Explicit scalar overrides must not inherit
             captured coercion attributes. *)
          captured.shell_type = Spawn_env.Shell_zsh
          && env_mem configured key
          && export.value = Export_plain
        then ()
        else exports := Render_captured line :: !exports
      end)
    captured.exports;
  if !bail then None
  else
    match
      render_snapshot ~state:captured.state ~aliases:captured.aliases
        (List.rev !exports)
    with
    | None -> None
    | Some snapshot ->
        if !invalid_export then None
        else begin
          (* Leftover aliases: native capture can omit
             readonly exports; retain only their metadata
             when allowed, else reject the key. *)
          List.iter
            (fun (key, credential_keys) ->
              let retained =
                if
                  (not (is_disallowed_credential_alias key))
                  && credential_alias_is_allowed credential_keys
                then
                  match env_get allowed key with
                  | None -> None
                  | Some value ->
                      credential_alias_assignment value credential_keys
                else None
              in
              match retained with
              | Some (_, value) ->
                  alias_values := env_set !alias_values key value
              | None -> rejected_alias_keys := key :: !rejected_alias_keys)
            !credential_aliases;
          let virtualized = ref snapshot in
          if
            (not (virtualize_text virtualized))
            || !virtualized <> snapshot
          then None
          else
            match
              Literals.literal_words ~parse_shell snapshot
                captured.shell_type
            with
            | None -> None
            | Some words ->
                if
                  List.for_all
                    (fun word ->
                      let v = ref word in
                      virtualize_text v && !v = word)
                    words
                then
                  Some
                    { script = snapshot;
                      aliases = !alias_values;
                      rejected_alias_keys =
                        List.rev !rejected_alias_keys }
                else None
        end

(* Direct entries (unit-test round 8): capture parsing and
   credential preparation with the direct CST lowering
   bound, matching upstream CapturedSnapshot::parse /
   prepare_snapshot_credentials where try_parse_shell is
   the tree-sitter grammar.  Tied-array element decoding
   uses Quoting::Posix, as upstream capture does. *)
let parse_captured_snapshot_direct shell_type captured =
  parse_captured_snapshot
    ~parse_shell:Codex_shell_snapshot_cst_direct.parse_shell_direct
    ~literal_word_bytes:(fun node source ->
      Literals.literal_word_bytes node source shell_type
        Literals.Quoting_posix)
    shell_type captured

let prepare_snapshot_credentials_direct captured environment
    virtualize_text =
  prepare_snapshot_credentials
    ~parse_shell:Codex_shell_snapshot_cst_direct.parse_shell_direct
    captured environment virtualize_text

(* ============================================================ *)
(* 2. exec-server shell_snapshot bodies                         *)
(* ============================================================ *)

let max_cached_snapshots = 16
let max_snapshot_bytes = 512 * 1024
let max_file_snapshot_bytes = 4 * 1024 * 1024
let max_snapshot_capture_bytes = 8 * max_snapshot_bytes
let max_file_snapshot_capture_bytes = 8 * 1024 * 1024
let max_snapshot_env_value_bytes = 60 * 1024
let max_snapshot_scope_bytes = 256
let snapshot_timeout_secs = 10
let snapshot_retry_backoff_secs = 1
let max_snapshot_attempts = 3

type snapshot_replay = Replay_file | Replay_environment
type capture_purpose = Purpose_execution | Purpose_prewarm

let validate_scope scope_id =
  if scope_id = "" || String.length scope_id > max_snapshot_scope_bytes
  then
    Error
      (Printf.sprintf
         "shell snapshot scope must be non-empty and at most %d bytes"
         max_snapshot_scope_bytes)
  else Ok ()

let shell_type_of_name = function
  | "bash" -> Ok Spawn_env.Shell_bash
  | "zsh" -> Ok Spawn_env.Shell_zsh
  | "sh" -> Ok Spawn_env.Shell_sh
  | name ->
      Error
        (Printf.sprintf "shell snapshots are unsupported for shell `%s`"
           name)

(* prepare() gates in order: no request -> None; scope
   validation errors; argv must be [shell.path; "-lc";
   script...] else None; sandbox must support snapshot
   replay else None; protected (credential-masking proxy
   + supported argv) captures are per-launch and never
   cached. Cache key is (request, cwd, env_policy,
   sandbox); a hit moves to the back (LRU), a miss
   appends and evicts from the front beyond 16. *)
type cache_entry = {
  cache_key : string;
  attempts : int;
  state : [ `Pending | `Ready of bool (* prewarmed *) | `Failed of float ];
}

type cache_decision =
  | Cache_use of { attempt : int; availability : string }
  | Cache_retry of { attempt : int }
  | Cache_insert of { attempt : int; evict_front : bool }
  | Cache_protected

let cache_lookup entries ~key ~purpose ~now =
  match List.find_opt (fun e -> e.cache_key = key) entries with
  | None ->
      Cache_insert
        { attempt = 1;
          evict_front = List.length entries >= max_cached_snapshots }
  | Some entry -> (
      (* Share each failed attempt during backoff; after
         the retry budget, keep falling back until
         eviction. Only execution retries, never prewarm. *)
      match entry.state with
      | `Failed retry_at
        when purpose = Purpose_execution
             && entry.attempts < max_snapshot_attempts && now >= retry_at ->
          Cache_retry { attempt = entry.attempts + 1 }
      | `Ready true -> Cache_use { attempt = entry.attempts; availability = "prewarm_ready" }
      | `Ready false -> Cache_use { attempt = entry.attempts; availability = "cache_hit" }
      | `Failed _ -> Cache_use { attempt = entry.attempts; availability = "unavailable" }
      | `Pending -> Cache_use { attempt = entry.attempts; availability = "capture_pending" })

(* Availability relabeling: on-demand capture sets
   "on_demand"; a pending capture that turns out
   prewarmed becomes "prewarm_pending". Prewarm failure
   leaves the cell uninitialized (get_or_try_init) so a
   waiting command captures immediately without spending
   retry budget; execution failure stores now+1s.
   Protected credential_proxy errors propagate; other
   protected failures fall back with restore_fallback. *)
let availability_after ~availability ~prewarmed =
  if availability = "capture_pending" && prewarmed then "prewarm_pending"
  else availability

let restore_fallback_warning =
  "Credential masking is unavailable for this shell snapshot; running \
   with unmasked credentials."

let restore_fallback_script script =
  Printf.sprintf "\\builtin printf '%%s\\n' '%s' >&2\n%s"
    restore_fallback_warning script

(* capture_snapshot error table: (metric reason, wording).
   The capture script is source-capture with declarations
   only when protected; a zsh readonly-export probe
   (exit 74) is appended when protected. The source
   marker probe prints \0CODEX_SNAPSHOT_SOURCE\0<0|1>\0
   before the script; file replay needs the /dev/fd
   probe to succeed under the capture sandbox (sh never
   probes). Capture reads at most limit+1 bytes, waits
   with the 10s timeout, requires success exit. *)
let capture_error_wording = function
  | "unsupported_shell" -> "unsupported shell snapshot script"
  | "missing_command" -> "missing shell snapshot command"
  | "spawn_failed" -> "cannot capture shell snapshot: {err}"
  | "missing_output" -> "missing shell snapshot output"
  | "read_failed" -> "cannot read shell snapshot: {err}"
  | "capture_too_large" -> "shell snapshot capture exceeds {limit} bytes"
  | "wait_failed" -> "cannot finish shell snapshot: {err}"
  | "nonzero_exit" -> "shell snapshot capture exited with {status}"
  | "timeout" -> "shell snapshot capture timed out"
  | "invalid_capture" ->
      "missing/incomplete snapshot source probe or invalid shell \
       snapshot capture"
  | "environment_too_large" ->
      "shell snapshot environment exceeds 524288 bytes"
  | "state_too_large" -> "shell snapshot state exceeds {limit} bytes"
  | "credential_snapshot" -> "shell snapshot cannot safely replay credentials"
  | "credential_proxy" -> "failed to bind startup credential destinations"
  | _ -> "unknown shell snapshot capture failure"

let readonly_export_probe =
  "\nfor __codex_snapshot_key in ${(f)\"$(builtin typeset +x)\"}; do\n  \
   case \"${(tP)__codex_snapshot_key}\" in *readonly*) exit 74 ;; esac\ndone\n"

let source_marker = "CODEX_SNAPSHOT_SOURCE"

let source_probe_script ~fd script =
  match fd with
  | Some fd ->
      Printf.sprintf
        "if case '' in '') ;; esac 2>/dev/null </dev/fd/%d; then printf \
         '\\0%%s\\0%%s\\0' '%s' 1; else printf '\\0%%s\\0%%s\\0' '%s' 0; \
         fi\n%s"
        fd source_marker source_marker script
  | None ->
      Printf.sprintf "printf '\\0%%s\\0%%s\\0' '%s' 0\n%s" source_marker
        script

(* parse_snapshot caps: environment bytes <= 512KiB;
   state <= 4MiB (file) or 512KiB - environment length
   (environment replay). Environment entries: NUL-split,
   UTF-8, split_once('='), later duplicates win; managed
   proxy env stripped when PROXY_ACTIVE present; policy
   applied with inherit=All; thread/tool-call/PWD/OLDPWD
   and non-inheritable names removed last. *)
let parse_snapshot_caps ~replay ~environment_len ~state_len =
  if environment_len > max_snapshot_bytes then
    Error
      ( "environment_too_large",
        Printf.sprintf "shell snapshot environment exceeds %d bytes"
          max_snapshot_bytes )
  else
    let state_limit =
      match replay with
      | Replay_file -> max_file_snapshot_bytes
      | Replay_environment -> max_snapshot_bytes - environment_len
    in
    if state_len > state_limit then
      Error
        ( "state_too_large",
          Printf.sprintf "shell snapshot state exceeds %d bytes"
            state_limit )
    else Ok ()

let parse_snapshot_environment raw ~proxy_active_key ~strip_proxy
    ~apply_policy =
  let entries =
    String.split_on_char '\000' raw
    |> List.filter (fun e -> e <> "")
    |> List.filter_map (fun entry ->
           if not (utf8_valid entry) then None
           else
             match split_once entry "=" with
             | None -> None
             | Some (name, value) -> Some (name, value))
  in
  let env =
    List.fold_left (fun acc (k, v) -> env_set acc k v) [] entries
  in
  let env = if env_mem env proxy_active_key then strip_proxy env else env in
  let env = apply_policy env in
  env
  |> (fun e -> env_remove e Spawn_env.codex_thread_id_env_var)
  |> (fun e -> env_remove e Spawn_env.codex_tool_call_id_env_var)
  |> (fun e -> env_remove e "PWD")
  |> (fun e -> env_remove e "OLDPWD")
  |> List.filter (fun (name, _) ->
         not (Spawn_env.is_non_inheritable_env_var name))

(* Environment replay chunking: state split into
   <=60KiB chunks on char boundaries, carried in
   __CODEX_SHELL_SNAPSHOT_STATE_<i> env vars, restored by
   eval "unset <vars>\n<expansions>"; protected chunks
   use ${VAR:?missing shell snapshot chunk} so a missing
   chunk fails instead of silently restoring partial
   state. File replay restores ". /dev/fd/<fd>". *)
let chunk_state state =
  let n = String.length state in
  let is_boundary i =
    i >= n || Char.code state.[i] land 0xc0 <> 0x80
  in
  let rec go start acc =
    if start >= n then List.rev acc
    else
      let rec shrink e =
        if e > start && not (is_boundary e) then shrink (e - 1) else e
      in
      let e = shrink (min n (start + max_snapshot_env_value_bytes)) in
      go e (String.sub state start (e - start) :: acc)
  in
  go 0 []

let environment_restore ~protected state =
  let chunks = chunk_state state in
  let names =
    List.mapi
      (fun i _ -> Printf.sprintf "__CODEX_SHELL_SNAPSHOT_STATE_%d" i)
      chunks
  in
  let expansion =
    names
    |> List.map (fun name ->
           if protected then
             Printf.sprintf "${%s:?missing shell snapshot chunk}" name
           else Printf.sprintf "${%s}" name)
    |> String.concat ""
  in
  ( List.combine names chunks,
    Printf.sprintf "eval \"unset %s\n%s\"" (String.concat " " names)
      expansion )

(* Replay launch rewrite: flag/startup per shell (bash
   -pc + privileged off, zsh -fc + RCS on, sh -c), then
   restore guarded: protected failure exits 1, unprotected
   warns "failed to restore shell snapshot" and continues
   with normal startup. *)
let replay_flag_startup = function
  | Spawn_env.Shell_bash -> ("-pc", "set +o privileged\n")
  | Spawn_env.Shell_zsh -> ("-fc", "setopt RCS\n")
  | Spawn_env.Shell_sh -> ("-c", "")
  | Spawn_env.Shell_powershell | Spawn_env.Shell_cmd -> ("", "")

let replay_script ~protected ~shell_type ~restore ~script =
  let _flag, startup = replay_flag_startup shell_type in
  if protected then
    Printf.sprintf
      "%sif ! %s >/dev/null 2>&1; then printf 'failed to restore shell \
       snapshot\\n' >&2; exit 1; fi\n%s"
      startup restore script
  else
    Printf.sprintf
      "%sif ! %s >/dev/null; then printf 'failed to restore shell \
       snapshot\\n' >&2; fi\n%s"
      startup restore script

(* Request overrides on replay: params.env wins over the
   snapshot environment, except child-only CA defaults
   under managed networking (a login-shell value beats
   the generated default); protected replay replaces env
   wholesale with the snapshot environment. Exec metadata
   applies after, non-inheritable names retained out. *)
let replay_environment ~protected ~snapshot_env ~current_env
    ~request_overrides =
  let env =
    if protected then snapshot_env
    else
      let env =
        List.fold_left
          (fun acc (k, v) -> env_set acc k v)
          current_env snapshot_env
      in
      List.fold_left
        (fun acc (k, v) -> env_set acc k v)
        env request_overrides
  in
  List.filter
    (fun (name, _) -> not (Spawn_env.is_non_inheritable_env_var name))
    env

(* shell_snapshot_file::materialize: unnamed reader under
   the sandbox-hidden daemon root, dupfd_cloexec min fd
   10, link count must be 0 after unlink, close-carrier
   line prepended so restoring functions cannot shadow
   exec/unset. Sh/PowerShell/Cmd unsupported. *)
let materialize_close_line shell_type fd =
  match shell_type with
  | Spawn_env.Shell_bash -> Ok (Printf.sprintf "\\exec %d<&-\n" fd)
  | Spawn_env.Shell_zsh ->
      Ok
        (Printf.sprintf
           "__codex_snapshot_fd=%d\nexec {__codex_snapshot_fd}<&-\nunset \
            __codex_snapshot_fd\n"
           fd)
  | Spawn_env.Shell_sh | Spawn_env.Shell_powershell | Spawn_env.Shell_cmd ->
      Error "unsupported snapshot shell"

let materialize_min_fd = 10
let materialize_linked_error = "shell snapshot transport is still linked"

(* shell_snapshot_process guard: SIGCHLD subscribed
   before spawn, child in its own process group, leader
   unreaped (waitid WNOWAIT) while cleanup is armed so
   the group id cannot be reused; exit status decoding
   CLD_EXITED status<<8, CLD_DUMPED status|0x80, else
   status; ECHILD disarms cleanup; preserve_helpers
   disarms after a validated capture; drop kills the
   group when still armed. *)
let capture_exit_status_raw ~cld_exited ~cld_dumped status =
  if cld_exited then status lsl 8
  else if cld_dumped then status lor 0x80
  else status

(* credentials::prepare steps (zsh-only, uncached):
   parse capture (else credential_snapshot), original env
   must fully decode, parse_snapshot caps, configured =
   policy env + params.env retained against non-
   inheritable/exec-server-exit/thread/tool-call and the
   brokered/configured prefixes, restored = original with
   brokered text restored, bind broker environment
   (failure = credential_proxy, propagates), re-restore
   placeholders in restored+snapshot env, discovered =
   virtualized restored, prepare_snapshot_credentials,
   brokered exports appended, caps rechecked. Unsafe
   executable state falls back to normal startup with
   restore_fallback. *)
let configured_value_prefix = "__CODEX_SHELL_SNAPSHOT_CONFIGURED_"

let configured_key_retained key =
  (not (Spawn_env.is_non_inheritable_env_var key))
  && key <> Spawn_env.codex_thread_id_env_var
  && key <> Spawn_env.codex_tool_call_id_env_var
  && not (starts_with ~prefix:snapshot_brokered_value_env_prefix key)
  && not (starts_with ~prefix:snapshot_brokered_unset_env_prefix key)
  && not (starts_with ~prefix:configured_value_prefix key)

(* ============================================================ *)
(* 3. core shell_snapshot constants + cleanup                   *)
(* ============================================================ *)

let core_snapshot_timeout_secs = 10
let core_snapshot_retention_secs = 60 * 60 * 24 * 3
let core_snapshot_dir = "shell_snapshots"

type credential_broker_state =
  | Broker_starting
  | Broker_inactive
  | Broker_unavailable
  | Broker_ready

(* Only the executor can mask credentials; a proxy
   without a local runtime is Unavailable, never a local
   login-shell capture. *)
let broker_state_for_proxy ~has_local_runtime =
  if has_local_runtime then Broker_ready else Broker_unavailable

(* snapshot_session_id_from_file_name: <session>[.<gen>]
   .sh|.ps1, or <session>.tmp-*; anything else is stale
   and removed unconditionally. *)
let snapshot_session_id_from_file_name file_name =
  let rsplit_once s sep =
    let rec find i =
      if i < 0 then None
      else if s.[i] = sep then
        Some
          ( String.sub s 0 i,
            String.sub s (i + 1) (String.length s - i - 1) )
      else find (i - 1)
    in
    find (String.length s - 1)
  in
  match rsplit_once file_name '.' with
  | None -> None
  | Some (stem, extension) ->
      if extension = "sh" || extension = "ps1" then
        Some
          (match split_once stem "." with
          | Some (session_id, _) -> session_id
          | None -> stem)
      else if starts_with ~prefix:"tmp-" extension then Some stem
      else None

type cleanup_decision =
  | Cleanup_keep (* active session, or rollout fresh *)
  | Cleanup_remove (* unparseable name, no rollout, or aged *)
  | Cleanup_skip_warn (* rollout age unreadable *)

(* cleanup_stale_snapshots per entry: non-files skip;
   unparseable name removes; active session keeps;
   missing rollout removes; rollout mtime age >= 3 days
   removes (future mtime = duration error = keep);
   metadata failure warns and keeps. Missing snapshot
   dir is Ok. *)
let cleanup_decision ~file_name ~active_session_id ~rollout_exists
    ~rollout_age_secs =
  match snapshot_session_id_from_file_name file_name with
  | None -> Cleanup_remove
  | Some session_id ->
      if session_id = active_session_id then Cleanup_keep
      else if not rollout_exists then Cleanup_remove
      else
        (match rollout_age_secs with
        | None -> Cleanup_skip_warn
        | Some age ->
            if age >= core_snapshot_retention_secs then Cleanup_remove
            else Cleanup_keep)

(* write_shell_snapshot: PowerShell/Cmd bail with
   "Shell snapshot not supported yet for {shell_type:?}";
   capture, create parent, write, credentials returned.
   Drop removes the file, warning on failure:
   "Failed to delete shell snapshot at {path:?}: {err}". *)
let core_unsupported_shell_error shell_type =
  Printf.sprintf "Shell snapshot not supported yet for %s"
    (match shell_type with
    | Spawn_env.Shell_zsh -> "Zsh"
    | Spawn_env.Shell_bash -> "Bash"
    | Spawn_env.Shell_powershell -> "PowerShell"
    | Spawn_env.Shell_sh -> "Sh"
    | Spawn_env.Shell_cmd -> "Cmd")

(* is_brokered_for: policy equality AND broker config
   revision still current. *)
let is_brokered_for ~policy_equal ~revision_equal =
  policy_equal && revision_equal
