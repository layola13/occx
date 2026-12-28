(* Shallow-pin deepening round (2026-12-24): semantic 1:1
   transcription of the surfaces the completeness round only
   registered with shallow pins, where no production surface
   existed yet in this library.  Gateway enrollment, cloud
   daemon-update/helper bans and provider-auth composition
   already live in Codex_config_requirements; thread-config
   proto conversion already lives in
   Codex_config_thread_scoped_config.  This module carries:

   - git-utils/src/trust.rs discover_git_checkout /
     find_checkout / validate_checkout (linked-worktree
     pointer validation, forged-pointer rejection) and
     loader/mod.rs root_checkout_hooks_folder_for_dir +
     merge_root_checkout_project_hooks decision shape;
   - loader/mod.rs CredentialBrokerProjectState +
     apply_credential_broker_requirements and the
     self-contained strip-only project policy gate
     (self_contained_project_strip_policy);
   - plugin_edit.rs apply_user_plugin_config_edits_blocking
     over utils/path resolve_symlink_write_paths +
     write_atomically: edits follow a symlinked config.toml
     to its target and never replace the symlink itself.

   Copy complete first; wording/keys verbatim where upstream
   surfaces them. *)

module T = Codex_toml
module LS = Codex_config_layer_source
module Merge = Codex_config_merge

(* ---------- filesystem helpers (native POSIX host) ---------- *)

let read_file_opt path =
  try
    let ic = open_in_bin path in
    let len = in_channel_length ic in
    let contents = really_input_string ic len in
    close_in ic;
    Some contents
  with Sys_error _ | End_of_file -> None

let is_directory path =
  try (Unix.lstat path).Unix.st_kind = Unix.S_DIR
  with Unix.Unix_error _ -> false

let is_regular_file path =
  try (Unix.lstat path).Unix.st_kind = Unix.S_REG
  with Unix.Unix_error _ -> false

let is_symlink path =
  try (Unix.lstat path).Unix.st_kind = Unix.S_LNK
  with Unix.Unix_error _ -> false

let canonical path = try Unix.realpath path with Unix.Unix_error _ -> path

let normalize_lexical path =
  let absolute = String.length path > 0 && path.[0] = '/' in
  let segments =
    List.fold_left
      (fun acc segment ->
        match segment with
        | "" | "." -> acc
        | ".." -> ( match List.rev acc with [] -> [] | _ :: rest -> List.rev rest)
        | name -> acc @ [ name ])
      [] (String.split_on_char '/' path)
  in
  (if absolute then "/" else "") ^ String.concat "/" segments

let join_path base component =
  if String.length component > 0 && component.[0] = '/' then
    normalize_lexical component
  else normalize_lexical (base ^ "/" ^ component)

let parent_path path =
  let path = normalize_lexical path in
  match String.rindex_opt path '/' with
  | Some 0 -> Some "/"
  | Some i -> Some (String.sub path 0 i)
  | None -> None

let basename path =
  let path = normalize_lexical path in
  match String.rindex_opt path '/' with
  | Some i -> String.sub path (i + 1) (String.length path - i - 1)
  | None -> path

let trim_ascii s =
  let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let n = String.length s in
  let rec first i = if i < n && is_space s.[i] then first (i + 1) else i in
  let rec last i = if i > 0 && is_space s.[i - 1] then last (i - 1) else i in
  let a = first 0 and b = last n in
  if b <= a then "" else String.sub s a (b - a)

(* MAX_GIT_METADATA_FILE_BYTES (git-utils trust.rs) *)
let max_git_metadata_file_bytes = 64 * 1024

let read_metadata_file path =
  if (not (is_regular_file path)) || is_symlink path then None
  else
    match read_file_opt path with
    | Some contents
      when String.length contents <= max_git_metadata_file_bytes ->
        Some contents
    | _ -> None

