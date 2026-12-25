(* Completeness deepening round 46 (2026-12-25): login auth
   storage-commit / change-state / storage-telemetry / source /
   util execution本体, semantic 1:1 at 52baeae.  Transcribes
   the executing layer earlier rounds left as shaping over
   supplied state — storage_commit.rs whole (saved-account
   policy poison recovery, commit lock resolution/timeout,
   save/install ladder, edit-sessions gate, rotate-grant
   active/inactive arms, compare-and-save preserve-sessions
   and pending-source advance, delete linearization),
   change_state.rs whole (owner preference key gates, currency,
   changed wait arms, compare_for_request, same_owner/
   same_login), storage_telemetry.rs whole (store mapping,
   save/load/delete observation, edit stage ladder, sign-in
   read error suppression), source.rs whole (same_source
   ladder, OAuth source strict decode), util.rs and error.rs
   re-exports.  Overlap registered only: shaping from
   Codex_auth_modes; nothing replaced.  ococ overlap unchanged. *)

module M = Codex_auth_modes

let registry =
  [
    "commit wrap default saved account policy";
    "policy set enabled poison recovery";
    "policy clear decision none";
    "policy decision read poison recovery";
    "commit lock ephemeral no file";
    "commit lock resolved target sidecar";
    "commit lock keyring unresolvable fallback";
    "commit lock other mode resolve error";
    "commit lock parent missing wording";
    "commit lock create dir and mode 0600";
    "commit lock open read write no truncate";
    "commit lock try lock five second deadline";
    "commit lock would block sleep ten ms";
    "commit lock timeout kind and wording";
    "commit lock other try lock error passthrough";
    "commit lock for write delegates inner";
    "track browser source weak pending";
    "saved accounts enabled mode and decision";
    "commit load active enabled flag";
    "commit load account grant delegate";
    "commit sessions enabled flag";
    "inactive grants for logout flatten";
    "safe to auto logout retry once";
    "safe to auto logout other sessions gate";
    "commit save non chatgpt plain";
    "commit save disabled plain";
    "commit save install linked when others";
    "commit save plain when no others";
    "commit save invalid json plain fallback";
    "commit save other load error passthrough";
    "edit sessions lock order write then commit";
    "edit sessions disabled unsupported wording";
    "rotate grant active compare and save";
    "rotate grant inactive edit document";
    "rotate grant changed wording arms";
    "compare and save takes commit lock";
    "preserve sessions four gate ladder";
    "pending source advance ownerless rotation";
    "pending source advance matching refresh only";
    "delete for logout none delegates delete";
    "delete file missing home no lock false";
    "delete secure missing home still locks";
    "owner new empty oauth bindings";
    "owner with oauth replaces bindings";
    "preference key chatgpt user workspace gates";
    "preference key generation currency gates";
    "preference key sha256 json tuple digest";
    "owner changes receiver delegate";
    "owner is current generation and oauth";
    "owner changed primary only wait";
    "owner changed any oauth select";
    "owner equality ptr generation oauth";
    "owner debug generation non exhaustive";
    "change state four generation fields";
    "compare for request owner first ladder";
    "same owner mode workload identity arms";
    "same owner login metadata loss preserves";
    "same login strict login owner equality";
    "telemetry keyring store kind mapping";
    "telemetry record save attempt secure stage";
    "telemetry record save file ephemeral multiple skip";
    "telemetry secure failure stage reason";
    "telemetry save read error document load";
    "telemetry load for sign in invalid json suppress";
    "telemetry mode mapping credential kind originator";
    "telemetry observe auto returns inner";
    "observed store mode mapping";
    "observed load active false delegate";
    "observed load keyring secure error only";
    "observed save linked save attempt";
    "observed load document unobserved";
    "observed sign in keyring only observed";
    "observed edit stage load edit write delete";
    "observed edit one save attempt";
    "observed delete multiple store keyring auto";
    "same source mode account user gates";
    "same source workload subject gate";
    "same source agent identity record equality";
    "same source token error false";
    "same source identical token true";
    "same source non chatgpt differing false";
    "same source oauth claims equality";
    "has session claim parse presence";
    "oauth source three segment gate";
    "oauth source iss session trim nonempty";
    "oauth source identity fields strict types";
    "oauth source identity null equals missing";
    "try parse error message nested string";
    "try parse error empty unknown raw fallback";
    "error reexports refresh token types";
    "production agrees login auth commit change";
  ]

let registry_count = List.length registry

(* ---------- storage_commit.rs ---------- *)

type store_mode = File | Auto | Keyring | Ephemeral

type saved_account_policy = { mutable decision : bool option;
                              mutable pending_refresh : string option }

let policy_default () = { decision = None; pending_refresh = None }
let policy_set_enabled policy enabled = policy.decision <- Some enabled
let policy_clear policy = policy.decision <- None
let policy_decision policy = policy.decision

