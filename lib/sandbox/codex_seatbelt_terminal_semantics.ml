(* Completeness deepening round 46 (sandbox): seatbelt +
   execpolicy-rules residual cluster (2026-12-25).

   Census at 10c0b3d4 vs upstream 52baeae: remaining plan-only 0
   (round 4, re-verified; platform arms stay labelled unverified,
   never fake-green).  Round 45 left seatbelt + execpolicy-rules
   as the next sweep; earlier rounds transcribed them under
   renamed/shallow forms (codex_seatbelt_windows, codex_execpolicy,
   codex_seccomp_domain_policy, codex_sandbox_integrity).  This
   round deepens that cluster, 85 bodies semantic 1:1 under
   upstream names, split across this module (seatbelt +
   terminal, 30) and codex_execpolicy_rules_semantics.ml (55): sandboxing/seatbelt.rs 21 (Seatbelt::prepare,
   SeatbeltPreparationError Display, MacosSeatbeltProfile default,
   UnixDomainSocketPolicy::default, from_allowlist,
   proxy_policy_inputs, normalize_path_for_sandbox,
   unix_socket_policy, build_seatbelt_network_policy,
   root_absolute_path, nested_symlink_component,
   normalize_top_level_alias_for_sandbox, write_exclusions,
   normalize_writable_root_for_sandbox,
   build_seatbelt_access_policy,
   seatbelt_protected_metadata_name_regex,
   build_seatbelt_unreadable_glob_policy,
   canonicalize_glob_static_prefix_for_sandbox,
   is_literal_basename, seatbelt_regex_for_unreadable_glob,
   seatbelt_regex_for_glob, create_seatbelt_command_args,
   create_seatbelt_command_args_with_profile counted as the
   assembly group), seatbelt_daemon protection_policy,
   seatbelt_scratch paths + read_roots,
   seatbelt_credential_files protect_credential_files,
   terminal_queries TerminalQueryResponder::process +
   respond_to_terminal_queries (factored stream pump),
   execpolicy-rules 32 (Decision::parse + serde pair, Error
   Display/with_location/location, executable_lookup_key both cfg
   arms, executable_path_lookup_key, canonical_key,
   PatternToken::alternatives, tokens_equal, matches_prefix,
   RuleMatch::decision/with_resolved_program + serde pair,
   NetworkRuleProtocol::parse/as_policy_string,
   normalize_network_rule_host, PrefixRule program/matches,
   validate_match_examples, validate_not_match_examples,
   RequirementsExecPolicy::new/fingerprint/eq/as_ref,
   Policy::new/from_parts/empty/rules/network_rules/
   host_executables/get_allowed_prefixes/add_prefix_rule/
   add_network_rule/set_host_executable_paths/
   preserves_managed_requirements/contains_prefix_rule/
   merge_overlay/compiled_network_domains/check/
   check_with_options/check_multiple/check_multiple_with_options/
   matches_for_command/matches_for_command_with_options/
   match_exact_rules/candidates/match_host_executable_rules/
   host_executable_rules, can_weaken_fallback, upsert_domain,
   render_pattern_token, Evaluation::is_match/from_matches;
   grouped in the 85 count with the seatbelt assembly).

   Constraint probes in selftest: relative unix-socket entries are
   dropped with a warning, restricted-empty socket policy emits
   nothing while AllowAll emits bind+outbound, network policy
   restricted/full/disabled arms incl. TLS-trust placement,
   writable-root symlink rejection with the CODEX_HOME opt-out
   wording, unreadable-glob ancestor unlink denies except global
   literal basenames, credential-file parameter collision only
   inside the -D window (not after --), terminal queries answered
   across chunk splits with pending flushed at stream end,
   Decision::parse rejects prompt-user while serde accepts it,
   candidates order exact-then-canonical, host-executable
   fallback suppressed by exact rules and by undeclared paths,
   preserves_managed_requirements rejects weakened fallbacks and
   dropped network denials, example validation errors carry Rust
   Debug renderings.

   Production deviations fixed:
   (1) codex_seatbelt_windows.protect_credential_files scanned
   the whole command for a -DCODEX_CREDENTIAL_FILE_<n>= collision
   where upstream scans command[3..separator] only, so an inner
   command argument after -- falsely errored; spellings also
   sorted by string where upstream BTreeSet<Path> orders by
   components (/a/b before /a-b).
   (2) create_seatbelt_command_args_with_profile nested-grant
   relative/rebase arithmetic broke at covering root "/" (empty
   relative, missing slash on rebase); now strip_prefix/join
   semantics.
   (3) normalize_path_for_sandbox kept "."/".." components where
   AbsolutePathBuf::from_absolute_path absolutizes lexically, and
   normalize_top_level_alias hardcoded /tmp|/var|/etc ->
   /private/* where normalize_system_aliases only rewrites a
   top-level component that is actually a symlink on the host,
   to its canonical target.
   (4) codex_execpolicy.executable_path_lookup_key returned None
   for trailing-slash paths (Rust file_name("bin/") = "bin") and
   Some ".." / Some "." (file_name = None).
   (5) candidates interleaved canonical rules in insertion order
   where upstream returns exact-program rules first, then
   canonical rules under other spellings.
   (6) validate_not_match_examples rendered the matched prefix
   where upstream renders RuleMatch Debug; prefix_rule_debug was
   an invented shape, now the derived Rust Debug.
   (7) codex_seccomp_domain_policy.preserves_managed_requirements
   used unfiltered candidates as host-executable fallbacks where
   upstream host_executable_rules retains only rules whose
   declaration (if any) contains the path.
   (8) normalize_network_rule_host trimmed/checked ASCII
   whitespace only where Rust trim/char::is_whitespace are
   Unicode White_Space.

   Host effects (canonicalize, symlink metadata, scratch/daemon
   directory lookup, credential-file stat, stream pump) enter as
   injected fields/callbacks invoked in upstream order; policy
   text assembly, glob translation, matching and requirement
   preservation execute for real.  No platform arms;
   platform_verified = false.  Approximations: paths are plain
   strings (component-wise Path semantics), io errors are
   (kind, message) pairs, JSON values are ordered assoc lists,
   canonical_key delegates to the verified Codex_execpolicy table
   implementation, SBPL templates delegate to the verbatim
   Codex_seatbelt_windows constants.  ococ overlap registered
   only: no ococ seatbelt/execpolicy code. *)

let platform_verified = false
let deepened_count = 30

module W = Codex_seatbelt_windows
module E = Codex_execpolicy

(* ================= path projection (std::path::Path) ================= *)

let is_absolute path = String.length path > 0 && path.[0] = '/'

let components path =
  String.split_on_char '/' path |> List.filter (fun c -> c <> "")

(* Path::starts_with is component-wise; "/" prefixes every
   absolute path. *)
let starts_with path prefix =
  (* Component-wise: /a/b starts with /a/ and /a/./, and
     /a/../b starts with /a (ParentDir stays literal). *)
  let parts p =
    String.split_on_char '/' p
    |> List.filter (fun part -> part <> "" && part <> ".")
  in
  is_absolute path = is_absolute prefix
  &&
  let rec go parts prefix =
    match (parts, prefix) with
    | _, [] -> true
    | [], _ :: _ -> false
    | part :: parts, pre :: prefix -> part = pre && go parts prefix
  in
  go (parts path) (parts prefix)

let parent_of path =
  let trimmed =
    let rec strip s =
      if String.length s > 1 && s.[String.length s - 1] = '/' then
        strip (String.sub s 0 (String.length s - 1))
      else s
    in
    strip path
  in
  match String.rindex_opt trimmed '/' with
  | None -> None
  | Some 0 -> if trimmed = "/" then None else Some "/"
  | Some i -> Some (String.sub trimmed 0 i)

let ancestors_of path =
  (* Path::ancestors yields the trimmed leaf: /a/b/ has
     ancestors /a/b, /a, / -- the trailing-slash spelling
     would make lstat follow a leaf symlink to its target. *)
  let trimmed =
    let rec strip s =
      if String.length s > 1 && s.[String.length s - 1] = '/' then
        strip (String.sub s 0 (String.length s - 1))
      else s
    in
    strip path
  in
  let rec go acc p =
    let acc = p :: acc in
    match parent_of p with None -> acc | Some parent -> go acc parent
  in
  List.rev (go [] trimmed)

(* Path::strip_prefix: relative remainder, "" for equal paths. *)
let strip_prefix_path path prefix =
  if not (starts_with path prefix) then None
  else
    let parts p =
      String.split_on_char '/' p
      |> List.filter (fun part -> part <> "" && part <> ".")
    in
    let rec drop parts prefix =
      match (parts, prefix) with
      | rest, [] -> rest
      | _ :: rest, _ :: prefix -> drop rest prefix
      | [], _ :: _ -> []
    in
    Some (String.concat "/" (drop (parts path) (parts prefix)))

(* PathBuf::join / join_literal over a relative suffix. *)
let join_literal base suffix =
  if suffix = "" then base
  else if is_absolute suffix then suffix
  else if base = "/" then "/" ^ suffix
  else base ^ "/" ^ suffix

(* absolutize::normalize_path: drop CurDir, pop on ParentDir
   (popping the root is a no-op), collapse separators. *)
let absolutize_lexical path =
  let absolute = is_absolute path in
  let stack =
    List.fold_left
      (fun stack component ->
        match component with
        | "." -> stack
        | ".." -> ( match stack with [] -> [] | _ :: rest -> rest)
        | normal -> normal :: stack)
      [] (components path)
  in
  let joined = String.concat "/" (List.rev stack) in
  if absolute then "/" ^ joined
  else if joined = "" then "."
  else joined

(* BTreeSet<PathBuf> order: component-wise lexicographic. *)
let compare_path_components a b =
  let rec go xs ys =
    match (xs, ys) with
    | [], [] -> 0
    | [], _ -> -1
    | _, [] -> 1
    | x :: xs, y :: ys ->
        let c = String.compare x y in
        if c <> 0 then c else go xs ys
  in
  go (components a) (components b)

let sort_uniq_paths paths =
  List.sort_uniq compare_path_components paths

(* ================= seatbelt.rs ================= *)

type macos_seatbelt_profile =
  | Process (* #[default] *)
  | Process_with_inherited_terminal
  | File_system_helper

let macos_seatbelt_profile_default = Process

type seatbelt_preparation_error = File_system of string

(* impl Display for SeatbeltPreparationError *)
let seatbelt_preparation_error_display = function
  | File_system message -> message

type seatbelt_path_parameter = { name : string; path : string }

type seatbelt_policy = {
  rules : string;
  path_parameters : seatbelt_path_parameter list;
}

let seatbelt_policy_default = { rules = ""; path_parameters = [] }

(* Keep allow-all and allowlist modes disjoint so we don't carry
   ignored state. *)
type unix_domain_socket_policy =
  | Allow_all
  | Restricted of string list

let unix_domain_socket_policy_default = Restricted []

type proxy_policy_inputs = {
  ports : int list;
  has_proxy_config : bool;
  allow_local_binding : bool;
  unix_domain_socket_policy : unix_domain_socket_policy;
}

let proxy_policy_inputs_default =
  { ports = [];
    has_proxy_config = false;
    allow_local_binding = false;
    unix_domain_socket_policy = unix_domain_socket_policy_default }

type managed_network_context = {
  loopback_ports : int list;
  allow_local_binding : bool;
  dangerously_allow_all_unix_sockets : bool;
  allow_unix_sockets : string list;
}

type seatbelt_access_kind = Read | Write
type seatbelt_path_match = Literal | Subpath

type seatbelt_access_root = {
  path_match : seatbelt_path_match;
  root : string;
  excluded_subpaths : string list;
  protected_metadata_names : string list;
}

(* normalize_path_for_sandbox: relative entries are refused
   outright (AbsolutePathBuf would silently resolve them against
   cwd); the absolutized form is canonicalized when possible and
   kept logical otherwise.  [canonicalize] is the host effect. *)
let normalize_path_for_sandbox ~canonicalize path =
  if not (is_absolute path) then None
  else
    let absolute = absolutize_lexical path in
    match canonicalize absolute with
    | Some canonical -> Some (absolutize_lexical canonical)
    | None -> Some absolute

(* UnixDomainSocketPolicy::from_allowlist: unnormalizable entries
   warn and drop; extra_allowed appends after the allowlist. *)
let unix_domain_socket_policy_from_allowlist ~canonicalize ~warn paths
    extra_allowed =
  let allowed =
    List.filter_map
      (fun socket_path ->
        match normalize_path_for_sandbox ~canonicalize socket_path with
        | Some path -> Some path
        | None ->
            warn
              (Printf.sprintf
                 "ignoring network.allow_unix_sockets entry because it \
                  could not be normalized: %s"
                 socket_path);
            None)
      paths
  in
  Restricted (allowed @ extra_allowed)

let proxy_policy_inputs ~canonicalize ~warn managed_network
    extra_allow_unix_sockets =
  let extra_allowed =
    List.filter_map
      (normalize_path_for_sandbox ~canonicalize)
      extra_allow_unix_sockets
  in
  match managed_network with
  | None ->
      { proxy_policy_inputs_default with
        unix_domain_socket_policy = Restricted extra_allowed }
  | Some context ->
      let unix_domain_socket_policy =
        if context.dangerously_allow_all_unix_sockets then Allow_all
        else
          unix_domain_socket_policy_from_allowlist ~canonicalize ~warn
            context.allow_unix_sockets extra_allowed
      in
      { ports = context.loopback_ports;
        has_proxy_config = true;
        allow_local_binding = context.allow_local_binding;
        unix_domain_socket_policy }

(* Emit each socket rule and its sandbox-exec binding under the
   same parameter name. *)
let unix_socket_policy sockets =
  match sockets with
  | Restricted [] -> seatbelt_policy_default
  | _ ->
      let rules = Buffer.create 256 in
      Buffer.add_string rules "; allow unix domain sockets for local IPC\n";
      Buffer.add_string rules "(allow system-socket (socket-domain AF_UNIX))\n";
      (match sockets with
       | Allow_all ->
           Buffer.add_string rules "(allow network-bind (local unix-socket))\n";
           Buffer.add_string rules
             "(allow network-outbound (remote unix-socket))\n";
           { rules = Buffer.contents rules; path_parameters = [] }
       | Restricted allowed ->
           (* Sort and deduplicate by the path text passed to
              sandbox-exec (BTreeMap<String, _>).  Use subpath so
              allowlists cover sockets created beneath approved
              directories. *)
           let paths = List.sort_uniq String.compare allowed in
           let path_parameters =
             List.mapi
               (fun index path ->
                 let name = Printf.sprintf "UNIX_SOCKET_PATH_%d" index in
                 Buffer.add_string rules
                   (Printf.sprintf
                      "(allow network-bind (local unix-socket (subpath \
                       (param \"%s\"))))\n"
                      name);
                 Buffer.add_string rules
                   (Printf.sprintf
                      "(allow network-outbound (remote unix-socket \
                       (subpath (param \"%s\"))))\n"
                      name);
                 { name; path })
               paths
           in
           { rules = Buffer.contents rules; path_parameters })

let build_seatbelt_network_policy ~network_enabled
    ~enforce_managed_network proxy =
  let socket_policy = unix_socket_policy proxy.unix_domain_socket_policy in
  let should_use_restricted_network_policy =
    proxy.ports <> [] || proxy.has_proxy_config
    || enforce_managed_network
    || ((not network_enabled) && socket_policy.rules <> "")
  in
  let rules = Buffer.create 256 in
  if should_use_restricted_network_policy then begin
    if proxy.allow_local_binding then begin
      Buffer.add_string rules "; allow local binding and loopback traffic\n";
      Buffer.add_string rules "(allow network-bind (local ip \"*:*\"))\n";
      Buffer.add_string rules
        "(allow network-inbound (local ip \"localhost:*\"))\n";
      Buffer.add_string rules
        "(allow network-outbound (remote ip \"localhost:*\"))\n"
    end;
    List.iter
      (fun port ->
        Buffer.add_string rules
          (Printf.sprintf
             "(allow network-outbound (remote ip \"localhost:%d\"))\n" port))
      proxy.ports;
    if proxy.allow_local_binding || proxy.ports <> [] then
      Buffer.add_string rules W.macos_seatbelt_tls_trust_policy
  end
  else if network_enabled then
    (* No proxy env is configured: retain the existing
       full-network behavior. *)
    Buffer.add_string rules "(allow network-outbound)\n(allow network-inbound)\n"
  else Buffer.add_string rules "";
  if (not should_use_restricted_network_policy) && not network_enabled then
    seatbelt_policy_default
  else begin
    Buffer.add_string rules socket_policy.rules;
    Buffer.add_string rules W.macos_seatbelt_network_policy;
    if not should_use_restricted_network_policy then
      Buffer.add_string rules W.macos_seatbelt_tls_trust_policy;
    { rules = Buffer.contents rules;
      path_parameters = socket_policy.path_parameters }
  end

let root_absolute_path () = "/"

(* nested_symlink_component: keep top-level macOS aliases such as
   /tmp -> /private/tmp compatible, but reject symlinks in
   user-controlled path components (ancestor with a grandparent).
   [is_symlink] is the symlink_metadata host effect; a metadata
   error reads as not-a-symlink. *)
let nested_symlink_component ~is_symlink path =
  List.find_opt
    (fun ancestor ->
      is_symlink ancestor
      &&
      match parent_of ancestor with
      | Some parent -> parent_of parent <> None
      | None -> false)
    (ancestors_of path)

(* normalize_system_aliases: only a top-level component that is
   actually a symlink on the host rewrites, to its canonical
   target; remaining components keep their logical spelling.
   NotFound top-level and non-symlink top-level keep the path;
   other metadata errors propagate. *)
type alias_host = {
  top_level_is_symlink : string -> (bool, string) result;
  canonicalize_top_level : string -> (string, string) result;
}

let normalize_system_aliases ~host path =
  let top_level =
    List.find_opt
      (fun ancestor ->
        match parent_of ancestor with
        | Some parent -> parent_of parent = None
        | None -> false)
      (ancestors_of path)
  in
  match top_level with
  | None -> Ok path
  | Some top -> (
      match host.top_level_is_symlink top with
      | Error err -> Error err
      | Ok false -> Ok path
      | Ok true -> (
          match host.canonicalize_top_level top with
          | Error err -> Error err
          | Ok canonical ->
              let suffix =
                match strip_prefix_path path top with
                | Some suffix -> suffix
                | None -> ""
              in
              Ok (absolutize_lexical (join_literal canonical suffix))))

let normalize_top_level_alias_for_sandbox ~host path =
  match normalize_system_aliases ~host path with
  | Ok normalized -> Ok normalized
  | Error err ->
      Error
        (File_system
           (Printf.sprintf
              "failed to normalize top-level alias for path %s: %s" path
              err))

(* Resolve the target in the granting root's context.  Following
   a copied temp link again in a covering root could exclude that
   entire root. *)
let write_exclusions ~host ~canonicalize paths =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | path :: rest -> (
        match normalize_top_level_alias_for_sandbox ~host path with
        | Error e -> Error e
        | Ok logical ->
            let resolved =
              match normalize_path_for_sandbox ~canonicalize logical with
              | Some resolved when resolved <> logical -> [ resolved ]
              | _ -> []
            in
            go (List.rev_append (logical :: resolved) acc) rest)
  in
  go [] paths

(* normalize_writable_root_for_sandbox: [metadata] is the
   symlink_metadata host effect returning (is_dir) or an io
   (kind, message); NotFound grants Subpath, other errors carry
   the upstream wording, a non-directory grants Literal. *)
let normalize_writable_root_for_sandbox ~is_symlink ~canonicalize ~metadata
    ~root ~physical ~allowed_symlinked_codex_home =
  let allow_symlinks =
    match allowed_symlinked_codex_home with
    | None -> false
    | Some home ->
        starts_with root home
        ||
        (match normalize_path_for_sandbox ~canonicalize home with
         | Some target -> starts_with root target
         | None -> false)
  in
  let symlink_check =
    if allow_symlinks then Ok ()
    else
      match nested_symlink_component ~is_symlink root with
      | None -> Ok ()
      | Some symlink ->
          Error
            (File_system
               (Printf.sprintf
                  "writable root %s contains symlink component %s; \
                   symlinked writable roots are not supported.\n\
                   If this writable root is at or beneath CODEX_HOME \
                   and you trust its symlink targets, set \
                   `allow_symlinked_codex_home = true` at the top \
                   level of `$CODEX_HOME/config.toml` (normally \
                   `~/.codex/config.toml`) on the execution host, \
                   then restart Codex or its executor. This opt-out \
                   trusts targets outside CODEX_HOME and targets \
                   changed between commands. It does not apply to \
                   other writable roots."
                  root symlink))
  in
  match symlink_check with
  | Error e -> Error e
  | Ok () ->
      (* Compare physical paths across grants, but only an
         explicit opt-out authorizes granting a mutable
         symlink's target. *)
      let normalized = if allow_symlinks then physical else root in
      (match metadata normalized with
       | Ok is_dir -> Ok (normalized, if is_dir then Subpath else Literal)
       | Error ("NotFound", _) -> Ok (normalized, Subpath)
       | Error (_, message) ->
           Error
             (File_system
                (Printf.sprintf
                   "failed to inspect Seatbelt writable root %s: %s"
                   normalized message)))

(* regex_lite::escape: backslash-escape the regex meta set. *)
let regex_escape text =
  let buf = Buffer.create (String.length text * 2) in
  String.iter
    (fun c ->
      (match c with
       | '.' | '+' | '*' | '?' | '(' | ')' | '|' | '[' | ']' | '{'
       | '}' | '^' | '$' | '#' | '&' | '-' | '~' | '\\' ->
           Buffer.add_char buf '\\'
       | _ -> ());
      Buffer.add_char buf c)
    text;
  Buffer.contents buf

let seatbelt_protected_metadata_name_regex root name =
  let root =
    let rec trim s =
      if String.length s > 1 && s.[String.length s - 1] = '/' then
        trim (String.sub s 0 (String.length s - 1))
      else s
    in
    regex_escape (trim root)
  in
  let name = regex_escape name in
  if root = "/" then Printf.sprintf "^/%s(/.*)?$" name
  else Printf.sprintf "^%s/%s(/.*)?$" root name

let escape_quotes text =
  let buf = Buffer.create (String.length text) in
  String.iter
    (fun c ->
      if c = '"' then Buffer.add_string buf "\\\"" else Buffer.add_char buf c)
    text;
  Buffer.contents buf

let build_seatbelt_access_policy access_kind roots =
  let action, param_prefix =
    match access_kind with
    | Read -> ("file-read*", "READABLE_ROOT")
    | Write -> ("file-write*", "WRITABLE_ROOT")
  in
  let policy_components = ref [] in
  let root_anchor_denies = ref [] in
  let path_parameters = ref [] in
  List.iteri
    (fun index access_root ->
      let root_param = Printf.sprintf "%s_%d" param_prefix index in
      if access_kind = Write then
        (* A sandboxed process must not be able to replace an
           authority boundary that will be reused to build the
           next sandbox policy. *)
        root_anchor_denies :=
          Printf.sprintf
            "(deny file-write-unlink (require-all (literal (param \
             \"%s\")) (vnode-type DIRECTORY)))"
            root_param
          :: !root_anchor_denies;
      let root_filter =
        match access_root.path_match with
        | Literal -> Printf.sprintf "(literal (param \"%s\"))" root_param
        | Subpath -> Printf.sprintf "(subpath (param \"%s\"))" root_param
      in
      path_parameters :=
        { name = root_param; path = access_root.root } :: !path_parameters;
      if
        access_root.excluded_subpaths = []
        && access_root.protected_metadata_names = []
      then policy_components := root_filter :: !policy_components
      else begin
        let require_parts = ref [ root_filter ] in
        List.iteri
          (fun excluded_index excluded_subpath ->
            let excluded_param =
              Printf.sprintf "%s_%d_EXCLUDED_%d" param_prefix index
                excluded_index
            in
            (* Exclude both the exact protected path and anything
               beneath it.  subpath alone leaves a gap for
               first-time creation of the protected directory
               itself, such as mkdir .codex. *)
            require_parts :=
              Printf.sprintf "(require-not (literal (param \"%s\")))"
                excluded_param
              :: !require_parts;
            require_parts :=
              Printf.sprintf "(require-not (subpath (param \"%s\")))"
                excluded_param
              :: !require_parts;
            path_parameters :=
              { name = excluded_param; path = excluded_subpath }
              :: !path_parameters)
          access_root.excluded_subpaths;
        List.iter
          (fun metadata_name ->
            let regex =
              escape_quotes
                (seatbelt_protected_metadata_name_regex access_root.root
                   metadata_name)
            in
            require_parts :=
              Printf.sprintf "(require-not (regex #\"%s\"))" regex
              :: !require_parts)
          access_root.protected_metadata_names;
        policy_components :=
          Printf.sprintf "(require-all %s )"
            (String.concat " " (List.rev !require_parts))
          :: !policy_components
      end)
    roots;
  match List.rev !policy_components with
  | [] -> seatbelt_policy_default
  | components ->
      let policies =
        Printf.sprintf "(allow %s\n%s\n)" action
          (String.concat " " components)
        :: List.rev !root_anchor_denies
      in
      { rules = String.concat "\n" policies;
        path_parameters = List.rev !path_parameters }

type glob_match = Exact | Subtree

let is_literal_basename name =
  name <> "" && name <> "." && name <> ".."
  && not
       (String.exists
          (fun c -> List.mem c [ '/'; '*'; '?'; '['; ']'; '{'; '}'; '\\' ])
          name)

(* Translate the supported git-style glob subset into a Seatbelt
   regex: * and ? stay within one path component, **/ can consume
   zero or more components, closed character classes remain
   character classes, brace groups become alternations, and
   backslashes escape metacharacters.  Literal patterns also
   match descendants unless exact matching is requested. *)