(* read_gitdir_file: contents trimmed, "gitdir:" prefix, target
   resolved against the .git file's parent directory. *)
let read_gitdir_file dot_git_path =
  match read_metadata_file dot_git_path with
  | None -> None
  | Some contents -> (
      let contents = trim_ascii contents in
      let prefix = "gitdir:" in
      let plen = String.length prefix in
      if
        String.length contents <= plen
        || String.sub contents 0 plen <> prefix
      then None
      else
        let target =
          trim_ascii
            (String.sub contents plen (String.length contents - plen))
        in
        if target = "" then None
        else
          match parent_path dot_git_path with
          | Some parent -> Some (join_path parent target)
          | None -> None)

(* ---------- discover_git_checkout (git-utils trust.rs) ---------- *)

type git_checkout = { root : string; trust_root : string option }

(* find_checkout: nearest ancestor carrying a .git entry; a .git
   directory without HEAD is not a checkout, keep walking up. *)
let find_checkout dir =
  let rec go base =
    let dot_git = join_path base ".git" in
    if not (Sys.file_exists dot_git) then
      match parent_path base with
      | Some parent when parent <> base -> go parent
      | _ -> None
    else if
      (not (is_directory dot_git))
      || Sys.file_exists (join_path dot_git "HEAD")
    then Some base
    else
      match parent_path base with
      | Some parent when parent <> base -> go parent
      | _ -> None
  in
  go (normalize_lexical dir)

(* validate_checkout: a .git directory validates as itself; a
   .git file validates only as a registered linked worktree:
   gitdir under <common>/worktrees/<name>, its gitdir backlink
   naming this checkout's .git, its commondir naming <common>,
   and the main checkout owning that common directory.  Any
   mismatch (forged pointer) yields no trust root. *)
let validate_checkout root =
  let dot_git = join_path root ".git" in
  if is_directory dot_git then Some root
  else if not (is_regular_file dot_git) || is_symlink dot_git then None
  else
    match read_gitdir_file dot_git with
    | None -> None
    | Some git_dir ->
        if (not (is_directory git_dir)) || is_symlink git_dir then None
        else
          let canonical_git_dir = canonical git_dir in
          match parent_path canonical_git_dir with
          | None -> None
          | Some worktrees_dir ->
              if basename worktrees_dir <> "worktrees" then None
              else
                match parent_path worktrees_dir with
                | None -> None
                | Some common_dir -> (
                    match
                      ( read_metadata_file
                          (join_path canonical_git_dir "gitdir"),
                        read_metadata_file
                          (join_path canonical_git_dir "commondir") )
                    with
                    | Some gitdir_contents, Some commondir_contents -> (
                        let worktree_gitdir = trim_ascii gitdir_contents in
                        let commondir = trim_ascii commondir_contents in
                        if worktree_gitdir = "" || commondir = "" then None
                        else
                          let worktree_dot_git =
                            join_path canonical_git_dir worktree_gitdir
                          in
                          if basename worktree_dot_git <> ".git" then None
                          else
                            let linked_common_dir =
                              join_path canonical_git_dir commondir
                            in
                            match parent_path worktree_dot_git with
                            | None -> None
                            | Some registered_checkout ->
                                if
                                  canonical registered_checkout
                                  <> canonical root
                                  || canonical linked_common_dir
                                     <> canonical common_dir
                                then None
                                else
                                  (* main checkout owns the common dir *)
                                  match
                                    ( parent_path git_dir
                                      |> Option.fold ~none:None
                                           ~some:parent_path )
                                  with
                                  | None -> None
                                  | Some common_of_git_dir -> (
                                      match parent_path common_of_git_dir with
                                      | None -> None
                                      | Some main_root -> (
                                          let main_dot_git =
                                            join_path main_root ".git"
                                          in
                                          let main_git_dir =
                                            if is_directory main_dot_git then
                                              Some main_dot_git
                                            else
                                              read_gitdir_file main_dot_git
                                          in
                                          match main_git_dir with
                                          | Some main_git_dir
                                            when canonical main_git_dir
                                                 = canonical common_dir ->
                                              Some main_root
                                          | _ -> None)))
                    | _ -> None)

let discover_git_checkout dir =
  match find_checkout dir with
  | None -> None
  | Some root -> Some { root; trust_root = validate_checkout root }

(* root_checkout_hooks_folder_for_dir (loader/mod.rs): only a
   linked worktree (checkout root <> repo/trust root) redirects
   hooks to the matching directory of the main checkout. *)
let root_checkout_hooks_folder checkout dir =
  match checkout with
  | None -> None
  | Some { root = checkout_root; trust_root = Some repo_root }
    when checkout_root <> repo_root ->
      let dir = normalize_lexical dir in
      let prefix = checkout_root ^ "/" in
      if dir = checkout_root then Some (join_path repo_root ".codex")
      else if
        String.length dir > String.length prefix
        && String.sub dir 0 (String.length prefix) = prefix
      then
        let relative =
          String.sub dir (String.length prefix)
            (String.length dir - String.length prefix)
        in
        Some (join_path (join_path repo_root relative) ".codex")
      else None
  | Some _ -> None

(* merge_root_checkout_project_hooks: the worktree layer keeps
   its own config; its [hooks] table is replaced wholesale by
   the main checkout's hooks (or removed when the main
   checkout defines none).  A malformed main-checkout config
   is an error only when trusted; missing/non-directory hooks
   folder is an empty table. *)