(* lock(): Ephemeral never touches the filesystem; otherwise the
   resolved auth file's stable sidecar (extension replaced with
   json.lock, never renamed/removed) is opened read+write,
   create, no truncate, mode 0600 on unix, parent created
   first; try_lock retries every 10ms until the 5s deadline,
   then TimedOut with the verbatim wording.  An unresolvable
   symlink chain falls back to the unresolved auth file only
   in Keyring mode (keyring commits can unlink it); other
   modes propagate the resolve error. *)
let commit_lock_deadline_seconds = 5
let commit_lock_retry_millis = 10
let commit_lock_file_mode = 0o600
let commit_lock_timeout_message = "credential commit lock timed out"
let commit_lock_no_parent_message = "credential lock has no parent"

let commit_lock_path ~mode ~auth_file ~resolved =
  match mode with
  | Ephemeral -> Ok None
  | _ -> (
      match resolved with
      | Ok path -> Ok (Some (path ^ ".lock"))
      | Error _ when mode = Keyring -> Ok (Some (auth_file ^ ".lock"))
      | Error error -> Error error)

(* with_extension("json.lock") replaces a trailing .json. *)
let sidecar_of_auth_file path =
  let suffix = ".json" in
  let n = String.length path and m = String.length suffix in
  if n >= m && String.sub path (n - m) m = suffix then
    String.sub path 0 (n - m) ^ ".json.lock"
  else path ^ ".json.lock"

type try_lock_outcome = Locked | Would_block | Lock_error of string

let commit_lock_step ~now_ms ~deadline_ms = function
  | Locked -> `Acquired
  | Would_block when now_ms < deadline_ms -> `Sleep_retry
  | Would_block -> `Timed_out commit_lock_timeout_message
  | Lock_error error -> `Fail error

let saved_accounts_enabled ~mode policy =
  mode <> Ephemeral && policy_decision policy = Some true

(* save(): under the commit lock; plain inner save unless the
   credential is ChatGPT and saved accounts are enabled, in
   which case a document with other sessions installs linked,
   an absent/empty document saves plain, an invalid-JSON load
   error saves plain, and any other load error propagates. *)
type save_decision =
  | Save_plain
  | Save_install_linked
  | Save_load_error of string

let commit_save_decision ~is_chatgpt ~enabled ~document =
  if (not is_chatgpt) || not enabled then Save_plain
  else
    match document with
    | Ok (Some other_sessions) when other_sessions > 0 ->
        Save_install_linked
    | Ok _ -> Save_plain
    | Error (`Invalid_json _) -> Save_plain
    | Error (`Other error) -> Save_load_error error

let saved_accounts_disabled_message = "Saved accounts are disabled"

(* edit_sessions(): legacy writer lock BEFORE the commit lock;
   disabled saved accounts is Unsupported with the verbatim
   wording, checked after both locks are held. *)
let edit_sessions_lock_order = [ "lock_for_write"; "commit_lock" ]

let edit_sessions_decision ~enabled =
  if enabled then Ok ()
  else Error ("Unsupported", saved_accounts_disabled_message)

(* rotate_grant(): writer lock then commit lock; the active
   credential rotates via compare-and-save and reports true;
   otherwise the matching inactive session rotates inside
   edit_document and reports false; every miss is the same
   changed-credentials error. *)
let rotate_changed_message = "Account credentials changed during refresh."

type rotate_decision =
  | Rotate_active
  | Rotate_inactive
  | Rotate_changed

let rotate_decision ~has_active ~active_matches ~inactive_matches =
  if not has_active then Rotate_changed
  else if active_matches then Rotate_active
  else if inactive_matches then Rotate_inactive
  else Rotate_changed

(* compare_and_save_locked preserve_sessions: both sides
   ChatGPT, mode not Ephemeral, and the policy has not
   explicitly disabled saved accounts (undecided preserves). *)
let preserve_sessions ~expected_chatgpt ~auth_chatgpt ~mode policy =
  expected_chatgpt && auth_chatgpt && mode <> Ephemeral
  && policy_decision policy <> Some false

(* Only a successful conditional write advances an ownerless
   pending browser source, and only when its refresh token is
   exactly the previous one and rotation actually changed it. *)
let pending_source_advance policy ~previous_owner ~previous_refresh
    ~updated_refresh =
  match (previous_owner, policy.pending_refresh) with
  | None, Some pending
    when previous_refresh <> updated_refresh
         && pending = previous_refresh ->
      policy.pending_refresh <- Some updated_refresh;
      true
  | _ -> false

(* delete(): a missing File-mode home linearizes as false
   without creating a directory or lock; secure modes still
   lock because credentials may exist outside the home. *)
let delete_decision ~mode ~home_exists =
  if mode = File && not home_exists then `Missing_home_false
  else `Lock_then_delete