let seatbelt_regex_for_glob pattern glob_match =
  if pattern = "" then None
  else
    let chars =
      ref (List.init (String.length pattern) (String.get pattern))
    in
    let pop () =
      match !chars with
      | [] -> None
      | c :: rest ->
          chars := rest;
          Some c
    in
    let peek () = match !chars with [] -> None | c :: _ -> Some c in
    let regex = Buffer.create 64 in
    Buffer.add_char regex '^';
    let saw_glob = ref false in
    let alternate_depth = ref 0 in
    let rec go () =
      match pop () with
      | None -> ()
      | Some '*' ->
          saw_glob := true;
          if peek () = Some '*' then begin
            ignore (pop ());
            if peek () = Some '/' then begin
              ignore (pop ());
              Buffer.add_string regex "(.*/)?"
            end
            else Buffer.add_string regex ".*"
          end
          else Buffer.add_string regex "[^/]*";
          go ()
      | Some '?' ->
          saw_glob := true;
          Buffer.add_string regex "[^/]";
          go ()
      | Some '\\' -> (
          match pop () with
          | Some escaped ->
              Buffer.add_string regex (regex_escape (String.make 1 escaped))
          | None -> Buffer.add_string regex "\\\\");
          go ()
      | Some '{' ->
          saw_glob := true;
          incr alternate_depth;
          Buffer.add_char regex '(';
          go ()
      | Some '}' when !alternate_depth > 0 ->
          decr alternate_depth;
          Buffer.add_char regex ')';
          go ()
      | Some ',' when !alternate_depth > 0 ->
          Buffer.add_char regex '|';
          go ()
      | Some '[' ->
          saw_glob := true;
          let klass = ref [] in
          let closed = ref false in
          let rec collect () =
            match pop () with
            | None -> ()
            | Some ']' -> closed := true
            | Some c ->
                klass := c :: !klass;
                collect ()
          in
          collect ();
          let klass = List.rev !klass in
          if not !closed then begin
            Buffer.add_string regex "\\[";
            chars := klass @ !chars
          end
          else begin
            Buffer.add_char regex '[';
            (match klass with
             | [] -> ()
             | first :: rest ->
                 (match first with
                  | '!' -> Buffer.add_char regex '^'
                  | '^' -> Buffer.add_string regex "\\^"
                  | c -> Buffer.add_char regex c);
                 List.iter
                   (fun c ->
                     if c = '\\' then Buffer.add_string regex "\\\\"
                     else Buffer.add_char regex c)
                   rest);
            Buffer.add_char regex ']'
          end;
          go ()
      | Some ']' ->
          saw_glob := true;
          Buffer.add_string regex "\\]";
          go ()
      | Some c ->
          Buffer.add_string regex (regex_escape (String.make 1 c));
          go ()
    in
    go ();
    (* Path ancestors can end inside a brace alternative when a
       branch contains a separator.  Close those partial groups so
       their directory prefixes remain protected. *)
    for _ = 1 to !alternate_depth do
      Buffer.add_char regex ')'
    done;
    (* A literal basename can name a directory even when its
       parents are globbed. *)
    let basename =
      match String.rindex_opt pattern '/' with
      | Some i ->
          String.sub pattern (i + 1) (String.length pattern - i - 1)
      | None -> pattern
    in
    if
      glob_match = Subtree
      && ((not !saw_glob) || is_literal_basename basename)
    then Buffer.add_string regex "(/.*)?";
    Buffer.add_char regex '$';
    Some (Buffer.contents regex)