let merge_root_checkout_hooks ~config ~hooks_folder ~trusted =
  match hooks_folder with
  | None -> Ok config
  | Some folder -> (
      let file = join_path folder "config.toml" in
      let root_config =
        match read_file_opt file with
        | None -> Ok (T.Table [])
        | Some contents -> (
            match T.parse contents with
            | Ok value -> Ok value
            | Error e ->
                if trusted then
                  Error
                    (Printf.sprintf
                       "Error parsing project hooks config file %s: %s" file
                       e.T.message)
                else Ok (T.Table []))
      in
      match root_config with
      | Error _ as e -> e
      | Ok root_config -> (
          match config with
          | T.Table entries ->
              let entries =
                List.filter (fun (k, _) -> k <> "hooks") entries
              in
              let entries =
                match T.get "hooks" root_config with
                | Some hooks -> entries @ [ ("hooks", hooks) ]
                | None -> entries
              in
              Ok (T.Table entries)
          | other -> Ok other))

(* ---------- credential broker project state (loader/mod.rs) ---------- *)

type credential_broker_project_state =
  | Broker_unconfigured
  | Broker_enabled
  | Broker_disabled

(* apply_credential_broker_requirements: credential masking
   (requirements feature pin wins over trusted config) forces
   the broker decision; otherwise an unconfigured broker stays
   unconfigured.  Enabled requires the network_proxy feature
   not pinned off and managed network not disabled. *)
let apply_credential_broker_requirements ~state
    ~requirements_credential_masking ~trusted_credential_masking
    ~requirements_network_proxy ~trusted_network_proxy_enabled
    ~managed_network_enabled =
  let credential_masking_enabled =
    match requirements_credential_masking with
    | Some value -> value
    | None -> Option.value trusted_credential_masking ~default:false
  in
  if (not credential_masking_enabled) && state = Broker_unconfigured then
    state
  else
    let enabled =
      credential_masking_enabled
      || (match requirements_network_proxy with
          | Some value -> value
          | None -> state = Broker_enabled || trusted_network_proxy_enabled)
    in
    if enabled && managed_network_enabled <> Some false then Broker_enabled
    else Broker_disabled

(* Initial broker state from trusted config (project_trust_context):
   features.network_proxy.credential_broker = true configures the
   broker, enabled only when the same table enables the proxy.
   Provider env keys come from the configured credentials table. *)
let credential_broker_state_of_trusted trusted =
  let network_proxy =
    T.get_path [ "features"; "network_proxy" ] trusted
  in
  let configured =
    match network_proxy with
    | Some table -> T.get "credential_broker" table = Some (T.Boolean true)
    | None -> false
  in
  if not configured then Broker_unconfigured
  else
    match network_proxy with
    | Some table when T.get "enabled" table = Some (T.Boolean true) ->
        Broker_enabled
    | _ -> Broker_disabled

let credential_broker_provider_env_keys trusted =
  match
    T.get_path [ "features"; "network_proxy"; "credentials" ] trusted
  with
  | Some (T.Table providers) ->
      List.concat_map
        (fun (_name, provider) ->
          let env =
            match T.get "env" provider with
            | Some (T.Array items) ->
                List.filter_map
                  (function T.String s -> Some s | _ -> None)
                  items
            | _ -> []
          in
          env
          @
          match T.get "url_prefix_from_env" provider with
          | Some (T.String s) -> [ s ]
          | _ -> [])
        providers
  | _ -> []

(* network-proxy credential_broker provider env keys
   (providers/github.rs + providers/openai.rs sources and context
   keys); matching is exact on POSIX. *)
let credential_broker_provider_env_key key =
  List.mem key
    [
      "GH_TOKEN";
      "GITHUB_TOKEN";
      "GH_ENTERPRISE_TOKEN";
      "GITHUB_ENTERPRISE_TOKEN";
      "GH_HOST";
      "OPENAI_API_KEY";
      "OPENAI_BASE_URL";
    ]

