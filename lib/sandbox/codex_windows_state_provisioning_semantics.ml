(* Completeness deepening round 3: Windows state /
   provisioning / package shallow surface (2026-12-24).

   Rounds 1-2 deepened 67 + 28 of the 245 registered
   live/platform plan bodies (network-proxy 52/75, windows
   43/170), leaving 150 plan-only.  This module deepens 55
   more windows-sandbox-rs bodies against upstream
   openai/codex 52baeae, chosen where the decision logic is
   separable from the Win32/registry/service effect:
   ssh_config_dependencies (directive/words/include/profile
   path algebra), deny_read_state + deny_read_acl apply
   reconciliation, installation_record load/save framing,
   runtime_ownership load/remove/save/flush/current-user,
   hide_users registry/attribute decisions, workspace_acl,
   launch_environment configure, framed_io read_frame,
   provisioning_protocol read, dpapi blob shape,
   service_diagnostics record_stopped pairing, app_package
   query/identity/staged/verify/ready/refresh, helper
   resolve/copy routing, wfp_setup metric emission, and
   provisioning_client environment/refresh/start/send/
   exchange/pipe/service-status/open decisions.

   Host effects (registry, SCM, named pipes, ACLs, DPAPI,
   package APIs, filesystem) enter as injected inputs
   exactly at the upstream call boundary, so branch order,
   guards, constants, retry bounds and wording are the
   upstream ones; the effect itself is NOT claimed executed
   or verified on this Linux host (platform_verified =
   false).  [deepened] lists every body deepened here by
   (upstream, fn); the selftest checks uniqueness, subset of
   the 245 plans, and disjointness from rounds 1-2. *)

let platform_verified = false

type 'a outcome = ('a, string) result

let context ctx = function
  | Ok _ as ok -> ok
  | Error inner -> Error (ctx ^ ": " ^ inner)

let ensure cond msg = if cond then Ok () else Error msg

let ( let* ) = Result.bind
let ( >>= ) = Result.bind

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let strip_prefix s prefix =
  if starts_with s prefix then
    Some (String.sub s (String.length prefix)
            (String.length s - String.length prefix))
  else None

let ends_with s suffix =
  let n = String.length suffix in
  String.length s >= n && String.sub s (String.length s - n) n = suffix

let lowercase = String.lowercase_ascii
let eq_ignore_case a b = lowercase a = lowercase b

(* Windows PathBuf::join for the spellings these bodies
   build: a separator is inserted unless the base already
   ends in one; the joined component keeps its own
   separators verbatim. *)
let path_join base rest =
  if base = "" then rest
  else if ends_with base "/" || ends_with base "\\" then base ^ rest
  else base ^ "/" ^ rest

let path_parent p =
  let rec find i =
    if i < 0 then None
    else if p.[i] = '/' || p.[i] = '\\' then Some i
    else find (i - 1)
  in
  match find (String.length p - 1) with
  | None -> None
  | Some 0 -> Some (String.sub p 0 1)
  | Some i -> Some (String.sub p 0 i)

let path_file_name p =
  match path_parent p with
  | None -> if p = "" then None else Some p
  | Some parent ->
      let name =
        String.sub p (String.length parent + 1)
          (String.length p - String.length parent - 1)
      in
      if name = "" then None else Some name

(* Path::is_absolute on Windows: drive-rooted (C:\ or C:/)
   or UNC/rooted (\ or /).  Drive-relative C:foo is not. *)
let path_is_absolute p =
  starts_with p "/" || starts_with p "\\"
  || (String.length p >= 3
      && ((p.[0] >= 'A' && p.[0] <= 'Z') || (p.[0] >= 'a' && p.[0] <= 'z'))
      && p.[1] = ':' && (p.[2] = '/' || p.[2] = '\\'))

(* UTF-16 units, as to_wide / from_utf16 see them. *)
let utf16_units s =
  let units = ref [] in
  let i = ref 0 in
  while !i < String.length s do
    let c = Char.code s.[!i] in
    if c < 0x80 then begin
      units := c :: !units;
      incr i
    end
    else begin
      let len, cp =
        if c >= 0xF0 then (4, c land 0x07)
        else if c >= 0xE0 then (3, c land 0x0F)
        else (2, c land 0x1F)
      in
      let cp = ref cp in
      for k = 1 to len - 1 do
        if !i + k < String.length s then
          cp := (!cp lsl 6) lor (Char.code s.[!i + k] land 0x3F)
      done;
      if !cp >= 0x10000 then begin
        let v = !cp - 0x10000 in
        units := (0xDC00 lor (v land 0x3FF)) :: (0xD800 lor (v lsr 10)) :: !units
      end
      else units := !cp :: !units;
      i := !i + len
    end
  done;
  List.rev !units

let utf16_count s = List.length (utf16_units s)

let string_of_utf16 units : string outcome =
  let buf = Buffer.create 64 in
  let rec go = function
    | [] -> Ok (Buffer.contents buf)
    | u :: rest when u >= 0xD800 && u <= 0xDBFF -> (
        match rest with
        | v :: rest' when v >= 0xDC00 && v <= 0xDFFF ->
            let cp = 0x10000 + ((u - 0xD800) lsl 10) + (v - 0xDC00) in
            Buffer.add_utf_8_uchar buf (Uchar.of_int cp);
            go rest'
        | _ -> Error "unpaired surrogate")
    | u :: _ when u >= 0xDC00 && u <= 0xDFFF -> Error "unpaired surrogate"
    | u :: rest ->
        Buffer.add_utf_8_uchar buf (Uchar.of_int u);
        go rest
  in
  go units

(* ---------- ssh_config_dependencies.rs ---------- *)

let ssh_profile_path_directives =
  [ "certificatefile"; "controlpath"; "globalknownhostsfile";
    "identityagent"; "identityfile"; "revokedhostkeys";
    "userknownhostsfile" ]

(* words: quote/escape/comment lexer, upstream order. *)
let ssh_words line =
  let out = ref [] in
  let word = Buffer.create 16 in
  let quote = ref None in
  let n = String.length line in
  let i = ref 0 in
  let stopped = ref false in
  while !i < n && not !stopped do
    let ch = line.[!i] in
    incr i;
    match ch with
    | '#' when !quote = None -> stopped := true
    | ('\'' | '"') when !quote = Some ch -> quote := None
    | ('\'' | '"') when !quote = None -> quote := Some ch
    | '\\' ->
        if !i < n then begin
          let next = line.[!i] in
          if next = '\'' || next = '"' || next = '\\'
             || (!quote = None && next = ' ')
          then begin
            Buffer.add_char word next;
            incr i
          end
          else Buffer.add_char word ch
        end
        else Buffer.add_char word ch
    | ch when (!quote = None)
              && (ch = ' ' || ch = '\t' || ch = '\r' || ch = '\x0c') ->
        if Buffer.length word > 0 then begin
          out := Buffer.contents word :: !out;
          Buffer.clear word
        end
    | ch -> Buffer.add_char word ch
  done;
  if Buffer.length word > 0 then out := Buffer.contents word :: !out;
  List.rev !out