let delete_for_logout_decision ~has_grants =
  if has_grants then `Lock_then_delete_for_logout else `Delegate_delete

(* safe_to_auto_logout(): one retry of a transient document
   load; safe only when a document exists with no other
   sessions (absent document is not safe). *)
let safe_to_auto_logout ~first ~second =
  let document =
    match first with Ok _ as ok -> ok | Error _ -> second
  in
  match document with
  | Error error -> Error error
  | Ok None -> Ok false
  | Ok (Some other_sessions) -> Ok (other_sessions = 0)

let inactive_grants sessions = List.concat sessions

(* ---------- change_state.rs ---------- *)

type auth_change_state = M.auth_change_state = {
  generation : int64;
  owner_generation : int64;
  source_generation : int64;
  login_generation : int64;
}

let compare_for_request = M.compare_for_request

let owner_debug generation =
  Printf.sprintf "AuthOwner { generation: %Ld, .. }" generation

let owner_is_current ~state_owner_generation ~generation ~oauth_current =
  state_owner_generation = generation
  && List.for_all (fun current -> current) oauth_current

(* changed(): primary owner wait alone without OAuth bindings;
   with bindings, whichever of primary / any session changes
   first ends the wait. *)
let owner_changed_wait ~oauth_bindings =
  if oauth_bindings = 0 then `Primary_only else `Primary_or_any_oauth

(* chatgpt_preference_key gates, in order: cached ChatGPT auth,
   user id, workspace id, both non-blank after trim, the
   auth's owner generation equals this owner's, and currency. *)
let preference_key_gate ~is_chatgpt ~user ~workspace
    ~auth_owner_generation ~generation ~is_current =
  let non_blank = function
    | Some value -> String.trim value <> ""
    | None -> false
  in
  is_chatgpt && non_blank user && non_blank workspace
  && auth_owner_generation = Some generation && is_current

let preference_key_digest = M.chatgpt_preference_key_digest

(* same_owner descriptor form (workload arm included): mode
   equality first; a previous workload subject decides alone;
   otherwise previous user/workspace must be present and
   non-blank, current must match both, and a present current
   login owner must equal the previous one (metadata loss on
   the current side preserves the owner). *)
type owner_descriptor = {
  mode : string;
  workload_subject : string option;
  user : string option;
  workspace : string option;
  login_owner : string option;
}

let same_owner_descriptor previous current =
  match (previous, current) with
  | Some previous, Some current ->
      if previous.mode <> current.mode then false
      else
        (match previous.workload_subject with
         | Some subject -> current.workload_subject = Some subject
         | None -> (
             match (previous.user, previous.workspace) with
             | Some user, Some workspace ->
                 (current.login_owner = None
                 || previous.login_owner = current.login_owner)
                 && String.trim user <> ""
                 && String.trim workspace <> ""
                 && current.user = Some user
                 && current.workspace = Some workspace
             | _ -> false))
  | _ -> false

let same_login_descriptor previous current =
  same_owner_descriptor previous current
  &&
  match (previous, current) with
  | Some previous, Some current ->
      previous.login_owner = current.login_owner
  | _ -> false

(* ---------- storage_telemetry.rs ---------- *)

type keyring_kind = Direct | Secrets

type telemetry_store =
  | Store_file
  | Store_ephemeral
  | Store_direct_keyring
  | Store_secrets
  | Store_multiple

let keyring_store = function
  | Direct -> Store_direct_keyring
  | Secrets -> Store_secrets

let observed_store ~mode ~kind =
  match mode with
  | File -> Store_file
  | Ephemeral -> Store_ephemeral
  | Keyring | Auto -> keyring_store kind

let telemetry_store_mode = function
  | File -> "file"
  | Auto -> "auto"
  | Keyring -> "keyring"
  | Ephemeral -> "ephemeral"

(* observe(): Auto returns the inner backend unwrapped so both
   attempts record together and file fallback cannot hide a
   secure-store failure. *)
let observe_wraps = function Auto -> false | _ -> true

(* record_save_attempt secure-failure stage by store; file,
   ephemeral and multiple stores record no secure failure. *)
let save_failure_stage = function
  | Store_direct_keyring -> Some "keyring_write"
  | Store_secrets -> Some "secrets_write"
  | Store_file | Store_ephemeral | Store_multiple -> None

(* load_for_sign_in: a non-invalid-JSON read error records a
   save attempt plus secure failure at document_load; invalid
   JSON records nothing because the following write records. *)
let sign_in_read_records ~is_invalid_json = not is_invalid_json

(* ObservedStorage arms: load() is load_active(false);
   load_document is unobserved; sign-in load is observed only
   in Keyring mode; secure error on load only in Keyring. *)
let observed_load_active_enabled = false
let observed_sign_in_observed mode = mode = Keyring
let observed_load_secure_error mode = mode = Keyring