(* sanitize_project_config (loader/mod.rs): denylist removal in
   denylist order, protected feature filtering, broker-state
   dependent network_proxy/shell stripping, tui keymap permission
   keys.  Returns the sanitized config and ignored keys in
   upstream order. *)
let sanitize_project_config_broker ?(windows = false) ~broker
    ~trusted_provider_env_keys config =
  let ignored = ref [] in
  let note key = ignored := key :: !ignored in
  let remove_keys prefix keys entries =
    List.iter
      (fun k -> if List.mem_assoc k entries then note (prefix ^ k))
      keys;
    List.filter (fun (k, _) -> not (List.mem k keys)) entries
  in
  let entries_of = function T.Table entries -> entries | _ -> [] in
  match config with
  | T.Table entries ->
      let entries =
        remove_keys ""
          [
            "openai_base_url";
            "chatgpt_base_url";
            "apps_mcp_product_sku";
            "responses_api_metadata";
            "model_provider";
            "model_providers";
            "notify";
            "profile";
            "profiles";
            "experimental_realtime_webrtc_call_base_url";
            "experimental_realtime_ws_base_url";
            "otel";
          ]
          entries
      in
      let broker_configured = broker <> Broker_unconfigured in
      let sanitize_features features =
        let features =
          if broker = Broker_enabled then
            remove_keys "features." [ "shell_snapshot" ] features
          else features
        in
        let features =
          match List.assoc_opt "guardianv3" features with
          | Some (T.Array _) ->
              note "features.guardianv3";
              List.filter (fun (k, _) -> k <> "guardianv3") features
          | Some (T.Table guardian) ->
              let guardian =
                remove_keys "features.guardianv3."
                  [
                    "max_instruction_tokens";
                    "shadow_board_limit_mib";
                    "shadow_enabled";
                    "shadow_variant_split";
                  ]
                  guardian
              in
              let guardian =
                List.fold_left
                  (fun guardian (section, key) ->
                    match List.assoc_opt section guardian with
                    | Some (T.Array _) ->
                        note ("features.guardianv3." ^ section);
                        List.filter (fun (k, _) -> k <> section) guardian
                    | Some (T.Table settings) ->
                        let settings =
                          remove_keys
                            ("features.guardianv3." ^ section ^ ".")
                            [ key ] settings
                        in
                        (section, T.Table settings)
                        :: List.filter (fun (k, _) -> k <> section) guardian
                    | _ -> guardian)
                  guardian
                  [
                    ("housekeeper", "routing_instructions");
                    ("reviewer", "retrieval_instructions");
                  ]
              in
              ("guardianv3", T.Table guardian)
              :: List.filter (fun (k, _) -> k <> "guardianv3") features
          | _ -> features
        in
        let features =
          match List.assoc_opt "multi_agent_v2" features with
          | Some (T.Table multi_agent) ->
              let multi_agent =
                remove_keys "features.multi_agent_v2."
                  [ "message_board_remote" ] multi_agent
              in
              ("multi_agent_v2", T.Table multi_agent)
              :: List.filter (fun (k, _) -> k <> "multi_agent_v2") features
          | _ -> features
        in
        let features =
          remove_keys "features."
            [
              "respect_system_proxy";
              "system_proxy_fallback";
              "credential_masking";
              "guardianv3.shadow_enabled";
            ]
            features
        in
        match List.assoc_opt "network_proxy" features with
        | Some (T.Boolean _)
          when broker_configured ->
            note "features.network_proxy";
            List.filter (fun (k, _) -> k <> "network_proxy") features
        | Some (T.Table network_proxy) ->
            let network_proxy =
              remove_keys "features.network_proxy."
                [ "credential_broker"; "credentials" ] network_proxy
            in
            let network_proxy =
              if broker_configured then
                remove_keys "features.network_proxy." [ "enabled" ]
                  network_proxy
              else network_proxy
            in
            ("network_proxy", T.Table network_proxy)
            :: List.filter (fun (k, _) -> k <> "network_proxy") features
        | _ -> features
      in
      let entries =
        List.map
          (fun (key, value) ->
            match (key, value) with
            | "features", T.Table features ->
                (key, T.Table (sanitize_features features))
            | "shell_environment_policy", T.Table policy
              when broker = Broker_enabled ->
                let policy =
                  remove_keys "shell_environment_policy."
                    [ "experimental_use_profile" ] policy
                in
                let policy =
                  List.map
                    (fun (k, v) ->
                      match (k, v) with
                      | "set", T.Table overrides ->
                          ( k,
                            T.Table
                              (List.filter
                                 (fun (env_key, _) ->
                                   let upper =
                                     String.uppercase_ascii env_key
                                   in
                                   (* Custom credential keys match
                                      platform case: exact on POSIX,
                                      case-insensitive on Windows
                                      (loader/mod.rs sanitize). *)
                                   if
                                     upper = "ZDOTDIR" || upper = "BASH_ENV"
                                     || credential_broker_provider_env_key
                                          env_key
                                     || List.mem env_key
                                          trusted_provider_env_keys
                                     || (windows
                                        && List.exists
                                             (fun trusted ->
                                               String.uppercase_ascii trusted
                                               = upper)
                                             trusted_provider_env_keys)
                                   then (
                                     note
                                       ("shell_environment_policy.set."
                                      ^ env_key);
                                     false)
                                   else true)
                                 overrides) )
                      | _ -> (k, v))
                    policy
                in
                (key, T.Table policy)
            | "tui", T.Table tui -> (
                match List.assoc_opt "keymap" tui with
                | Some (T.Table keymap) -> (
                    match List.assoc_opt "chat" keymap with
                    | Some (T.Table chat) ->
                        let chat =
                          remove_keys "tui.keymap.chat."
                            [
                              "previous_permission_mode";
                              "next_permission_mode";
                            ]
                            chat
                        in
                        let keymap =
                          ("chat", T.Table chat)
                          :: List.filter (fun (k, _) -> k <> "chat") keymap
                        in
                        let tui =
                          ("keymap", T.Table keymap)
                          :: List.filter (fun (k, _) -> k <> "keymap") tui
                        in
                        (key, T.Table tui)
                    | _ -> (key, value))
                | _ -> (key, value))
            | _ -> (key, value))
          entries
      in
      ignore entries_of;
      (T.Table entries, List.rev !ignored)
  | other -> (other, [])