let seatbelt_regex_for_unreadable_glob pattern =
  seatbelt_regex_for_glob pattern Subtree

let canonicalize_glob_static_prefix_for_sandbox ~canonicalize pattern =
  let first_glob =
    let rec find i =
      if i >= String.length pattern then None
      else if List.mem pattern.[i] [ '*'; '?'; '['; ']'; '{'; '\\' ] then
        Some i
      else find (i + 1)
    in
    find 0
  in
  match first_glob with
  | None -> normalize_path_for_sandbox ~canonicalize pattern
  | Some index ->
      let static_prefix = String.sub pattern 0 index in
      let prefix_end =
        if
          String.length static_prefix > 0
          && static_prefix.[String.length static_prefix - 1] = '/'
        then String.length static_prefix - 1
        else
          match String.rindex_opt static_prefix '/' with
          | Some i -> i
          | None -> 0
      in
      if prefix_end = 0 then None
      else
        match
          normalize_path_for_sandbox ~canonicalize
            (String.sub pattern 0 prefix_end)
        with
        | None -> None
        | Some root ->
            let suffix =
              String.sub pattern prefix_end
                (String.length pattern - prefix_end)
            in
            let normalized = root ^ suffix in
            if normalized <> pattern then Some normalized else None

(* Seatbelt does not understand the filesystem policy's glob
   syntax directly.  Convert each unreadable pattern into
   anchored read/write denies.  Also deny renaming directories
   that could contain matches so the protected files cannot be
   moved beyond the path where the glob applies. *)