(* edit_document stage ladder: document_load until the edit
   closure runs, document_edit inside it, then document_write
   when a document remains or document_delete when it does
   not; the whole edit is one save attempt, and the failure
   record is Keyring-only. *)
let edit_stage ~edit_ran ~document_present =
  if not edit_ran then "document_load"
  else
    match document_present with
    | None -> "document_edit"
    | Some true -> "document_write"
    | Some false -> "document_delete"

(* delete_for_logout store: File/Ephemeral keep their store;
   Auto/Keyring delete across stores and record Multiple. *)
let delete_telemetry_store ~mode ~kind =
  match mode with
  | File | Ephemeral -> observed_store ~mode ~kind
  | Auto | Keyring -> Store_multiple

(* ---------- source.rs / util.rs / error.rs ---------- *)

let parse_oauth_source = M.parse_oauth_source
let has_session_claim = M.has_session_claim
let try_parse_error_message = M.try_parse_error_message

(* same_source descriptor ladder: both present, mode/account/
   user equal, workload subjects equal, agent-identity records
   equal outright, token errors false, identical tokens true,
   differing tokens only continue for platform WIF or ChatGPT
   variants, then OAuth source claims must both parse equal. *)
type source_descriptor = {
  src_mode : string;
  src_account : string option;
  src_user : string option;
  src_workload : string option;
  src_agent_record : string option;
  src_token : (string, string) result;
  src_is_chatgpt_variant : bool;
}

let same_source_descriptor previous current =
  match (previous, current) with
  | Some previous, Some current ->
      if
        previous.src_mode <> current.src_mode
        || previous.src_account <> current.src_account
        || previous.src_user <> current.src_user
        || previous.src_workload <> current.src_workload
      then false
      else
        (match (previous.src_agent_record, current.src_agent_record) with
         | Some a, Some b -> a = b
         | _ -> (
             match (previous.src_token, current.src_token) with
             | Ok previous_token, Ok current_token ->
                 if previous_token = current_token then true
                 else if
                   previous.src_workload = None
                   && not previous.src_is_chatgpt_variant
                 then false
                 else
                   (match
                      ( parse_oauth_source previous_token,
                        parse_oauth_source current_token )
                    with
                    | Some a, Some b -> a = b
                    | _ -> false)
             | _ -> false))
  | _ -> false

let refresh_token_error_reexports =
  [ "RefreshTokenFailedError"; "RefreshTokenFailedReason" ]

let production_agrees () =
  let policy = policy_default () in
  policy_set_enabled policy true;
  let state =
    { generation = 3L; owner_generation = 2L; source_generation = 1L;
      login_generation = 1L }
  in
  let prepared = { state with generation = 2L } in
  sidecar_of_auth_file "/home/u/.codex/auth.json"
  = "/home/u/.codex/auth.json.lock"
  && commit_lock_path ~mode:Ephemeral ~auth_file:"a.json"
       ~resolved:(Ok "a.json")
     = Ok None
  && commit_lock_path ~mode:Keyring ~auth_file:"a.json"
       ~resolved:(Error "dangling")
     = Ok (Some "a.json.lock")
  && commit_lock_path ~mode:File ~auth_file:"a.json"
       ~resolved:(Error "dangling")
     = Error "dangling"
  && saved_accounts_enabled ~mode:File policy
  && not (saved_accounts_enabled ~mode:Ephemeral policy)
  && commit_save_decision ~is_chatgpt:true ~enabled:true
       ~document:(Ok (Some 2))
     = Save_install_linked
  && commit_save_decision ~is_chatgpt:true ~enabled:true
       ~document:(Error (`Invalid_json "bad"))
     = Save_plain
  && preserve_sessions ~expected_chatgpt:true ~auth_chatgpt:true
       ~mode:File (policy_default ())
  && delete_decision ~mode:File ~home_exists:false
     = `Missing_home_false
  && delete_decision ~mode:Keyring ~home_exists:false
     = `Lock_then_delete
  && safe_to_auto_logout ~first:(Error "transient")
       ~second:(Ok (Some 0))
     = Ok true
  && compare_for_request state ~expected_owner:2L ~prepared
     = M.Changed
  && compare_for_request state ~expected_owner:9L ~prepared
     = M.Stale_owner
  && try_parse_error_message "" = "Unknown error"
  && try_parse_error_message "{\"error\":{\"message\":\"boom\"}}"
     = "boom"
  && try_parse_error_message "{\"message\":\"raw\"}"
     = "{\"message\":\"raw\"}"
  && observed_store ~mode:Keyring ~kind:Secrets = Store_secrets
  && delete_telemetry_store ~mode:Auto ~kind:Direct = Store_multiple
  && edit_stage ~edit_ran:true ~document_present:(Some false)
     = "document_delete"
  && registry_count = 91