(* directive: key=value in first word, else key then an
   optional leading '=' stripped from the first arg;
   empty args retained only in the key=value arm's tail. *)
let ssh_directive line =
  match ssh_words line with
  | [] -> None
  | first :: rest -> (
      match String.index_opt first '=' with
      | Some eq when eq > 0 ->
          let key = String.sub first 0 eq in
          let value =
            String.sub first (eq + 1) (String.length first - eq - 1)
          in
          let args = (if value = "" then [] else [ value ]) @ rest in
          Some (key, args)
      | _ ->
          let rest =
            match rest with
            | arg :: tail -> (
                match strip_prefix arg "=" with
                | Some value -> value :: tail
                | None -> rest)
            | [] -> []
          in
          Some (first, List.filter (fun a -> a <> "") rest))

let ssh_profile_path_arg ~user_profile ~relative_base arg =
  if eq_ignore_case arg "none" then None
  else if arg = "~" || arg = "%d" || arg = "${HOME}" then Some user_profile
  else
    let prefixes =
      [ "~/"; "~\\"; "%d/"; "%d\\"; "${HOME}/"; "${HOME}\\" ]
    in
    let rec try_prefixes = function
      | [] -> None
      | p :: rest -> (
          match strip_prefix arg p with
          | Some tail -> Some (path_join user_profile tail)
          | None -> try_prefixes rest)
    in
    match try_prefixes prefixes with
    | Some _ as hit -> hit
    | None ->
        if path_is_absolute arg then Some arg
        else Option.map (fun base -> path_join base arg) relative_base

(* include_paths: glob over the backslash-normalized
   pattern; pattern errors and per-path errors drop. *)
let ssh_include_paths ~user_profile ~ssh_dir ~glob arg =
  match ssh_profile_path_arg ~user_profile ~relative_base:(Some ssh_dir) arg with
  | None -> []
  | Some pattern_path ->
      let pattern =
        String.map (fun c -> if c = '\\' then '/' else c) pattern_path
      in
      match glob pattern with
      | Error _ -> []
      | Ok results ->
          List.filter_map (function Ok p -> Some p | Error _ -> None) results

(* visit_config + ssh_config_dependency_paths: depth cap
   32 checked before visited insertion, canonical key with
   lexical fallback, unreadable files return silently,
   include results pushed before recursing into each. *)
let ssh_config_dependency_paths ~user_profile ~canonicalize ~read_to_string
    ~glob =
  let ssh_dir = path_join user_profile ".ssh" in
  let config = path_join ssh_dir "config" in
  let paths = ref [ config ] in
  let visited = ref [] in
  let rec visit path depth =
    if depth = 32 then ()
    else begin
      let key =
        match canonicalize path with Ok p -> p | Error _ -> path
      in
      if List.mem key !visited then ()
      else begin
        visited := key :: !visited;
        match read_to_string path with
        | Error _ -> ()
        | Ok contents ->
            String.split_on_char '\n' contents
            |> List.iter (fun line ->
                   match ssh_directive line with
                   | None -> ()
                   | Some (key, args) -> (
                       let key = lowercase key in
                       if key = "include" then
                         List.iter
                           (fun arg ->
                             ssh_include_paths ~user_profile ~ssh_dir ~glob arg
                             |> List.iter (fun include_path ->
                                    paths := !paths @ [ include_path ];
                                    visit include_path (depth + 1)))
                           args
                       else if List.mem key ssh_profile_path_directives then
                         List.iter
                           (fun arg ->
                             match
                               ssh_profile_path_arg ~user_profile
                                 ~relative_base:None arg
                             with
                             | Some p -> paths := !paths @ [ p ]
                             | None -> ())
                           args
                       else ()))
      end
    end
  in
  visit config 0;
  !paths

(* ---------- deny_read_acl.rs apply + deny_read_state.rs ---------- *)

let lexical_path_key path =
  let s = String.map (fun c -> if c = '\\' then '/' else c) path in
  let rec trim s = if ends_with s "/" then trim (String.sub s 0 (String.length s - 1)) else s in
  lowercase (trim s)

(* plan_deny_read_acl_paths (helper of the registered
   apply body): lexical then canonical per path, deduped
   by lexical key, NotFound canonical skips, other errors
   contextualized, filesystem root rejected after. *)
let plan_deny_read_acl_paths ~canonicalize paths =
  let planned = ref [] in
  let seen = ref [] in
  let push p =
    let key = lexical_path_key p in
    if not (List.mem key !seen) then begin
      seen := key :: !seen;
      planned := !planned @ [ p ]
    end
  in
  let rec go = function
    | [] -> Ok ()
    | path :: rest ->
        push path;
        (match canonicalize path with
         | Ok canonical -> push canonical; go rest
         | Error `Not_found -> go rest
         | Error (`Other msg) ->
             Error
               (Printf.sprintf "canonicalize deny-read path %s: %s" path msg))
  in
  let* () = go paths in
  match
    List.find_opt
      (fun p -> path_is_absolute p && path_parent p = None
                || (path_is_absolute p
                    && (p = "/" || p = "\\"
                        || (String.length p = 3 && p.[1] = ':'))))
      !planned
  with
  | Some root ->
      Error
        (Printf.sprintf
           "refusing to apply a deny-read ACE to filesystem root %s" root)
  | None -> Ok !planned

(* apply_deny_read_acls: materialize missing dirs, apply
   ACE, roll back only ACEs added by this call on error,
   applied list deduped by lexical key. *)
let apply_deny_read_acls ~canonicalize ~exists ~create_dir_all
    ~add_deny_read_ace ~revoke_ace paths =
  let* planned = plan_deny_read_acl_paths ~canonicalize paths in
  let applied = ref [] in
  let seen = ref [] in
  let added_here = ref [] in
  let rec go = function
    | [] -> Ok !applied
    | path :: rest ->
        let result =
          let* () =
            if exists path then Ok ()
            else
              context
                (Printf.sprintf "create deny-read path %s" path)
                (create_dir_all path)
          in
          context
            (Printf.sprintf "apply deny-read ACE to %s" path)
            (add_deny_read_ace path)
        in
        (match result with
         | Error _ as err ->
             List.iter (fun p -> ignore (revoke_ace p)) !added_here;
             err
         | Ok added ->
             if added then added_here := !added_here @ [ path ];
             let key = lexical_path_key path in
             if not (List.mem key !seen) then begin
               seen := key :: !seen;
               applied := !applied @ [ path ]
             end;
             go rest)
  in
  go planned

type deny_read_state = (string * string list) list (* BTreeMap order *)

let deny_read_acl_state_file = "deny_read_acl_state.json"

let json_escape s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

(* serde_json::to_vec_pretty of {principals:{sid:[paths]}} *)
let deny_state_to_pretty_json state =
  let state = List.sort (fun (a, _) (b, _) -> compare a b) state in
  match state with
  | [] -> "{\n  \"principals\": {}\n}"
  | _ ->
      let entries =
        List.map
          (fun (sid, paths) ->
            let items =
              match paths with
              | [] -> "[]"
              | _ ->
                  "[\n"
                  ^ String.concat ",\n"
                      (List.map (fun p -> "      " ^ json_escape p) paths)
                  ^ "\n    ]"
            in
            "    " ^ json_escape sid ^ ": " ^ items)
          state
      in
      "{\n  \"principals\": {\n" ^ String.concat ",\n" entries ^ "\n  }\n}"

(* validate_state_file: reparse-point and multi-link
   guards in upstream order; GetFileInformationByHandle
   failure is the raw OS error. *)
let validate_state_file ~get_file_information =
  match get_file_information () with
  | Error msg -> Error msg
  | Ok (attributes, number_of_links) ->
      let file_attribute_reparse_point = 0x400 in
      let* () =
        ensure
          (attributes land file_attribute_reparse_point = 0)
          "state file is a reparse point"
      in
      ensure (number_of_links = 1) "state file has multiple links"