let build_seatbelt_unreadable_glob_policy ~canonicalize unreadable_globs =
  if unreadable_globs = [] then ""
  else
    let components = ref [] in
    List.iter
      (fun pattern ->
        let patterns =
          List.sort_uniq String.compare
            (pattern
            ::
            (match
               canonicalize_glob_static_prefix_for_sandbox ~canonicalize
                 pattern
             with
             | Some canonical -> [ canonical ]
             | None -> []))
        in
        List.iter
          (fun pattern ->
            (* A root-anchored recursive literal basename remains
               denied after any ancestor move, including for files
               created after policy generation. *)
            let global_literal_basename =
              String.length pattern > 4
              && String.sub pattern 0 4 = "/**/"
              && is_literal_basename
                   (String.sub pattern 4 (String.length pattern - 4))
            in
            match seatbelt_regex_for_unreadable_glob pattern with
            | None -> ()
            | Some regex ->
                let regex = escape_quotes regex in
                components :=
                  Printf.sprintf "(deny file-read* (regex #\"%s\"))" regex
                  :: !components;
                components :=
                  Printf.sprintf "(deny file-write* (regex #\"%s\"))" regex
                  :: !components;
                if not global_literal_basename then
                  List.iter
                    (fun ancestor ->
                      match seatbelt_regex_for_glob ancestor Exact with
                      | None -> ()
                      | Some regex ->
                          components :=
                            Printf.sprintf
                              "(deny file-write-unlink (require-all \
                               (vnode-type DIRECTORY) (regex #\"%s\")))"
                              (escape_quotes regex)
                            :: !components)
                    (match ancestors_of pattern with
                     | _ :: rest -> rest
                     | [] -> []))
          patterns)
      unreadable_globs;
    String.concat "\n" (List.rev !components)