(* A project strip-only policy can only narrow broker access
   when no trusted hook gates it (loader/mod.rs): deny_unknown
   fields, every action strips at least one non-empty header,
   every hook is a pure redact hook. *)
let self_contained_project_strip_policy mitm =
  let entries_of = function T.Table entries -> entries | _ -> [] in
  let keys entries = List.map fst entries in
  let subset allowed entries =
    List.for_all (fun k -> List.mem k allowed) (keys entries)
  in
  match mitm with
  | T.Table entries when subset [ "actions"; "hooks" ] entries ->
      let actions =
        entries_of (Option.value (T.get "actions" mitm) ~default:(T.Table []))
      in
      let hooks =
        entries_of (Option.value (T.get "hooks" mitm) ~default:(T.Table []))
      in
      let action_ok (_, action) =
        match action with
        | T.Table fields when subset [ "strip_request_headers" ] fields -> (
            match T.get "strip_request_headers" action with
            | Some (T.Array headers) ->
                headers <> []
                && List.for_all
                     (function T.String h -> h <> "" | _ -> false)
                     headers
            | _ -> false)
        | _ -> false
      in
      let hook_ok (_, hook) =
        match hook with
        | T.Table fields ->
            let empty_list key =
              match T.get key hook with
              | None -> true
              | Some (T.Array []) -> true
              | _ -> false
            in
            subset
              [
                "host";
                "methods";
                "path_prefixes";
                "action";
                "schemes";
                "ports";
                "inject_request_headers";
              ]
              fields
            && empty_list "schemes" && empty_list "ports"
            && (match T.get "inject_request_headers" hook with
                | None -> true
                | Some (T.Table []) -> true
                | Some (T.Array []) -> true
                | _ -> false)
            && (match T.get "action" hook with
                | Some (T.Array actions) ->
                    List.for_all
                      (function T.String "redact" -> true | _ -> false)
                      actions
                | _ -> false)
        | _ -> false
      in
      List.for_all action_ok actions && List.for_all hook_ok hooks
  | _ -> false

(* project_permission_views + validate_project_mitm_profiles
   (loader/mod.rs, round 6): compare the permission layers with
   and without the repository's overrides.  A trusted repository
   can configure its sandbox, but cannot bind host credentials to
   a new destination: any project change to a profile's
   network.mitm (or its hook name set) is rejected unless there is
   no trusted/managed MITM anywhere and the project policy is a
   self-contained strip-only policy; inheritance (extends) of a
   credential-bearing profile and its ancestors cannot change.
   [layers] is low-to-high (source, config); [managed] carries
   (name, parent, has_mitm) for managed profiles. *)