(* store_state: pretty-serialize first (context), then
   open-with-sharing-violation retry until the 2s deadline
   (25ms sleeps, injected clock), validate, write, set_len;
   whole inner closure wrapped in the write context. *)
let store_state ~now_ms ~sleep_ms ~open_for_write ~validate ~write_all
    ~set_len path state =
  let bytes = deny_state_to_pretty_json state in
  let deadline = now_ms () + 2000 in
  let rec open_loop () =
    match open_for_write path with
    | Ok file -> Ok file
    | Error (32 (* ERROR_SHARING_VIOLATION *), msg) when now_ms () < deadline ->
        sleep_ms 25;
        ignore msg;
        open_loop ()
    | Error (_, msg) -> Error msg
  in
  let inner =
    let* file = open_loop () in
    let* () = validate file in
    let* () = write_all file bytes in
    set_len file (String.length bytes)
  in
  context (Printf.sprintf "write deny-read ACL state %s" path) inner

(* sync_persistent_deny_read_acls: load (injected; its
   retry/malformed-rebuild semantics live in load_state,
   not a registered body), apply desired first, revoke
   stale previous paths for this SID only (best-effort),
   remove-or-insert the principal, store, return applied. *)
let sync_persistent_deny_read_acls ~sandbox_dir ~load_state ~apply ~revoke
    ~store ~codex_home ~principal_sid desired_paths =
  let state_path = path_join (sandbox_dir codex_home) deny_read_acl_state_file in
  let* state = load_state state_path in
  let previous =
    match List.assoc_opt principal_sid state with
    | Some paths -> paths
    | None -> []
  in
  let* applied = apply desired_paths in
  let desired_keys = List.map lexical_path_key applied in
  List.iter
    (fun path ->
      if not (List.mem (lexical_path_key path) desired_keys) then
        ignore (revoke path))
    previous;
  let state =
    if applied = [] then
      List.filter (fun (sid, _) -> sid <> principal_sid) state
    else
      (principal_sid, applied)
      :: List.filter (fun (sid, _) -> sid <> principal_sid) state
  in
  let* () = store state_path state in
  Ok applied

(* ---------- installation_record.rs ---------- *)

let installation_key = "SOFTWARE\\OpenAI\\Codex\\WindowsSandboxService"
let installation_value = "ProvisionedInstallation"
let installation_max_value_units = 4096

type installation_record = {
  user_sid : string;
  codex_home : string;
  session_id : int;
  desktop_installation : (bool * string) option;
  runtime : runtime_registration option;
}

and runtime_registration = {
  package_family : string;
  accounts : runtime_account list;
  metadata_roots : string list;
  ready_package : string option;
  retiring : string option;
}

and runtime_account = {
  cleanup_logon_pending : bool;
  account : [ `Offline | `Online ];
  account_user_sid : string;
  alias_path : string option;
}

(* load_from: RegGetValueW into a 4096-unit buffer;
   FILE_NOT_FOUND(2)/PATH_NOT_FOUND(3) is None, other
   status is the OS error under the read context; length
   must fit and be even, value must be NUL-terminated,
   UTF-16 decode and JSON parse each contextualized.
   [reg_get_value] returns (status, byte_length, units). *)
let installation_load_from ~reg_get_value ~parse_record key =
  let status, value_length, units = reg_get_value key installation_value in
  if status = 2 || status = 3 then Ok None
  else if status <> 0 then
    Error
      (Printf.sprintf
         "read protected sandbox installation record: %s (os error %d)"
         (match status with
          | 5 -> "Access is denied."
          | _ -> "registry error")
         status)
  else
    let* () =
      ensure
        (value_length <= installation_max_value_units * 2
         && value_length mod 2 = 0)
        "sandbox installation record has an invalid length"
    in
    let units =
      List.filteri (fun i _ -> i < value_length / 2) units
    in
    let* units =
      match List.rev units with
      | 0 :: rest -> Ok (List.rev rest)
      | _ -> Error "sandbox installation record is not null-terminated"
    in
    let* text =
      context "decode sandbox installation record" (string_of_utf16 units)
    in
    let* record =
      context "parse sandbox installation record" (parse_record text)
    in
    Ok (Some record)

(* save_to: serialize (context), to_wide appends the NUL,
   unit count including NUL must fit 4096, RegSetKeyValueW
   REG_SZ byte length is units*2, failure contextualized. *)
let installation_save_to ~serialize_record ~reg_set_key_value key record =
  let* text =
    context "serialize protected sandbox installation record"
      (serialize_record record)
  in
  let units = utf16_units text @ [ 0 ] in
  let* () =
    ensure
      (List.length units <= installation_max_value_units)
      "sandbox installation record exceeds its size limit"
  in
  let status =
    reg_set_key_value key installation_value units (List.length units * 2)
  in
  if status = 0 then Ok ()
  else
    Error
      (Printf.sprintf
         "persist protected sandbox installation record: registry error \
          (os error %d)"
         status)

(* ---------- runtime_ownership.rs ---------- *)

let core_installation_key =
  "SOFTWARE\\OpenAI\\Codex\\WindowsSandboxService\\RegisteredCore"

let app_core_runner_alias = "codex-core-command-runner.exe"
let offline_username = "CodexSandboxOffline"
let online_username = "CodexSandboxOnline"

(* RuntimeRegistration predicates (helpers of the
   registered bodies below and of app_package checks). *)
let runtime_can_resume_registration reg =
  reg.retiring = None
  && List.length reg.accounts = 2
  && (List.nth reg.accounts 0).account
     <> (List.nth reg.accounts 1).account
  && List.for_all
       (fun a -> a.alias_path <> None && not a.cleanup_logon_pending)
       reg.accounts

let runtime_ready_for_package reg full_name =
  runtime_can_resume_registration reg && reg.ready_package = Some full_name

let runtime_needs_refresh reg full_name =
  reg.ready_package <> Some full_name && runtime_can_resume_registration reg

let installation_runtime record =
  match record.runtime with
  | Some reg -> Ok reg
  | None -> Error "registered runtime ownership is missing"

(* runtime_mut: same missing wording as runtime(). *)
let installation_runtime_mut record = installation_runtime record