(* ---- seatbelt_daemon.rs protection_policy ---- *)

(* serde_json::to_string for a path string. *)
let json_quote text =
  let buf = Buffer.create (String.length text + 2) in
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
    text;
  Buffer.add_char buf '"';
  Buffer.contents buf

(* Mandatory pathname and network protections for privileged
   daemon sockets.  Emit after all grants, including implicit
   platform access.  Moving an ancestor would relocate the entire
   protected subtree beyond both pathname rules; only unlink is
   denied, sibling writes still work. *)
let protection_policy directory =
  let quoted = json_quote directory in
  let rules =
    ref
      [ Printf.sprintf
          "(deny file-read* file-write* (literal %s) (subpath %s))\n\
           (deny network-outbound (remote unix-socket (subpath %s)))"
          quoted quoted quoted ]
  in
  List.iter
    (fun ancestor ->
      rules :=
        Printf.sprintf
          "(deny file-write-unlink (require-all (vnode-type DIRECTORY) \
           (literal %s)))"
          (json_quote ancestor)
        :: !rules)
    (match ancestors_of directory with _ :: rest -> rest | [] -> []);
  Ok (String.concat "\n" (List.rev !rules))

(* ---- seatbelt_scratch.rs ---- *)

(* Use the physical paths: /tmp and /var are trusted system
   aliases, and the normal lowerer binds both roots and
   exclusions in that namespace. *)