let project_permission_views layers =
  let with_permissions =
    List.filter_map
      (fun (source, config) ->
        Option.map
          (fun permissions -> (source, permissions))
          (T.get "permissions" config))
      layers
  in
  if
    not
      (List.exists
         (fun (source, _) ->
           match source with LS.Project _ -> true | _ -> false)
         with_permissions)
  then None
  else
    let overlay permissions = T.Table [ ("permissions", permissions) ] in
    let trusted, effective =
      List.fold_left
        (fun (trusted, effective) (source, permissions) ->
          let effective =
            Merge.merge_toml_values effective (overlay permissions)
          in
          let trusted =
            match source with
            | LS.Project _ -> trusted
            | _ -> Merge.merge_toml_values trusted (overlay permissions)
          in
          (trusted, effective))
        (T.Table [], T.Table []) with_permissions
    in
    Some (trusted, effective)

let validate_project_mitm_profiles ~layers ~managed =
  match project_permission_views layers with
  | None -> Ok ()
  | Some (trusted, effective) ->
      let profiles_of view =
        match T.get "permissions" view with
        | Some (T.Table entries) -> entries
        | _ -> []
      in
      let trusted_profiles = profiles_of trusted in
      let effective_profiles = profiles_of effective in
      let mitm_of profile =
        Option.bind profile (fun p ->
            Option.bind (T.get "network" p) (T.get "mitm"))
      in
      let hook_names mitm =
        match Option.bind mitm (T.get "hooks") with
        | Some (T.Table hooks) -> List.map fst hooks
        | _ -> []
      in
      let has_trusted_mitm =
        List.exists
          (fun (_, profile) -> mitm_of (Some profile) <> None)
          trusted_profiles
        || List.exists (fun (_, _, has_mitm) -> has_mitm) managed
      in
      let profile_names =
        List.sort_uniq String.compare
          (List.map fst trusted_profiles @ List.map fst effective_profiles)
      in
      let credential_profiles = ref [] in
      let trusted_parents = ref [] in
      let effective_parents = ref [] in
      let rec check_profiles = function
        | [] -> Ok ()
        | name :: rest ->
            let original = List.assoc_opt name trusted_profiles in
            let merged = List.assoc_opt name effective_profiles in
            let original_mitm = mitm_of original in
            let merged_mitm = mitm_of merged in
            let changed =
              original_mitm <> merged_mitm
              || hook_names original_mitm <> hook_names merged_mitm
            in
            if
              changed
              && (has_trusted_mitm
                 || not
                      (match merged_mitm with
                      | Some mitm -> self_contained_project_strip_policy mitm
                      | None -> false))
            then
              Error
                (Printf.sprintf
                   "project configuration cannot change \
                    permissions.%s.network.mitm"
                   name)
            else begin
              if original_mitm <> None then
                credential_profiles := name :: !credential_profiles;
              trusted_parents :=
                ( name,
                  Option.bind original (T.get "extends") )
                :: !trusted_parents;
              effective_parents :=
                (name, Option.bind merged (T.get "extends"))
                :: !effective_parents;
              check_profiles rest
            end
      in
      let ( let* ) = Result.bind in
      let* () = check_profiles profile_names in
      List.iter
        (fun (name, parent, has_mitm) ->
          if has_mitm then
            credential_profiles := name :: !credential_profiles;
          let parent = Option.map (fun p -> T.String p) parent in
          trusted_parents := (name, parent) :: !trusted_parents;
          effective_parents := (name, parent) :: !effective_parents)
        managed;
      let visited = ref [] in
      let rec walk = function
        | [] -> Ok ()
        | name :: rest ->
            if List.mem name !visited then walk rest
            else begin
              visited := name :: !visited;
              let trusted_parent =
                Option.value (List.assoc_opt name !trusted_parents)
                  ~default:None
              in
              let effective_parent =
                Option.value (List.assoc_opt name !effective_parents)
                  ~default:None
              in
              if trusted_parent <> effective_parent then
                Error
                  (Printf.sprintf
                     "project configuration cannot change inheritance of \
                      MITM profile %s"
                     name)
              else
                let rest =
                  match trusted_parent with
                  | Some (T.String parent) -> parent :: rest
                  | _ -> rest
                in
                walk rest
            end
      in
      walk !credential_profiles