(* current_setup_user: OpenProcessToken(TOKEN_QUERY)
   failure is last-error under "query requesting setup
   identity"; SID bytes then account name under "resolve
   requesting setup identity"; never USERNAME. *)
let current_setup_user ~open_process_token ~get_user_sid_bytes
    ~account_name_from_sid =
  let* token =
    context "query requesting setup identity" (open_process_token ())
  in
  let* sid = get_user_sid_bytes token in
  context "resolve requesting setup identity" (account_name_from_sid sid)

(* load_installation: Core key first and must carry
   runtime state; parent key only as fallback. *)
let load_installation ~load_from =
  let* core = load_from core_installation_key in
  match core with
  | Some record ->
      let* () =
        ensure (record.runtime <> None)
          "Core installation record is missing runtime state"
      in
      Ok (Some record)
  | None -> load_from installation_key

(* flush_installation: open KEY_QUERY_VALUE, flush, close
   unconditionally after flush attempt, each failure
   contextualized separately. *)
let flush_installation ~reg_open_key ~reg_flush_key ~reg_close_key path =
  match reg_open_key path 0x0001 (* KEY_QUERY_VALUE *) with
  | Error status ->
      Error
        (Printf.sprintf "open runtime ownership record: registry error \
                         (os error %d)" status)
  | Ok key ->
      let status = reg_flush_key key in
      reg_close_key key;
      if status = 0 then Ok ()
      else
        Error
          (Printf.sprintf "flush runtime ownership record: registry error \
                           (os error %d)" status)

(* remove_installation: no record is Ok; registered Core
   refuses; delete parent value tolerating not-found,
   flush, best-effort prune empty key. *)
let remove_installation ~load ~reg_delete_key_value ~flush
    ~sh_delete_empty_key =
  let* record = load () in
  match record with
  | None -> Ok ()
  | Some record ->
      let* () =
        ensure (record.runtime = None)
          "registered Core ownership must be retired after service exit"
      in
      let status = reg_delete_key_value installation_key installation_value in
      if status = 0 || status = 2 || status = 3 then begin
        let* () = flush installation_key in
        ignore (sh_delete_empty_key installation_key);
        Ok ()
      end
      else
        Error
          (Printf.sprintf
             "remove protected legacy sandbox installation record: \
              registry error (os error %d)"
             status)

(* save_installation: runtime records go to the Core key,
   legacy to the parent; persist then flush same key. *)
let save_installation ~save_to ~flush record =
  let key =
    if record.runtime <> None then core_installation_key else installation_key
  in
  let* () = save_to key record in
  flush key

(* ---------- hide_users.rs ---------- *)

let userlist_key_path =
  "SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Winlogon\\\
   SpecialAccounts\\UserList"

(* create_userlist_key: RegCreateKeyExW non-volatile,
   KEY_WRITE; failure wording carries status + message. *)
let create_userlist_key ~reg_create_key ~format_last_error =
  match reg_create_key userlist_key_path with
  | Ok key -> Ok key
  | Error status ->
      Error
        (Printf.sprintf "RegCreateKeyExW failed: %d (%s)" status
           (format_last_error status))

(* hide_users_in_winlogon: create key, set each REG_DWORD
   0, per-user failure only logged, always Ok after key
   creation, key closed. *)
let hide_users_in_winlogon ~create_key ~reg_set_dword ~reg_close_key
    ~format_last_error ~log_note ~log_base usernames =
  let* key = create_key () in
  List.iter
    (fun username ->
      let status = reg_set_dword key username 0 in
      if status <> 0 then
        log_note
          (Printf.sprintf
             "hide users: failed to set UserList value for %s: %d (%s)"
             username status (format_last_error status))
          (Some log_base))
    usernames;
  reg_close_key key;
  Ok ()

(* hide_newly_created_users: empty list returns without
   touching the registry; failure logged, never raised. *)
let hide_newly_created_users ~hide_in_winlogon ~log_note ~log_base usernames =
  if usernames = [] then ()
  else
    match hide_in_winlogon usernames log_base with
    | Ok () -> ()
    | Error err ->
        log_note
          (Printf.sprintf
             "hide users: failed to update Winlogon UserList: %s" err)
          (Some log_base)

(* unhide_sandbox_users: missing key is Ok; each delete
   tolerates not-found, other errors accumulate joined
   by "; " after closing the key. *)
let unhide_sandbox_users ~reg_open_key ~reg_delete_value ~reg_close_key
    usernames =
  match reg_open_key userlist_key_path with
  | Error (2 | 3) -> Ok ()
  | Error status ->
      Error
        (Printf.sprintf "open sandbox hidden-user registry key: %d" status)
  | Ok key ->
      let errors = ref [] in
      List.iter
        (fun username ->
          match reg_delete_value key username with
          | 0 | 2 -> ()
          | status ->
              errors :=
                !errors
                @ [ Printf.sprintf "remove hidden sandbox user %s: %d"
                      username status ])
        usernames;
      reg_close_key key;
      if !errors = [] then Ok () else Error (String.concat "; " !errors)

(* hide_directory: INVALID_FILE_ATTRIBUTES is an error
   with last-error; already HIDDEN|SYSTEM is Ok(false)
   without a set call; set failure likewise worded. *)
let hide_directory ~get_file_attributes ~set_file_attributes
    ~format_last_error path =
  let file_attribute_hidden = 0x2 in
  let file_attribute_system = 0x4 in
  match get_file_attributes path with
  | Error err ->
      Error
        (Printf.sprintf "GetFileAttributesW failed for %s: %d (%s)" path err
           (format_last_error err))
  | Ok attrs ->
      let new_attrs = attrs lor file_attribute_hidden lor file_attribute_system in
      if new_attrs = attrs then Ok false
      else
        match set_file_attributes path new_attrs with
        | Ok () -> Ok true
        | Error err ->
            Error
              (Printf.sprintf "SetFileAttributesW failed for %s: %d (%s)" path
                 err (format_last_error err))

(* hide_current_user_profile_dir: no USERPROFILE or a
   nonexistent profile returns silently; log only on an
   actual change or on failure. *)
let hide_current_user_profile_dir ~userprofile ~exists ~hide_dir ~log_note
    ~log_base =
  match userprofile with
  | None -> ()
  | Some profile ->
      if not (exists profile) then ()
      else
        match hide_dir profile with
        | Ok true ->
            log_note
              (Printf.sprintf
                 "hide users: profile dir hidden for current user (%s)"
                 profile)
              (Some log_base)
        | Ok false -> ()
        | Error err ->
            log_note
              (Printf.sprintf
                 "hide users: failed to hide current user profile dir \
                  (%s): %s"
                 profile err)
              (Some log_base)

(* ---------- workspace_acl.rs ---------- *)

let protect_workspace_subdir ~is_dir ~add_deny_write_ace cwd subdir =
  let path = path_join cwd subdir in
  if is_dir path then add_deny_write_ace path else Ok false

let protect_workspace_codex_dir ~is_dir ~add_deny_write_ace cwd =
  protect_workspace_subdir ~is_dir ~add_deny_write_ace cwd ".codex"

let protect_workspace_agents_dir ~is_dir ~add_deny_write_ace cwd =
  protect_workspace_subdir ~is_dir ~add_deny_write_ace cwd ".agents"

(* ---------- launch_environment.rs ---------- *)

let launch_payload_env_arg = "--launch-payload-env"

(* needs_environment: strictly more than 24,000 UTF-16
   code units (helper of configure_command). *)
let launch_needs_environment payload = utf16_count payload > 24_000

(* configure_command: strip inherited transport keys
   first (in env order), then either the env-chunk form
   (--launch-payload-env + encoded envs) or the payload
   as a plain argument.  Returns (removed, args, envs). *)
let launch_configure_command ~env_keys ~is_transport_key ~encode payload =
  let removed = List.filter is_transport_key env_keys in
  if launch_needs_environment payload then
    let* envs = encode payload in
    Ok (removed, [ launch_payload_env_arg ], envs)
  else Ok (removed, [ payload ], [])

(* ---------- framed_io.rs read_frame +
     provisioning_protocol.rs read_provisioning_frame ---------- *)

let max_frame_len = 8 * 1024 * 1024

(* read_frame over an injected byte reader: UnexpectedEof
   on the 4-byte header (even partial, read_exact) is
   None; other header errors propagate; oversized length
   bails before reading the payload; payload read_exact
   errors and JSON errors propagate bare. *)
let framed_read_frame ~read_exact ~decode =
  match read_exact 4 with
  | Error `Unexpected_eof -> Ok None
  | Error (`Other msg) -> Error msg
  | Ok header ->
      let len =
        Char.code header.[0]
        lor (Char.code header.[1] lsl 8)
        lor (Char.code header.[2] lsl 16)
        lor (Char.code header.[3] lsl 24)
      in
      if len > max_frame_len then
        Error (Printf.sprintf "frame too large: %d" len)
      else
        let* payload =
          match read_exact len with
          | Ok bytes -> Ok bytes
          | Error `Unexpected_eof ->
              Error "failed to fill whole buffer"
          | Error (`Other msg) -> Error msg
        in
        let* message = decode payload in
        Ok (Some message)