let scratch_paths () = Ok [ "/private/tmp"; "/private/var/tmp" ]

let scratch_read_roots scratch_paths unreadable_roots =
  List.map
    (fun root ->
      { path_match = Subpath;
        root;
        excluded_subpaths = unreadable_roots;
        protected_metadata_names = [] })
    scratch_paths

(* ---- create_seatbelt_command_args_with_profile (assembly) ---- *)

type writable_root = {
  root : string;
  read_only_subpaths : string list;
  protected_metadata_names : string list;
  protected_entries : string list;
}

type resolved_permissions = {
  has_full_disk_read_access : bool;
  has_full_disk_write_access : bool;
  include_platform_defaults : bool;
  readable_roots : string list;
  writable_roots : writable_root list;
  unreadable_roots : string list;
  unreadable_globs : string list;
  protected_entries : string list;
  allows_grant : string -> string -> bool;
}

type create_seatbelt_command_args_params = {
  command : string list;
  resolved : resolved_permissions;
  network_enabled : bool;
  enforce_managed_network : bool;
  managed_network : managed_network_context option;
  extra_allow_unix_sockets : string list;
  daemon_socket_directory : string option;
  daemon_error : string option;
}

(* Nested-grant restriction inheritance: every covering grant
   preserves a nested root's exclusions (rebased onto the
   physical nested root) and protected metadata names (prefixed
   by the relative path), and protects the nested root's
   ancestors under the covering root from rename.  strip_prefix
   semantics at covering "/" give relative "a", not "". *)
let nested_grant_restrictions ~covering ~nested_root ~physical
    ~nested_exclusions ~nested_metadata_names =
  match strip_prefix_path physical covering with
  | None -> ([], [], [])
  | Some relative ->
      let ancestors =
        List.filter
          (fun p -> starts_with p covering)
          (match ancestors_of physical with _ :: rest -> rest | [] -> [])
      in
      let exclusions =
        List.filter_map
          (fun path ->
            (* Keep an already physical exclusion as-is.  Only
               rebase literal descendants of the nested grant. *)
            if starts_with path physical then Some path
            else
              match strip_prefix_path path nested_root with
              | Some suffix -> Some (join_literal physical suffix)
              | None -> None)
          nested_exclusions
      in
      let names =
        List.map
          (fun name -> join_literal relative name)
          nested_metadata_names
      in
      (ancestors, exclusions, names)

(* Section order is load-bearing: base, read, write, network,
   preferences (full read), platform defaults, /Applications
   (process defaults), daemon protection, mach deny,
   unreadable-glob denies, protected-ancestor unlink denies,
   protected-entry unlink denies, fcntl deny (80/110), TIOCSTI
   deny last for inherited terminals.  Args: -p <policy>
   -D<NAME>=<path>... -- <command>.  The section builder is the
   verified Codex_seatbelt_windows assembly; this body owns the
   profile/params projection and error mapping. *)