(* ---------- plugin edit symlink following (plugin_edit.rs) ---------- *)

type symlink_write_paths = { read_path : string option; write_path : string }

(* resolve_symlink_write_paths (utils/path): a symlinked
   config.toml is read and written through its target; the
   symlink itself is preserved.  A dangling symlink writes to
   its (missing) target and reads as absent. *)
let resolve_symlink_write_paths path =
  if is_symlink path then
    let target = Unix.readlink path in
    let resolved =
      match parent_path path with
      | Some parent -> join_path parent target
      | None -> normalize_lexical target
    in
    {
      read_path = (if Sys.file_exists resolved then Some resolved else None);
      write_path = resolved;
    }
  else
    {
      read_path = (if Sys.file_exists path then Some path else None);
      write_path = path;
    }

(* write_atomically: write a sibling temp file, then rename
   over the destination (never through a symlink at the
   destination itself, which resolve_symlink_write_paths has
   already dereferenced). *)
let write_atomically path contents =
  let tmp = path ^ ".tmp-occx" in
  let oc = open_out_bin tmp in
  output_string oc contents;
  close_out oc;
  Unix.rename tmp path

type plugin_config_edit =
  | Set_enabled of { plugin_key : string; enabled : bool }
  | Clear of { plugin_key : string }

(* set_plugin_enabled / clear_plugin (plugin_edit.rs): preserve
   sibling plugin fields; clearing the last plugin removes the
   empty [plugins] table; clearing a missing entry is a no-op. *)
let entries_of = function T.Table entries -> entries | _ -> []

let set_plugin_enabled config plugin_key enabled =
  let plugins =
    entries_of (Option.value (T.get "plugins" config) ~default:(T.Table []))
  in
  let existing =
    entries_of
      (Option.value (List.assoc_opt plugin_key plugins) ~default:(T.Table []))
  in
  let entry =
    T.Table
      (("enabled", T.Boolean enabled)
      :: List.filter (fun (k, _) -> k <> "enabled") existing)
  in
  T.Table
    (("plugins",
      T.Table
        ((plugin_key, entry)
        :: List.filter (fun (k, _) -> k <> plugin_key) plugins))
    :: List.filter (fun (k, _) -> k <> "plugins") (entries_of config))

let clear_plugin config plugin_key =
  match T.get "plugins" config with
  | None -> config
  | Some plugins ->
      let kept =
        List.filter (fun (k, _) -> k <> plugin_key) (entries_of plugins)
      in
      if kept = [] then
        T.Table (List.filter (fun (k, _) -> k <> "plugins") (entries_of config))
      else
        T.Table
          (("plugins", T.Table kept)
          :: List.filter (fun (k, _) -> k <> "plugins") (entries_of config))

(* apply_user_plugin_config_edits_blocking: empty edit list is
   a no-op without touching the filesystem; otherwise read
   (or create) the document through the symlink, apply edits,
   and write back atomically only when mutated. *)
let apply_user_plugin_config_edits ~codex_home edits =
  if edits = [] then Ok ()
  else
    let config_path = join_path codex_home "config.toml" in
    let paths = resolve_symlink_write_paths config_path in
    let document =
      match paths.read_path with
      | None -> Ok (T.Table [])
      | Some read_path -> (
          match read_file_opt read_path with
          | None -> Ok (T.Table [])
          | Some contents -> (
              match T.parse contents with
              | Ok value -> Ok value
              | Error e -> Error e.T.message))
    in
    match document with
    | Error _ as e -> e
    | Ok document ->
        let mutated =
          List.fold_left
            (fun (config, mutated) edit ->
              let next =
                match edit with
                | Set_enabled { plugin_key; enabled } ->
                    set_plugin_enabled config plugin_key enabled
                | Clear { plugin_key } -> clear_plugin config plugin_key
              in
              (next, mutated || next <> config))
            (document, false) edits
        in
        let config, mutated = mutated in
        if not mutated then Ok ()
        else (
          write_atomically paths.write_path (T.to_string config);
          Ok ())

let set_user_plugin_enabled_file ~codex_home ~plugin_key ~enabled =
  apply_user_plugin_config_edits ~codex_home
    [ Set_enabled { plugin_key; enabled } ]

let clear_user_plugin_file ~codex_home ~plugin_key =
  apply_user_plugin_config_edits ~codex_home [ Clear { plugin_key } ]