let provisioning_protocol_version = 1
let sandbox_provisioning_pipe_name = "\\\\.\\pipe\\OpenAI.CodexSandbox"
let sandbox_group_changed = "sandbox group changed before authentication"

(* read_provisioning_frame is a direct delegation. *)
let read_provisioning_frame ~read_exact ~decode =
  framed_read_frame ~read_exact ~decode

(* ---------- dpapi.rs make_blob ---------- *)

(* CRYPT_INTEGER_BLOB shape: cbData is the byte length
   truncated to u32, pbData aliases the input (no copy);
   protect/unprotect pass UI_FORBIDDEN|LOCAL_MACHINE. *)
let dpapi_make_blob data =
  (String.length data land 0xFFFF_FFFF, data)

let dpapi_flags = 0x1 (* CRYPTPROTECT_UI_FORBIDDEN *)
                  lor 0x4 (* CRYPTPROTECT_LOCAL_MACHINE *)

(* ---------- service_diagnostics.rs record_stopped ---------- *)

(* Pairing decision: metrics present and service name
   resolvable, first registry read, then SCM re-query must
   still show SERVICE_STOPPED(1) with both exit codes
   unchanged and a second registry read identical to the
   first; only then emit the counter with reason label
   from the high u32 (1 = no_stop_recorded: the Starting
   record) and hresult from the low u32. *)
let service_record_stopped ~has_metrics ~service_name ~read_stop
    ~query_status ~status_state ~status_win32_exit ~status_service_exit
    ~emit =
  if not has_metrics then ()
  else
    match service_name with
    | None -> ()
    | Some _name ->
        let value = read_stop () in
        (match query_status () with
         | None -> ()
         | Some (state, win32_exit, service_exit) ->
             if state <> 1 (* SERVICE_STOPPED *)
                || win32_exit <> status_win32_exit
                || service_exit <> status_service_exit
                || read_stop () <> value
             then ()
             else begin
               ignore status_state;
               let reason =
                 match Int64.to_int (Int64.shift_right_logical value 32) with
                 | 1 -> "no_stop_recorded"
                 | 2 -> "stop_requested"
                 | 3 -> "shutdown"
                 | 4 -> "owner_removed"
                 | 5 -> "startup_failed"
                 | 6 -> "broker_failed"
                 | 7 -> "registration_interrupted"
                 | _ -> "unknown"
               in
               emit "codex.windows_sandbox.service_stopped"
                 [ ("last_reported_reason", reason);
                   ( "last_reported_hresult",
                     Printf.sprintf "0x%08Lx"
                       (Int64.logand value 0xFFFF_FFFFL) );
                   ("win32_exit_code", string_of_int status_win32_exit);
                   ("service_exit_code", string_of_int status_service_exit) ]
             end)

(* ---------- app_package.rs ---------- *)

(* requested_value: exactly "1", nothing else. *)
let app_requested_value = function Some "1" -> true | _ -> false

(* query_package_name: two-call sizing protocol.
   APPMODEL_ERROR_NO_PACKAGE(15700) on the sizing call is
   None; sizing must fail INSUFFICIENT_BUFFER(122) with
   1 < length <= max; read must succeed with 1 < length
   <= buffer; NUL-terminated, no interior NUL, UTF-16.
   [query length buffer] returns (status, length, units). *)
let app_query_package_name ~query ~max_length =
  let status, length, _ = query 0 [] in
  if status = 15700 then Ok None
  else
    let* () =
      ensure
        (status = 122 && length > 1 && length <= max_length)
        (Printf.sprintf "package name query failed: %d" status)
    in
    let buffer_len = length in
    let status, length, units = query buffer_len (List.init buffer_len (fun _ -> 0)) in
    let* () =
      ensure
        (status = 0 && length > 1 && length <= buffer_len)
        (Printf.sprintf "package name read failed: %d" status)
    in
    let units = List.filteri (fun i _ -> i < length) units in
    let* units =
      match List.rev units with
      | 0 :: rest -> Ok (List.rev rest)
      | _ -> Error "unterminated package name"
    in
    let* () = ensure (not (List.mem 0 units)) "invalid package name" in
    let* name = string_of_utf16 units in
    Ok (Some name)

(* process_package_name / current_package_full_name:
   max_length 32768, current process handle. *)
let app_process_package_name ~query =
  app_query_package_name ~query ~max_length:32768

let app_current_package_full_name ~query_current_process =
  app_process_package_name ~query:query_current_process

(* current_process_has_package_identity: identity absent
   is an error only when registered Core was requested. *)
let app_current_process_has_package_identity ~current_package_full_name
    ~registered_core_requested =
  let* name = current_package_full_name () in
  let has_identity = name <> None in
  let* () =
    ensure
      (has_identity || not (registered_core_requested ()))
      "registered Core process has no package identity"
  in
  Ok has_identity

(* staged_package_root: fixed 32768-unit buffer, status 0
   and 1 < length <= buffer, final NUL with no interior
   NUL, then canonicalize under its context. *)
let app_staged_package_root ~get_staged_package_path ~canonicalize name =
  let buffer_len = 32768 in
  let status, length, units = get_staged_package_path name buffer_len in
  let* () =
    ensure
      (status = 0 && length > 1 && length <= buffer_len)
      (Printf.sprintf "registered Core staged package query failed: %d"
         status)
  in
  let units = List.filteri (fun i _ -> i < length) units in
  let* () =
    ensure
      (match List.rev units with
       | 0 :: rest -> not (List.mem 0 rest)
       | _ -> false)
      "invalid registered Core staged package path"
  in
  let* path =
    string_of_utf16 (List.filteri (fun i _ -> i < length - 1) units)
  in
  context "resolve OS-staged package root" (canonicalize path)

(* verify_registered_core_runner: package identity, staged
   root, expected runner canonicalized, case-insensitive
   equality with <staged>/app/resources/
   codex-command-runner.exe, then process image query,
   length guard, canonicalize, case-insensitive equality
   with expected. *)
let app_verify_registered_core_runner ~process_package_name
    ~staged_package_root ~canonicalize ~query_process_image ~expected_runner =
  let* name = process_package_name () in
  let* name =
    match name with
    | Some name -> Ok name
    | None -> Error "registered Core runner has no package identity"
  in
  let* staged = staged_package_root (utf16_units name @ [ 0 ]) in
  let* expected =
    context "resolve registered Core runner" (canonicalize expected_runner)
  in
  let staged_runner =
    path_join (path_join (path_join staged "app") "resources")
      "codex-command-runner.exe"
  in
  let* () =
    ensure (eq_ignore_case expected staged_runner)
      "registered alias selected a different package identity"
  in
  let* length, units =
    match query_process_image 32768 with
    | Ok pair -> Ok pair
    | Error msg -> Error ("inspect registered Core runner image: " ^ msg)
  in
  let* () =
    ensure (length > 0 && length <= 32768)
      "invalid registered Core image length"
  in
  let* image_text =
    string_of_utf16 (List.filteri (fun i _ -> i < length) units)
  in
  let* image = canonicalize image_text in
  ensure (eq_ignore_case image expected)
    "registered alias selected a different runner image"