let create_seatbelt_command_args_with_profile params profile
    allowed_symlinked_codex_home =
  let w_profile =
    match profile with
    | Process -> W.Process
    | Process_with_inherited_terminal -> W.Process_with_inherited_terminal
    | File_system_helper -> W.File_system_helper
  in
  let w_params : W.create_seatbelt_command_args_params =
    { command = params.command;
      resolved =
        { has_full_disk_read_access =
            params.resolved.has_full_disk_read_access;
          has_full_disk_write_access =
            params.resolved.has_full_disk_write_access;
          include_platform_defaults =
            params.resolved.include_platform_defaults;
          readable_roots = params.resolved.readable_roots;
          writable_roots =
            List.map
              (fun (r : writable_root) : W.writable_root ->
                { root = r.root;
                  read_only_subpaths = r.read_only_subpaths;
                  protected_metadata_names = r.protected_metadata_names;
                  protected_entries = r.protected_entries })
              params.resolved.writable_roots;
          unreadable_roots = params.resolved.unreadable_roots;
          unreadable_globs = params.resolved.unreadable_globs;
          protected_entries = params.resolved.protected_entries;
          allows_grant = params.resolved.allows_grant };
      network_enabled = params.network_enabled;
      enforce_managed_network = params.enforce_managed_network;
      managed_network =
        Option.map
          (fun (c : managed_network_context) : W.managed_network_context ->
            { loopback_ports = c.loopback_ports;
              allow_local_binding = c.allow_local_binding;
              dangerously_allow_all_unix_sockets =
                c.dangerously_allow_all_unix_sockets;
              allow_unix_sockets = c.allow_unix_sockets })
          params.managed_network;
      extra_allow_unix_sockets = params.extra_allow_unix_sockets;
      daemon_socket_directory = params.daemon_socket_directory;
      daemon_error = params.daemon_error }
  in
  match
    W.create_seatbelt_command_args_with_profile w_params w_profile
      allowed_symlinked_codex_home
  with
  | Ok args -> Ok args
  | Error (W.File_system message) -> Error (File_system message)

(* #[cfg(test)] create_seatbelt_command_args: Process profile, no
   symlinked-home opt-out, error rendered via Display. *)
let create_seatbelt_command_args params =
  match create_seatbelt_command_args_with_profile params Process None with
  | Ok args -> Ok args
  | Error err -> Error (seatbelt_preparation_error_display err)

(* Seatbelt::prepare: operation selects the profile and the
   inherited-terminal socket allowlist; the executable is
   prepended and preparation errors map to
   SandboxTransformError::SeatbeltPreparation. *)
type sandbox_operation =
  | Command
  | Inherited_terminal of string list
  | File_system_helper_op

let seatbelt_prepare ~operation ~allowed_symlinked_codex_home params =
  let profile, sockets =
    match operation with
    | Command -> (Process, [])
    | Inherited_terminal sockets ->
        (Process_with_inherited_terminal, sockets)
    | File_system_helper_op -> (File_system_helper, [])
  in
  match
    create_seatbelt_command_args_with_profile
      { params with extra_allow_unix_sockets = sockets }
      profile allowed_symlinked_codex_home
  with
  | Ok args -> Ok (W.macos_path_to_seatbelt_executable :: args)
  | Error (File_system message) -> Error ("SeatbeltPreparation: " ^ message)

(* ---- seatbelt_credential_files.rs protect_credential_files ---- *)

type credential_host = {
  canonicalize : string -> string option;
  file_metadata : string -> (bool * int) option; (* is_file, nlink *)
  normalize_alias : string -> string option;
  ancestor_metadata :
    string -> (bool * int * string option) option;
    (* is_symlink, uid, canonical target *)
}

(* Adds late pathname restrictions to a generated sandbox-exec
   command.  Existing files must be regular files with a single
   hardlink.  Protected sessions also deny all file-link and
   file-clone.  Non-system symlink ancestors are rejected because
   blocking their traversal would also block unrelated files
   beneath them.  Parameter collisions are checked only in the
   -D window command[3..separator]. *)