(* check_registration (helper): no package or no record
   is false; codex_home canonicalize error propagates
   (bare ?), runtime() missing propagates, then check. *)
let app_check_registration ~current_package_full_name ~load_installation
    ~canonicalize ~check home =
  let* package = current_package_full_name () in
  match package with
  | None -> Ok false
  | Some package -> (
      let* record = load_installation () in
      match record with
      | None -> Ok false
      | Some record ->
          let* home = canonicalize home in
          let* runtime = installation_runtime record in
          Ok (record.codex_home = home && check runtime package))

(* registered_setup_is_ready: both managed accounts must
   exist and not be UF_ACCOUNTDISABLE(0x2) before the
   registration check; flags lookup errors propagate. *)
let app_registered_setup_is_ready ~local_user_flags ~check_registration
    codex_home =
  let rec accounts = function
    | [] -> check_registration codex_home runtime_ready_for_package
    | account :: rest -> (
        let* flags = local_user_flags account in
        match flags with
        | None -> Ok false
        | Some flags when flags land 0x2 <> 0 -> Ok false
        | Some _ -> accounts rest)
  in
  accounts [ offline_username; online_username ]

(* registered_core_needs_refresh: needs_refresh check. *)
let app_registered_core_needs_refresh ~check_registration codex_home =
  check_registration codex_home runtime_needs_refresh

(* ---------- helper_materialization.rs ---------- *)

let command_runner_exe = "codex-command-runner.exe"

(* copy_runner_if_needed: sibling source, version suffix,
   destination under helper bin dir, validate log before
   copy, reused/recopied log after, return destination. *)
let helper_copy_runner_if_needed ~sibling_source_path ~helper_version_suffix
    ~helper_bin_dir ~materialized_file_name ~copy_from_source_if_needed
    ~log_note ~log_dir codex_home =
  let* source = sibling_source_path () in
  let* suffix = helper_version_suffix source in
  let destination =
    path_join (helper_bin_dir codex_home) (materialized_file_name suffix)
  in
  log_note
    (Printf.sprintf
       "helper copy: validating command-runner source=%s destination=%s"
       source destination)
    log_dir;
  let* outcome = copy_from_source_if_needed source destination in
  let action = match outcome with `Reused -> "reused" | `Recopied -> "recopied" in
  log_note
    (Printf.sprintf "helper copy: %s command-runner source=%s destination=%s"
       action source destination)
    log_dir;
  Ok destination

(* resolve_command_runner: registered Core takes the
   app-contained sibling path unconditionally (missing
   helper fails later, never PATH/copy); otherwise copy
   with legacy_lookup fallback on any copy error. *)
let helper_resolve_command_runner ~registered_core_requested ~current_exe
    ~copy_runner_if_needed ~legacy_lookup ~log_note ~log_dir codex_home =
  if registered_core_requested () then
    let* exe =
      context "resolve registered Core helper source" (current_exe ())
    in
    let direct_path =
      match path_parent exe with
      | Some dir -> path_join dir command_runner_exe
      | None -> command_runner_exe
    in
    log_note
      (Printf.sprintf
         "helper launch resolution: using app-contained command-runner \
          path %s"
         direct_path)
      log_dir;
    Ok direct_path
  else
    match copy_runner_if_needed codex_home log_dir with
    | Ok path ->
        log_note
          (Printf.sprintf
             "helper launch resolution: using copied command-runner path %s"
             path)
          log_dir;
        Ok path
    | Error err ->
        let fallback = legacy_lookup () in
        log_note
          (Printf.sprintf
             "helper copy failed for command-runner: %s; falling back to \
              legacy path %s"
             err fallback)
          log_dir;
        Ok fallback

(* resolve_exe_for_runtime: Registered returns source
   direct; no file name returns source; otherwise copy
   into helper bin dir, any copy error falls back to
   source.  Logs carry route=direct/materialized. *)
let helper_resolve_exe_for_runtime ~sandbox_dir ~helper_bin_dir
    ~copy_from_source_if_needed ~log_note ~source ~codex_home ~runtime =
  let log_dir = Some (sandbox_dir codex_home) in
  if runtime = `Registered then begin
    log_note
      (Printf.sprintf
         "helper executable resolution: route=direct source=%s selected=%s"
         source source)
      log_dir;
    source
  end
  else
    match path_file_name source with
    | None -> source
    | Some file_name -> (
        let destination = path_join (helper_bin_dir codex_home) file_name in
        match copy_from_source_if_needed source destination with
        | Ok _ ->
            log_note
              (Printf.sprintf
                 "helper executable resolution: route=materialized \
                  source=%s selected=%s"
                 source destination)
              log_dir;
            destination
        | Error err ->
            log_note
              (Printf.sprintf
                 "helper copy failed for executable: %s; falling back to \
                  legacy path %s"
                 err source)
              log_dir;
            source)

(* ---------- wfp_setup.rs ---------- *)

let wfp_setup_service_name = "codex-windows-sandbox-setup"
let wfp_setup_success_metric = "codex.windows_sandbox.wfp_setup_success"
let wfp_setup_failure_metric = "codex.windows_sandbox.wfp_setup_failure"

type wfp_setup_metric = {
  outcome : [ `Success | `Failure ];
  target_account : string;
  installed_filter_count : int;
  error : string option;
}

(* build_wfp_metrics_provider: no OTEL settings is None;
   otherwise BlockingHttpService{name, environment,
   version}.metrics(Statsig) under the init wording. *)
let wfp_build_metrics_provider ~metrics ~version = function
  | None -> Ok None
  | Some environment ->
      (match
         metrics ~name:wfp_setup_service_name ~environment ~version
       with
       | Ok provider -> Ok (Some provider)
       | Error err ->
           Error
             (Printf.sprintf
                "failed to initialize WFP setup metrics provider: %s" err))

(* emit_wfp_setup_metric: provider absent returns Ok;
   metrics absent still shuts the provider down; success
   tags target+count, failure tags target plus sanitized
   message only when present; counter errors propagate
   before shutdown (upstream ?), shutdown last. *)
let wfp_emit_setup_metric ~build_provider ~provider_metrics ~counter
    ~shutdown ~sanitize otel metric =
  let* provider = build_provider otel in
  match provider with
  | None -> Ok ()
  | Some provider ->
      let* () =
        match provider_metrics provider with
        | None -> Ok ()
        | Some metrics ->
            let target = sanitize metric.target_account in
            (match metric.outcome with
             | `Success ->
                 counter metrics wfp_setup_success_metric
                   [ ("target_account", target);
                     ( "installed_filter_count",
                       string_of_int metric.installed_filter_count ) ]
             | `Failure ->
                 let tags =
                   [ ("target_account", target) ]
                   @ (match metric.error with
                      | Some error -> [ ("message", sanitize error) ]
                      | None -> [])
                 in
                 counter metrics wfp_setup_failure_metric tags)
      in
      shutdown provider;
      Ok ()

(* emit_wfp_setup_metric_safely: panic and error both
   become log lines, never propagate. *)
let wfp_emit_setup_metric_safely ~emit ~log otel offline_username metric =
  match emit otel metric with
  | Ok () -> ()
  | Error err ->
      log
        (Printf.sprintf "failed to emit WFP setup metric for %s: %s"
           offline_username err)
  | exception Failure panic ->
      log
        (Printf.sprintf "WFP setup metric emission panicked for %s: %s"
           offline_username panic)

(* install_wfp_filters: catch_unwind around the account
   install; success/failure/panic each log and build the
   metric (panic error prefixed "panic: "), metric
   emission is the safe variant, then the original error
   (panic text included) is returned. *)
let wfp_install_filters ~install_for_account ~emit_safely ~log
    ~offline_username ~blocked_tcp otel =
  let metric =
    match install_for_account offline_username blocked_tcp with
    | Ok count ->
        log
          (Printf.sprintf
             "WFP setup succeeded for %s with %d installed filters"
             offline_username count);
        { outcome = `Success; target_account = offline_username;
          installed_filter_count = count; error = None }
    | Error err ->
        log (Printf.sprintf "WFP setup failed for %s: %s" offline_username err);
        { outcome = `Failure; target_account = offline_username;
          installed_filter_count = 0; error = Some err }
    | exception Failure panic ->
        log
          (Printf.sprintf "WFP setup panicked for %s: %s" offline_username
             panic);
        { outcome = `Failure; target_account = offline_username;
          installed_filter_count = 0; error = Some ("panic: " ^ panic) }
  in
  emit_safely otel offline_username metric;
  match metric.error with Some error -> Error error | None -> Ok ()

(* ---------- provisioning_client.rs ---------- *)

let registered_service_unavailable =
  "app runtime provisioning service is unavailable; refusing helper fallback"

let provisioning_timeout_ms = 120_000
let service_startup_timeout_ms = 5_000

let proxy_env_keys =
  [ "HTTP_PROXY"; "HTTPS_PROXY"; "ALL_PROXY"; "WS_PROXY"; "WSS_PROXY";
    "http_proxy"; "https_proxy"; "all_proxy"; "ws_proxy"; "wss_proxy" ]

(* loopback_proxy_port_from_url (setup.rs helper): trim,
   scheme split, authority to first '/', userinfo after
   last '@', [::1]:port or localhost/127.0.0.1:port,
   port parses u16 and is non-zero. *)
let loopback_proxy_port_from_url url =
  let trim s =
    let rec l i =
      if i < String.length s && (s.[i] = ' ' || s.[i] = '\t') then l (i + 1)
      else i
    in
    let rec r i =
      if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t') then r (i - 1) else i
    in
    let a = l 0 in
    let b = r (String.length s) in
    if b <= a then "" else String.sub s a (b - a)
  in
  let parse_port s =
    match int_of_string_opt s with
    | Some p when p > 0 && p <= 65535 && string_of_int p = s -> Some p
    | _ -> None
  in
  let url = trim url in
  match String.index_opt url ':' with
  | Some i when starts_with (String.sub url i (String.length url - i)) "://" ->
      let rest = String.sub url (i + 3) (String.length url - i - 3) in
      let authority =
        match String.index_opt rest '/' with
        | Some j -> String.sub rest 0 j
        | None -> rest
      in
      let host_port =
        match String.rindex_opt authority '@' with
        | Some j ->
            String.sub authority (j + 1) (String.length authority - j - 1)
        | None -> authority
      in
      if starts_with host_port "[" then
        match String.index_opt host_port ']' with
        | Some j when String.sub host_port 1 (j - 1) = "::1" ->
            let tail =
              String.sub host_port (j + 1) (String.length host_port - j - 1)
            in
            (match strip_prefix tail ":" with
             | Some port -> parse_port port
             | None -> None)
        | _ -> None
      else
        (match String.rindex_opt host_port ':' with
         | None -> None
         | Some j ->
             let host = String.sub host_port 0 j in
             let port =
               String.sub host_port (j + 1) (String.length host_port - j - 1)
             in
             if eq_ignore_case host "localhost" || host = "127.0.0.1" then
               parse_port port
             else None)
  | _ -> None

(* WindowsSandboxProxyListeners::from_proxy_environment:
   PROXY_ENV_KEYS in order, scheme before "://" on the
   trimmed value, loopback port required, http/https vs
   socks4/4a/5/5h buckets, each sorted and deduped. *)
let provisioning_listeners_from_proxy_environment env_map =
  let http = ref [] in
  let socks = ref [] in
  List.iter
    (fun key ->
      match List.assoc_opt key env_map with
      | None -> ()
      | Some value -> (
          let trimmed =
            let rec l i =
              if i < String.length value
                 && (value.[i] = ' ' || value.[i] = '\t')
              then l (i + 1) else i
            in
            let rec r i =
              if i > 0 && (value.[i - 1] = ' ' || value.[i - 1] = '\t')
              then r (i - 1) else i
            in
            let a = l 0 in
            let b = r (String.length value) in
            if b <= a then "" else String.sub value a (b - a)
          in
          match String.index_opt trimmed ':' with
          | Some i
            when starts_with
                   (String.sub trimmed i (String.length trimmed - i))
                   "://" -> (
              let scheme = lowercase (String.sub trimmed 0 i) in
              match loopback_proxy_port_from_url value with
              | None -> ()
              | Some port -> (
                  match scheme with
                  | "http" | "https" -> http := port :: !http
                  | "socks4" | "socks4a" | "socks5" | "socks5h" ->
                      socks := port :: !socks
                  | _ -> ()))
          | _ -> ()))
    proxy_env_keys;
  ( List.sort_uniq compare !http,
    List.sort_uniq compare !socks )

(* from_environment (both impls): settings pick Online
   identity iff network enabled, then offline proxy
   settings from env (non-offline identity yields empty
   ports + no local binding); listeners are default when
   network is enabled, else from proxy environment. *)
let provisioning_settings_from_environment ~network_enabled
    ~offline_proxy_settings env_map =
  let identity = if network_enabled then `Online else `Offline in
  offline_proxy_settings env_map identity

let provisioning_listeners_from_environment ~network_enabled env_map =
  if network_enabled then ([], [])
  else provisioning_listeners_from_proxy_environment env_map

(* refresh_registered_core_via_service: gate on the
   requested flag before any service contact. *)