let protect_credential_files ~host command paths =
  if paths = [] then Ok command
  else
    match command with
    | exe :: "-p" :: _policy :: _
      when exe = W.macos_path_to_seatbelt_executable -> (
        let separator =
          let rec find i = function
            | [] -> None
            | "--" :: _ -> Some i
            | _ :: rest -> find (i + 1) rest
          in
          find 0 command
        in
        match separator with
        | Some separator when separator > 2 ->
            if List.length paths > 16 then
              Error "too many protected credential files"
            else
              let params = ref [] in
              let policy = Buffer.create 256 in
              Buffer.add_string policy "\n(deny file-link file-clone)\n";
              let error = ref None in
              let fail message =
                if !error = None then error := Some message
              in
              List.iter
                (fun path ->
                  if !error = None then
                    if
                      (not (is_absolute path))
                      || List.mem ".." (String.split_on_char '/' path)
                    then
                      fail
                        "credential file path must be absolute without \
                         parent components"
                    else
                      match host.canonicalize path with
                      | None -> fail "cannot resolve credential file path"
                      | Some canonical -> (
                          match host.file_metadata canonical with
                          | None -> fail "cannot inspect credential file"
                          | Some (is_file, nlink)
                            when (not is_file) || nlink <> 1 ->
                              fail
                                "credential file must be a regular file \
                                 with one hardlink"
                          | Some _ -> (
                              match host.normalize_alias path with
                              | None ->
                                  fail
                                    "cannot normalize credential file path"
                              | Some logical ->
                                  (* BTreeSet<Path>: component order. *)
                                  let spellings =
                                    sort_uniq_paths
                                      [ path; logical; canonical ]
                                  in
                                  List.iter
                                    (fun spelling ->
                                      List.iteri
                                        (fun index ancestor ->
                                          if !error = None then
                                            if index > 256 then
                                              fail
                                                "credential file path has \
                                                 too many components"
                                            else
                                              match
                                                host.ancestor_metadata
                                                  ancestor
                                              with
                                              | None ->
                                                  fail
                                                    "cannot inspect \
                                                     credential file \
                                                     ancestor"
                                              | Some
                                                  (is_symlink, uid, target)
                                                ->
                                                  let standard_alias =
                                                    if
                                                      index > 0 && is_symlink
                                                    then begin
                                                      let expected =
                                                        match ancestor with
                                                        | "/var" ->
                                                            Some
                                                              "/private/var"
                                                        | "/tmp" ->
                                                            Some
                                                              "/private/tmp"
                                                        | "/etc" ->
                                                            Some
                                                              "/private/etc"
                                                        | _ -> None
                                                      in
                                                      if
                                                        uid <> 0
                                                        || expected = None
                                                        || target <> expected
                                                      then
                                                        fail
                                                          "credential file \
                                                           has a symlink \
                                                           ancestor";
                                                      true
                                                    end
                                                    else false
                                                  in
                                                  if !error = None then begin
                                                    let name =
                                                      Printf.sprintf
                                                        "CODEX_CREDENTIAL_FILE_%d"
                                                        (List.length !params)
                                                    in
                                                    let prefix =
                                                      "-D" ^ name ^ "="
                                                    in
                                                    let window =
                                                      List.filteri
                                                        (fun i _ ->
                                                          i >= 3
                                                          && i < separator)
                                                        command
                                                    in
                                                    if
                                                      List.exists
                                                        (fun arg ->
                                                          String.length arg
                                                          >= String.length
                                                               prefix
                                                          && String.sub arg 0
                                                               (String.length
                                                                  prefix)
                                                             = prefix)
                                                        window
                                                    then
                                                      fail
                                                        "credential file \
                                                         Seatbelt parameter \
                                                         already exists"
                                                    else begin
                                                      params :=
                                                        !params
                                                        @ [ Printf.sprintf
                                                              "-D%s=%s" name
                                                              ancestor ];
                                                      if not standard_alias
                                                      then
                                                        Buffer.add_string
                                                          policy
                                                          (Printf.sprintf
                                                             "(deny \
                                                              file-read* \
                                                              (require-all \
                                                              (literal \
                                                              (param \
                                                              \"%s\")) \
                                                              (vnode-type \
                                                              SYMLINK)))\n"
                                                             name);
                                                      if index = 0 then
                                                        Buffer.add_string
                                                          policy
                                                          (Printf.sprintf
                                                             "(deny \
                                                              file-read* \
                                                              file-write* \
                                                              (literal \
                                                              (param \
                                                              \"%s\")))\n"
                                                             name)
                                                      else
                                                        Buffer.add_string
                                                          policy
                                                          (Printf.sprintf
                                                             "(deny \
                                                              file-write-unlink \
                                                              (literal \
                                                              (param \
                                                              \"%s\")))\n"
                                                             name)
                                                    end
                                                  end)
                                        (ancestors_of spelling))
                                    spellings)))
                paths;
              (match !error with
               | Some e -> Error e
               | None ->
                   let command =
                     List.mapi
                       (fun i arg ->
                         if i = 2 then arg ^ Buffer.contents policy else arg)
                       command
                   in
                   let rec splice i = function
                     | [] -> !params
                     | arg :: rest ->
                         if i = separator then !params @ (arg :: rest)
                         else arg :: splice (i + 1) rest
                   in
                   Ok (splice 0 command))
        | _ -> Error "invalid Seatbelt command")
    | _ -> Error "credential file protection requires a Seatbelt command"

(* ================= terminal_queries.rs ================= *)

(* Each pair contains the query bytes and the response to write
   to stdin. *)
let query_responses =
  [ ("\x1b[5n", "\x1b[0n");
    ("\x1b[18t", "\x1b[8;24;80t");
    ("\x1b[6n", "\x1b[1;1R") ]

let max_mode_digits = 10
let max_query_bytes = max_mode_digits + 5

type terminal_query_responder = { mutable pending : string }

let terminal_query_responder_default () = { pending = "" }

(* TerminalQueryResponder::process: (output, responses), stateful
   across chunks.  A fresh ESC flushes any pending partial query
   to output; CSI sequences accumulate until a final byte
   (0x40..=0x7e) or the query byte cap. *)
let terminal_query_process responder bytes =
  if responder.pending = "" && not (String.contains bytes '\x1b') then
    (bytes, "")
  else begin
    let output = Buffer.create (String.length bytes) in
    let responses = Buffer.create 16 in
    String.iter
      (fun byte ->
        if responder.pending = "" && byte <> '\x1b' then
          Buffer.add_char output byte
        else begin
          if byte = '\x1b' then begin
            Buffer.add_string output responder.pending;
            responder.pending <- ""
          end;
          responder.pending <- responder.pending ^ String.make 1 byte;
          let pending = responder.pending in
          let plen = String.length pending in
          if
            plen = 1 || pending = "\x1b["
            || (plen >= 2 && pending.[1] = '['
                && not (Char.code byte >= 0x40 && Char.code byte <= 0x7e)
                && plen < max_query_bytes)
          then ()
          else begin
            (match
               List.find_opt (fun (query, _) -> query = pending)
                 query_responses
             with
             | Some (_, response) -> Buffer.add_string responses response
             | None ->
                 (* DEC private-mode query: report the requested
                    mode as unrecognized. *)
                 let mode =
                   if
                     plen >= 6 && pending.[0] = '\x1b' && pending.[1] = '['
                     && pending.[2] = '?' && pending.[plen - 2] = '$'
                     && pending.[plen - 1] = 'p'
                   then Some (String.sub pending 3 (plen - 5))
                   else None
                 in
                 (match mode with
                  | Some mode
                    when mode <> ""
                         && String.length mode <= max_mode_digits
                         && String.for_all
                              (fun c -> c >= '0' && c <= '9')
                              mode ->
                      Buffer.add_string responses "\x1b[?";
                      Buffer.add_string responses mode;
                      Buffer.add_string responses ";0$y"
                  | _ -> Buffer.add_string output pending));
            responder.pending <- ""
          end
        end)
      bytes;
    (Buffer.contents output, Buffer.contents responses)
  end

(* respond_to_terminal_queries factored stream pump: responses go
   to the writer (when still alive), non-empty output forwards,
   and any pending partial query flushes to output at stream
   end.  Channel capacity 128 upstream. *)
let respond_to_terminal_queries ~writer_alive ~send_response ~send_output
    chunks =
  let responder = terminal_query_responder_default () in
  List.iter
    (fun bytes ->
      let output, responses = terminal_query_process responder bytes in
      if responses <> "" && writer_alive () then send_response responses;
      if output <> "" then send_output output)
    chunks;
  if responder.pending <> "" then send_output responder.pending