let provisioning_refresh_registered_core ~registered_core_requested ~provision
    codex_home settings listeners =
  let* () =
    ensure (registered_core_requested ()) "registered Core is not enabled"
  in
  provision codex_home settings listeners `Refresh_registration

(* open_service: SCM connect first, service name
   resolution inside, OpenServiceW with caller access;
   each failure contextualized, manager handle dropped
   (closed) on every path. *)
let provisioning_open_service ~open_sc_manager ~service_name ~open_service
    ~close_handle access =
  match open_sc_manager () with
  | Error msg -> Error ("open service control manager: " ^ msg)
  | Ok manager -> (
      let result =
        let* name = service_name () in
        match open_service name access with
        | Ok service -> Ok service
        | Error msg -> Error ("open sandbox provisioning service: " ^ msg)
      in
      close_handle manager;
      result)

(* query_service_status: SERVICE_QUERY_STATUS(0x4) open,
   QueryServiceStatusEx failure contextualized, stopped
   state records diagnostics before returning status. *)
let provisioning_query_service_status ~open_service ~query_status_ex
    ~record_stopped =
  let* service = open_service 0x0004 in
  match query_status_ex service with
  | Error msg -> Error ("query sandbox provisioning service: " ^ msg)
  | Ok status ->
      let state, _, _ = status in
      if state = 1 (* SERVICE_STOPPED *) then record_stopped status service;
      Ok status

(* pipe_server_process_id: GetNamedPipeServerProcessId
   failure contextualized. *)
let provisioning_pipe_server_process_id ~get_named_pipe_server_process_id pipe =
  context "identify provisioning pipe server"
    (get_named_pipe_server_process_id pipe)

(* exchange_request: authenticate server first, deadline
   check before sending (TimedOut wording), write frame
   contextualized, then read_response. *)
let provisioning_exchange_request ~verify_server ~now_ms ~deadline_ms
    ~write_frame ~read_response pipe request =
  let* _pid = context "authenticate provisioning pipe server" (verify_server pipe) in
  if now_ms () >= deadline_ms then
    Error
      "sandbox provisioning deadline expired before sending request"
  else
    let* () =
      context "send sandbox provisioning request" (write_frame pipe request)
    in
    read_response pipe deadline_ms

(* send_service_request: connect None is Unavailable;
   registered-core refresh takes the retry path; exchange
   errors go through service_exchange_error (round 1);
   group-changed error response drops the pipe and
   retries once via group_change. *)
let provisioning_send_service_request ~connect ~deadline_ms ~refresh_retry
    ~exchange ~service_exchange_error ~group_change_retry request =
  let* pipe = connect deadline_ms in
  match pipe with
  | None -> Ok `Unavailable
  | Some pipe ->
      if request = `Registered_core_refresh then
        refresh_retry pipe request deadline_ms
      else
        (match exchange pipe request deadline_ms with
         | Error error ->
             service_exchange_error error (request = `Registered_core)
         | Ok (`Error_message msg) when msg = sandbox_group_changed ->
             group_change_retry request deadline_ms
         | Ok response -> Ok response)

(* start_windows_sandbox_service_for_setup: only a
   stopped service is started (SERVICE_START 0x10);
   already-running(1056) tolerated; does-not-exist(1060)
   and marked-for-delete(1072) from the whole chain are
   Ok, every other error propagates. *)
let provisioning_start_service_for_setup ~query_service_status ~open_service
    ~start_service =
  let result =
    let* status = query_service_status () in
    let state, _, _ = status in
    if state = 1 (* SERVICE_STOPPED *) then
      let* service =
        context "request permission to start sandbox service for setup"
          (open_service 0x0010)
      in
      match start_service service with
      | Ok () -> Ok ()
      | Error (1056, _) -> Ok ()
      | Error (_, msg) ->
          Error ("start sandbox service for setup: " ^ msg)
    else Ok ()
  in
  match result with
  | Ok () -> Ok ()
  | Error msg
    when starts_with msg "os error 1060" || starts_with msg "os error 1072" ->
      Ok ()
  | Error _ as err -> err

(* ---------- deepened registry ---------- *)

let deepened =
  [ ("windows-sandbox-rs/src/ssh_config_dependencies.rs",
     "ssh_config_dependency_paths");
    ("windows-sandbox-rs/src/ssh_config_dependencies.rs", "visit_config");
    ("windows-sandbox-rs/src/ssh_config_dependencies.rs", "include_paths");
    ("windows-sandbox-rs/src/ssh_config_dependencies.rs", "profile_path_arg");
    ("windows-sandbox-rs/src/deny_read_state.rs",
     "sync_persistent_deny_read_acls");
    ("windows-sandbox-rs/src/deny_read_state.rs", "store_state");
    ("windows-sandbox-rs/src/deny_read_state.rs", "validate_state_file");
    ("windows-sandbox-rs/src/deny_read_acl.rs", "apply_deny_read_acls");
    ("windows-sandbox-rs/src/installation_record.rs", "load_from");
    ("windows-sandbox-rs/src/installation_record.rs", "save_to");
    ("windows-sandbox-rs/src/runtime_ownership.rs", "runtime_mut");
    ("windows-sandbox-rs/src/runtime_ownership.rs", "current_setup_user");
    ("windows-sandbox-rs/src/runtime_ownership.rs", "load_installation");
    ("windows-sandbox-rs/src/runtime_ownership.rs", "remove_installation");
    ("windows-sandbox-rs/src/runtime_ownership.rs", "save_installation");
    ("windows-sandbox-rs/src/runtime_ownership.rs", "flush_installation");
    ("windows-sandbox-rs/src/hide_users.rs", "hide_newly_created_users");
    ("windows-sandbox-rs/src/hide_users.rs", "unhide_sandbox_users");
    ("windows-sandbox-rs/src/hide_users.rs", "hide_current_user_profile_dir");
    ("windows-sandbox-rs/src/hide_users.rs", "hide_users_in_winlogon");
    ("windows-sandbox-rs/src/hide_users.rs", "create_userlist_key");
    ("windows-sandbox-rs/src/hide_users.rs", "hide_directory");
    ("windows-sandbox-rs/src/workspace_acl.rs", "protect_workspace_codex_dir");
    ("windows-sandbox-rs/src/workspace_acl.rs",
     "protect_workspace_agents_dir");
    ("windows-sandbox-rs/src/workspace_acl.rs", "protect_workspace_subdir");
    ("windows-sandbox-rs/src/launch_environment.rs", "configure_command");
    ("windows-sandbox-rs/src/framed_io.rs", "read_frame");
    ("windows-sandbox-rs/src/provisioning_protocol.rs",
     "read_provisioning_frame");
    ("windows-sandbox-rs/src/dpapi.rs", "make_blob");
    ("windows-sandbox-rs/src/service_diagnostics.rs", "record_stopped");
    ("windows-sandbox-rs/src/app_package.rs", "requested_value");
    ("windows-sandbox-rs/src/app_package.rs", "current_package_full_name");
    ("windows-sandbox-rs/src/app_package.rs", "process_package_name");
    ("windows-sandbox-rs/src/app_package.rs", "query_package_name");
    ("windows-sandbox-rs/src/app_package.rs",
     "current_process_has_package_identity");
    ("windows-sandbox-rs/src/app_package.rs", "staged_package_root");
    ("windows-sandbox-rs/src/app_package.rs", "verify_registered_core_runner");
    ("windows-sandbox-rs/src/app_package.rs", "registered_setup_is_ready");
    ("windows-sandbox-rs/src/app_package.rs",
     "registered_core_needs_refresh");
    ("windows-sandbox-rs/src/helper_materialization.rs",
     "resolve_command_runner");
    ("windows-sandbox-rs/src/helper_materialization.rs",
     "resolve_exe_for_runtime");
    ("windows-sandbox-rs/src/helper_materialization.rs",
     "copy_runner_if_needed");
    ("windows-sandbox-rs/src/wfp_setup.rs", "build_wfp_metrics_provider");
    ("windows-sandbox-rs/src/wfp_setup.rs", "emit_wfp_setup_metric");
    ("windows-sandbox-rs/src/wfp_setup.rs", "emit_wfp_setup_metric_safely");
    ("windows-sandbox-rs/src/wfp_setup.rs", "install_wfp_filters");
    ("windows-sandbox-rs/src/provisioning_client.rs", "from_environment");
    ("windows-sandbox-rs/src/provisioning_client.rs",
     "from_proxy_environment");
    ("windows-sandbox-rs/src/provisioning_client.rs",
     "refresh_registered_core_via_service");
    ("windows-sandbox-rs/src/provisioning_client.rs",
     "start_windows_sandbox_service_for_setup");
    ("windows-sandbox-rs/src/provisioning_client.rs", "send_service_request");
    ("windows-sandbox-rs/src/provisioning_client.rs", "exchange_request");
    ("windows-sandbox-rs/src/provisioning_client.rs",
     "pipe_server_process_id");
    ("windows-sandbox-rs/src/provisioning_client.rs", "query_service_status");
    ("windows-sandbox-rs/src/provisioning_client.rs", "open_service") ]

let deepened_count = List.length deepened
