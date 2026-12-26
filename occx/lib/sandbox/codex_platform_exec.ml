(* Platform execution bodies, round 10 (sandbox side): the
   execution-body semantics behind the round-8/9 arms --
   macOS seatbelt spawn body (OCCX-057: policy assembly,
   unix-socket/network/access policy builders, unreadable-glob
   regex lowering, daemon/scratch/credential-file protection,
   sandbox-exec argv), Windows setup helper / ACL / token /
   desktop / MXC SDK call bodies (OCCX-058: setup-error
   taxonomy, setup mutex, identity logon, hide-users, DPAPI,
   capability SIDs, deny-read ACL state, WFP filter table +
   transaction, ConPTY/process/proc-thread-attr, env +
   environment transport, framed IO / stdio bridge, atomic
   file write, no-reparse dirs, helper materialization,
   runtime ownership / installation / package identity,
   logging, winutil, elevated runner IPC + provisioning
   service protocol), MXC native SDK launch sequence,
   tree-sitter C grammar binding + table-extraction contract,
   host error wording catalog, and bin/main section-1
   sandbox-side dispatch deepening (registration only).
   Nothing here forks, execs, spawns, opens a token/ACL/
   desktop, installs a WFP filter, or calls a platform/SDK
   API: 12h hard rule to 2026-12-24 07:36 CST, transcription
   only, no network/login/dialogue testing, no debugging,
   P2 arms never execute on this Linux host. Pure builders
   below reproduce upstream string/argv/table construction
   exactly; host steps are first-failure decisions over named
   step outcomes so the platform pass can wire real syscalls
   behind the exact upstream order and wording.

   Upstream (openai/codex 52baeae):
   - codex-rs/sandboxing/src/seatbelt.rs (full body:
     proxy_policy_inputs, normalize_path_for_sandbox,
     unix_socket_policy, build_seatbelt_network_policy,
     nested_symlink_component, write_exclusions,
     normalize_writable_root_for_sandbox,
     build_seatbelt_access_policy,
     seatbelt_protected_metadata_name_regex,
     build_seatbelt_unreadable_glob_policy,
     canonicalize_glob_static_prefix_for_sandbox,
     seatbelt_regex_for_glob,
     create_seatbelt_command_args_with_profile)
   - codex-rs/sandboxing/src/seatbelt_daemon.rs,
     seatbelt_scratch.rs, seatbelt_credential_files.rs
   - codex-rs/windows-sandbox-rs/src/{setup_error,
     setup_mutex,setup_launch,identity,hide_users,dpapi,cap,
     allow,deny_read_acl,deny_read_state,deny_read_resolver,
     workspace_acl,wfp,wfp/filter_specs,wfp/loopback,
     wfp_setup,conpty/mod,process,proc_thread_attr,env,
     environment_transport,framed_io,stdio_bridge,file_write,
     no_reparse_dir,path_normalization,helper_materialization,
     runtime_ownership,installation_record,package_identity,
     app_package,service_identity,service_diagnostics,logging,
     winutil,cmd_script,launch_environment,sandbox_utils,
     ssh_config_dependencies,uninstall_windows,
     resolved_permissions}.rs
   - codex-rs/windows-sandbox-rs/src/elevated/{ipc_framed,
     runner_pipe,runner_client,runner_metrics}.rs +
     provisioning_protocol.rs + provisioning_client.rs
   - codex-rs/mxc-sandbox/src/{lib,native}.rs + Cargo.toml /
     Cargo.lock mxc-sdk pin (microsoft/mxc rev d666552e)
   - codex-rs/shell-command/{Cargo.toml,src/bash.rs,
     src/command_safety/powershell_tree_sitter.rs} +
     workspace tree-sitter pins; apply-patch invocation.rs
     query consumption
   - codex-rs/arg0/src/lib.rs arg0_dispatch full order
     (bin/main section-1 sandbox-side registration only;
     bin/main itself is integrator-owned)

   Reuse (iron rule): host_platform + first_failure +
   seatbelt profile/error shapes from Codex_platform_host,
   helper_arm from Codex_platform_spawn_pipeline, seatbelt policy
   text constants from Codex_seatbelt_windows, bash/
   PowerShell allowed named kinds from Codex_shell_lowering.
   ococ check: ococ has no seatbelt/windows/MXC/WFP/
   tree-sitter code (pty.ml/tool_bash.ml/spawn_stubs.c carry
   opencode semantics, CONTRACT section 6); no ococ body is
   carried over, its C-stub shape convention is the one
   sandbox_stubs.c already follows. *)

module H = Codex_platform_host
module L = Codex_platform_spawn_pipeline
module S = Codex_shell_lowering

type host_platform = H.host_platform =
  | Host_linux
  | Host_macos
  | Host_windows

let first_failure = H.first_failure

(* ================================================================= *)
(* 1. Seatbelt spawn body (OCCX-057)                                 *)
(*    sandboxing/src/seatbelt.rs + daemon/scratch/credential files.  *)
(* ================================================================= *)

let seatbelt_executable = H.seatbelt_executable
let seatbelt_tls_trust_policy =
  "(allow mach-lookup (global-name \"com.apple.TrustEvaluationAgent\"))\n"

(* SeatbeltPolicy { rules; path_parameters } -- rules for
   sandbox-exec -p, parameters bound as -DNAME=path. *)
type seatbelt_path_parameter = { param_name : string; param_path : string }

type seatbelt_policy = {
  policy_rules : string;
  policy_params : seatbelt_path_parameter list;
}

let empty_seatbelt_policy = { policy_rules = ""; policy_params = [] }

(* normalize_path_for_sandbox: relative entries are rejected
   outright (AbsolutePathBuf would silently resolve them
   against cwd); canonical form wins when it exists, else the
   absolute spelling is kept. [canonical] is the host probe
   result, None when canonicalize fails. *)
let seatbelt_normalize_path ~path ~canonical =
  if not (String.length path > 0 && path.[0] = '/') then None
  else match canonical with Some c -> Some c | None -> Some path

let seatbelt_unnormalizable_socket_warning socket_path =
  Printf.sprintf
    "ignoring network.allow_unix_sockets entry because it could not be \
     normalized: %s"
    socket_path

type unix_socket_policy =
  | Unix_allow_all
  | Unix_restricted of string list (* normalized absolute paths *)

(* UnixDomainSocketPolicy::from_allowlist: normalize each
   configured entry (warn + drop on failure), then extend
   with the extra (inherited-terminal) sockets, already
   normalized by proxy_policy_inputs. Allow-all and allowlist
   stay disjoint: no ignored state is carried. *)
let unix_socket_policy_of_allowlist ~configured ~extra_allowed =
  let kept, warnings =
    List.fold_left
      (fun (kept, warnings) (path, canonical) ->
        match seatbelt_normalize_path ~path ~canonical with
        | Some normalized -> (normalized :: kept, warnings)
        | None -> (kept, seatbelt_unnormalizable_socket_warning path :: warnings))
      ([], []) configured
  in
  ( Unix_restricted (List.rev kept @ extra_allowed),
    List.rev warnings )

(* proxy_policy_inputs: no managed-network context -> empty
   ports, no proxy config, no local binding, restricted
   sockets = extra only. With a context: ports =
   loopback_ports, has_proxy_config = true, allow_local_binding
   copied, dangerously_allow_all_unix_sockets -> AllowAll. *)
type proxy_policy_inputs = {
  proxy_ports : int list;
  proxy_has_config : bool;
  proxy_allow_local_binding : bool;
  proxy_unix_sockets : unix_socket_policy;
}

let proxy_policy_inputs ~managed ~extra_allowed =
  match managed with
  | None ->
      { proxy_ports = [];
        proxy_has_config = false;
        proxy_allow_local_binding = false;
        proxy_unix_sockets = Unix_restricted extra_allowed }
  | Some (ports, allow_local_binding, allow_all, allowlist, warnings) ->
      let sockets =
        if allow_all then Unix_allow_all
        else
          fst
            (unix_socket_policy_of_allowlist ~configured:allowlist
               ~extra_allowed)
      in
      ignore warnings;
      { proxy_ports = ports;
        proxy_has_config = true;
        proxy_allow_local_binding = allow_local_binding;
        proxy_unix_sockets = sockets }

(* unix_socket_policy: empty restricted list -> empty policy
   (no system-socket grant at all). Otherwise the AF_UNIX
   system-socket grant, then allow-all bind/outbound, or
   per-path subpath bind+outbound under UNIX_SOCKET_PATH_<i>
   parameters, paths sorted+deduplicated by their text. *)
let unix_socket_policy_rules sockets =
  match sockets with
  | Unix_restricted [] -> empty_seatbelt_policy
  | Unix_allow_all ->
      { policy_rules =
          "; allow unix domain sockets for local IPC\n"
          ^ "(allow system-socket (socket-domain AF_UNIX))\n"
          ^ "(allow network-bind (local unix-socket))\n"
          ^ "(allow network-outbound (remote unix-socket))\n";
        policy_params = [] }
  | Unix_restricted allowed ->
      let paths =
        List.sort_uniq String.compare allowed
      in
      let rules = Buffer.create 256 in
      Buffer.add_string rules
        "; allow unix domain sockets for local IPC\n\
         (allow system-socket (socket-domain AF_UNIX))\n";
      let params =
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
            { param_name = name; param_path = path })
          paths
      in
      { policy_rules = Buffer.contents rules; policy_params = params }

(* build_seatbelt_network_policy: restricted shape when ports
   non-empty OR proxy config present OR managed network
   enforced OR (network disabled AND socket rules exist).
   Restricted: optional local-binding block, one outbound
   rule per proxy port, TLS trust policy iff local binding or
   ports. Unrestricted+enabled: full outbound/inbound.
   Disabled with nothing else: empty policy (deny-default
   does the work). Socket rules + network .sbpl always append
   on the non-empty paths; TLS policy appends again only on
   the unrestricted path. *)
let seatbelt_network_policy ~network_enabled ~enforce_managed_network
    ~proxy ~network_sbpl =
  let socket_policy = unix_socket_policy_rules proxy.proxy_unix_sockets in
  let restricted =
    proxy.proxy_ports <> [] || proxy.proxy_has_config
    || enforce_managed_network
    || ((not network_enabled) && socket_policy.policy_rules <> "")
  in
  if (not restricted) && not network_enabled then empty_seatbelt_policy
  else
    let rules = Buffer.create 256 in
    if restricted then begin
      if proxy.proxy_allow_local_binding then
        Buffer.add_string rules
          "; allow local binding and loopback traffic\n\
           (allow network-bind (local ip \"*:*\"))\n\
           (allow network-inbound (local ip \"localhost:*\"))\n\
           (allow network-outbound (remote ip \"localhost:*\"))\n";
      List.iter
        (fun port ->
          Buffer.add_string rules
            (Printf.sprintf
               "(allow network-outbound (remote ip \"localhost:%d\"))\n"
               port))
        proxy.proxy_ports;
      if proxy.proxy_allow_local_binding || proxy.proxy_ports <> [] then
        Buffer.add_string rules seatbelt_tls_trust_policy
    end
    else
      Buffer.add_string rules
        "(allow network-outbound)\n(allow network-inbound)\n";
    Buffer.add_string rules socket_policy.policy_rules;
    Buffer.add_string rules network_sbpl;
    if not restricted then Buffer.add_string rules seatbelt_tls_trust_policy;
    { policy_rules = Buffer.contents rules;
      policy_params = socket_policy.policy_params }

(* nested_symlink_component: top-level macOS aliases
   (/tmp -> /private/tmp) stay compatible; a symlink whose
   ancestor chain has a grandparent is user-controlled and
   rejected. [ancestors] is (path, is_symlink) leaf-first. *)
let seatbelt_nested_symlink_component ancestors =
  (* ancestor.parent().and_then(parent) is Some iff the
     ancestor itself is at least two components below root
     (/a/b qualifies, the top-level alias /tmp does not);
     depth is measured from the root, never from the leaf. *)
  let components path =
    String.split_on_char '/' path
    |> List.filter (fun part -> part <> "" && part <> ".")
    |> List.length
  in
  List.find_map
    (fun (path, is_symlink) ->
      if is_symlink && components path >= 2 then Some path else None)
    ancestors

let seatbelt_symlinked_writable_root_error ~root ~symlink =
  Printf.sprintf
    "writable root %s contains symlink component %s; symlinked writable \
     roots are not supported.\n\
     If this writable root is at or beneath CODEX_HOME and you trust its \
     symlink targets, set `allow_symlinked_codex_home = true` at the top \
     level of `$CODEX_HOME/config.toml` (normally `~/.codex/config.toml`) \
     on the execution host, then restart Codex or its executor. This \
     opt-out trusts targets outside CODEX_HOME and targets changed \
     between commands. It does not apply to other writable roots."
    root symlink

let seatbelt_normalize_alias_error ~path ~err =
  Printf.sprintf "failed to normalize top-level alias for path %s: %s" path err

let seatbelt_inspect_writable_root_error ~path ~err =
  Printf.sprintf "failed to inspect Seatbelt writable root %s: %s" path err

let seatbelt_root_path_panic err =
  Printf.sprintf "root path must be absolute: %s" err

type seatbelt_path_match = Match_literal | Match_subpath

(* normalize_writable_root_for_sandbox decision: symlinks
   allowed only under an opted-in symlinked CODEX_HOME (root
   under home or under home's normalized target); normalized
   root is the physical path when allowed, the logical root
   otherwise; missing root -> Subpath (creation allowed),
   directory -> Subpath, anything else -> Literal. *)
type writable_root_probe =
  | Root_missing
  | Root_directory
  | Root_other
  | Root_inspect_failed of string

let seatbelt_writable_root_decision ~root ~physical ~allow_symlinks
    ~nested_symlink ~probe =
  if (not allow_symlinks) then
    match nested_symlink with
    | Some symlink ->
        Error (seatbelt_symlinked_writable_root_error ~root ~symlink)
    | None -> (
        let normalized = root in
        match probe with
        | Root_missing | Root_directory -> Ok (normalized, Match_subpath)
        | Root_other -> Ok (normalized, Match_literal)
        | Root_inspect_failed err ->
            Error
              (seatbelt_inspect_writable_root_error ~path:normalized ~err))
  else
    let normalized = physical in
    match probe with
    | Root_missing | Root_directory -> Ok (normalized, Match_subpath)
    | Root_other -> Ok (normalized, Match_literal)
    | Root_inspect_failed err ->
        Error (seatbelt_inspect_writable_root_error ~path:normalized ~err)

(* write_exclusions: each exclusion contributes its logical
   (alias-normalized) spelling plus the resolved spelling
   when different, in that order. *)
let seatbelt_write_exclusions entries =
  List.concat_map
    (fun (logical, resolved) ->
      match resolved with
      | Some r when r <> logical -> [ logical; r ]
      | _ -> [ logical ])
    entries

(* regex_lite::escape equivalent for the characters that can
   appear in paths/names. *)
let regex_escape s =
  let buf = Buffer.create (String.length s + 8) in
  String.iter
    (fun c ->
      if String.contains "\\.+*?()|[]{}^$#&-~" c then Buffer.add_char buf '\\';
      Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* seatbelt_protected_metadata_name_regex: trailing slashes
   stripped (root "/" kept), root+name escaped, anchored,
   optional descendant tail. *)
let seatbelt_protected_metadata_regex ~root ~name =
  let root =
    let rec strip s =
      if String.length s > 1 && s.[String.length s - 1] = '/' then
        strip (String.sub s 0 (String.length s - 1))
      else s
    in
    strip root
  in
  if root = "/" then Printf.sprintf "^/%s(/.*)?$" (regex_escape name)
  else
    Printf.sprintf "^%s/%s(/.*)?$" (regex_escape root) (regex_escape name)

type seatbelt_access_kind = Access_read | Access_write

type seatbelt_access_root = {
  access_match : seatbelt_path_match;
  access_root : string;
  access_excluded : string list;
  access_protected_names : string list;
}

(* build_seatbelt_access_policy: one (allow file-read* /
   file-write* ) with a component per root; write roots also
   get a root-anchor deny (file-write-unlink on the literal
   directory) so the authority boundary cannot be replaced.
   Exclusions deny both literal and subpath (subpath alone
   leaves first-time mkdir of the protected dir open);
   protected metadata names deny by regex. Parameters are
   READABLE_ROOT_<i> / WRITABLE_ROOT_<i> with
   _EXCLUDED_<j> suffixes, in root order. *)
let seatbelt_access_policy ~kind roots =
  let action, prefix =
    match kind with
    | Access_read -> ("file-read*", "READABLE_ROOT")
    | Access_write -> ("file-write*", "WRITABLE_ROOT")
  in
  let components = ref [] in
  let anchor_denies = ref [] in
  let params = ref [] in
  List.iteri
    (fun index root ->
      let root_param = Printf.sprintf "%s_%d" prefix index in
      if kind = Access_write then
        anchor_denies :=
          Printf.sprintf
            "(deny file-write-unlink (require-all (literal (param \
             \"%s\")) (vnode-type DIRECTORY)))"
            root_param
          :: !anchor_denies;
      let root_filter =
        match root.access_match with
        | Match_literal ->
            Printf.sprintf "(literal (param \"%s\"))" root_param
        | Match_subpath ->
            Printf.sprintf "(subpath (param \"%s\"))" root_param
      in
      params :=
        { param_name = root_param; param_path = root.access_root } :: !params;
      if root.access_excluded = [] && root.access_protected_names = [] then
        components := root_filter :: !components
      else begin
        let parts = ref [ root_filter ] in
        List.iteri
          (fun excluded_index excluded ->
            let excluded_param =
              Printf.sprintf "%s_%d_EXCLUDED_%d" prefix index excluded_index
            in
            parts :=
              Printf.sprintf "(require-not (subpath (param \"%s\")))"
                excluded_param
              :: Printf.sprintf "(require-not (literal (param \"%s\")))"
                   excluded_param
              :: !parts;
            params :=
              { param_name = excluded_param; param_path = excluded }
              :: !params)
          root.access_excluded;
        List.iter
          (fun name ->
            let regex =
              seatbelt_protected_metadata_regex ~root:root.access_root ~name
            in
            let regex =
              String.concat "\\\"" (String.split_on_char '"' regex)
            in
            parts :=
              Printf.sprintf "(require-not (regex #\"%s\"))" regex :: !parts)
          root.access_protected_names;
        components :=
          Printf.sprintf "(require-all %s )"
            (String.concat " " (List.rev !parts))
          :: !components
      end)
    roots;
  match List.rev !components with
  | [] -> empty_seatbelt_policy
  | components ->
      let allow =
        Printf.sprintf "(allow %s\n%s\n)" action
          (String.concat " " components)
      in
      { policy_rules =
          String.concat "\n" (allow :: List.rev !anchor_denies);
        policy_params = List.rev !params }

(* is_literal_basename: non-empty, not . or .., no separator
   or glob metacharacter. *)
let is_literal_basename name =
  name <> "" && name <> "." && name <> ".."
  && not
       (String.exists
          (fun c -> String.contains "/*?[]{}\\" c)
          name)

type glob_match_kind = Glob_exact | Glob_subtree

(* seatbelt_regex_for_glob: git-style glob subset -> Seatbelt
   regex. * and ? stay in one component, **/ consumes zero
   or more components, bare ** is .*, closed classes stay
   classes (! -> ^, leading ^ escaped, backslash doubled),
   unclosed [ is literal and its contents re-scanned, brace
   groups become alternations (commas -> | only at depth),
   backslash escapes the next char (trailing backslash is a
   literal escaped backslash), partial brace groups left by
   ancestor truncation are closed, subtree literal basenames
   (or fully literal patterns) gain a (/ .* )? tail. Empty
   pattern -> None. *)
let seatbelt_regex_for_glob ~pattern ~kind =
  if pattern = "" then None
  else
    let chars = ref (List.init (String.length pattern) (String.get pattern)) in
    let pop () =
      match !chars with
      | [] -> None
      | c :: rest ->
          chars := rest;
          Some c
    in
    let peek () = match !chars with [] -> None | c :: _ -> Some c in
    let buf = Buffer.create (String.length pattern + 16) in
    Buffer.add_char buf '^';
    let saw_glob = ref false in
    let depth = ref 0 in
    let rec loop () =
      match pop () with
      | None -> ()
      | Some '*' ->
          saw_glob := true;
          if peek () = Some '*' then begin
            ignore (pop ());
            if peek () = Some '/' then begin
              ignore (pop ());
              Buffer.add_string buf "(.*/)?"
            end
            else Buffer.add_string buf ".*"
          end
          else Buffer.add_string buf "[^/]*";
          loop ()
      | Some '?' ->
          saw_glob := true;
          Buffer.add_string buf "[^/]";
          loop ()
      | Some '\\' ->
          (match pop () with
           | Some escaped ->
               Buffer.add_string buf (regex_escape (String.make 1 escaped))
           | None -> Buffer.add_string buf "\\\\");
          loop ()
      | Some '{' ->
          saw_glob := true;
          incr depth;
          Buffer.add_char buf '(';
          loop ()
      | Some '}' when !depth > 0 ->
          decr depth;
          Buffer.add_char buf ')';
          loop ()
      | Some ',' when !depth > 0 ->
          Buffer.add_char buf '|';
          loop ()
      | Some '[' ->
          saw_glob := true;
          let rec collect acc =
            match pop () with
            | None -> (List.rev acc, false)
            | Some ']' -> (List.rev acc, true)
            | Some c -> collect (c :: acc)
          in
          let class_chars, closed = collect [] in
          if not closed then begin
            Buffer.add_string buf "\\[";
            chars := class_chars @ !chars
          end
          else begin
            Buffer.add_char buf '[';
            (match class_chars with
             | [] -> ()
             | first :: rest ->
                 (match first with
                  | '!' -> Buffer.add_char buf '^'
                  | '^' -> Buffer.add_string buf "\\^"
                  | c -> Buffer.add_char buf c);
                 List.iter
                   (fun c ->
                     if c = '\\' then Buffer.add_string buf "\\\\"
                     else Buffer.add_char buf c)
                   rest);
            Buffer.add_char buf ']'
          end;
          loop ()
      | Some ']' ->
          saw_glob := true;
          Buffer.add_string buf "\\]";
          loop ()
      | Some c ->
          Buffer.add_string buf (regex_escape (String.make 1 c));
          loop ()
    in
    loop ();
    for _ = 1 to !depth do
      Buffer.add_char buf ')'
    done;
    let basename =
      match String.rindex_opt pattern '/' with
      | Some i -> String.sub pattern (i + 1) (String.length pattern - i - 1)
      | None -> pattern
    in
    if kind = Glob_subtree && ((not !saw_glob) || is_literal_basename basename)
    then Buffer.add_string buf "(/.*)?";
    Buffer.add_char buf '$';
    Some (Buffer.contents buf)

(* build_seatbelt_unreadable_glob_policy: per pattern (plus
   its canonicalized-static-prefix twin when different),
   deny file-read* and file-write* by regex; unless the
   pattern is a root-anchored recursive literal basename
   (/**/<name>, denied wherever it moves), also deny
   file-write-unlink on every ancestor directory so the
   protected files cannot be renamed out of scope. *)
let seatbelt_unreadable_glob_policy ~patterns ~canonical_twins =
  let components = ref [] in
  let quote regex = String.concat "\\\"" (String.split_on_char '"' regex) in
  List.iter
    (fun pattern ->
      let variants =
        List.sort_uniq String.compare
          (pattern
          :: (match List.assoc_opt pattern canonical_twins with
              | Some twin when twin <> pattern -> [ twin ]
              | _ -> []))
      in
      List.iter
        (fun variant ->
          let global_literal =
            String.length variant > 4
            && String.sub variant 0 4 = "/**/"
            && is_literal_basename
                 (String.sub variant 4 (String.length variant - 4))
          in
          match seatbelt_regex_for_glob ~pattern:variant ~kind:Glob_subtree with
          | None -> ()
          | Some regex ->
              let regex = quote regex in
              components :=
                Printf.sprintf "(deny file-write* (regex #\"%s\"))" regex
                :: Printf.sprintf "(deny file-read* (regex #\"%s\"))" regex
                :: !components;
              if not global_literal then begin
                let rec ancestors path =
                  match String.rindex_opt path '/' with
                  | Some 0 -> [ "/" ]
                  | Some i ->
                      let parent = String.sub path 0 i in
                      parent :: ancestors parent
                  | None -> []
                in
                List.iter
                  (fun ancestor ->
                    match
                      seatbelt_regex_for_glob ~pattern:ancestor
                        ~kind:Glob_exact
                    with
                    | None -> ()
                    | Some regex ->
                        components :=
                          Printf.sprintf
                            "(deny file-write-unlink (require-all \
                             (vnode-type DIRECTORY) (regex #\"%s\")))"
                            (quote regex)
                          :: !components)
                  (ancestors variant)
              end)
        variants)
    patterns;
  String.concat "\n" (List.rev !components)

(* canonicalize_glob_static_prefix_for_sandbox shape: first
   glob metacharacter among * ? [ ] { \; no metacharacter ->
   normalize whole pattern; static prefix cut at last '/'
   before it (or trailing slash), empty prefix -> None;
   normalized root + original suffix, kept only if changed. *)
let seatbelt_glob_static_prefix_end pattern =
  let rec find i =
    if i >= String.length pattern then None
    else if String.contains "*?[]{\\" pattern.[i] then Some i
    else find (i + 1)
  in
  match find 0 with
  | None -> `Whole
  | Some first ->
      let prefix = String.sub pattern 0 first in
      let prefix_end =
        if String.length prefix > 0 && prefix.[String.length prefix - 1] = '/'
        then String.length prefix - 1
        else
          match String.rindex_opt prefix '/' with
          | Some i -> i
          | None -> 0
      in
      if prefix_end = 0 then `None else `Prefix prefix_end

(* seatbelt_daemon::protection_policy: deny read/write on
   the daemon socket directory (literal+subpath, JSON-quoted)
   and outbound unix-socket to it, then deny unlink on every
   ancestor directory. Emitted after all grants whenever the
   policy lacks full-disk write. *)
let seatbelt_daemon_protection_policy ~directory =
  (* serde_json::to_string quoting: a quote, backslash or
     control byte in the directory must not break out of the
     SBPL string literal. *)
  let quoted s =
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
  in
  let head =
    Printf.sprintf
      "(deny file-read* file-write* (literal %s) (subpath %s))\n\
       (deny network-outbound (remote unix-socket (subpath %s)))"
      (quoted directory) (quoted directory) (quoted directory)
  in
  let rec ancestors path =
    match String.rindex_opt path '/' with
    | Some 0 -> [ "/" ]
    | Some i ->
        let parent = String.sub path 0 i in
        parent :: ancestors parent
    | None -> []
  in
  head
  :: List.map
       (fun ancestor ->
         Printf.sprintf
           "(deny file-write-unlink (require-all (vnode-type DIRECTORY) \
            (literal %s)))"
           (quoted ancestor))
       (ancestors directory)
  |> String.concat "\n"

(* seatbelt_scratch: physical /private/tmp + /private/var/tmp
   (trusted system aliases), only when platform defaults are
   included for process profiles; read roots exclude every
   unreadable root. *)
let seatbelt_scratch_paths = [ "/private/tmp"; "/private/var/tmp" ]

let seatbelt_scratch_included ~include_platform_defaults ~profile_is_process =
  include_platform_defaults && profile_is_process

(* seatbelt_credential_files::protect_credential_files
   decision: empty paths no-op; command must already be a
   Seatbelt command (-p at argv1, -- separator after index
   2); at most 16 files; each path absolute without ..,
   canonicalizable, regular file with exactly one hardlink,
   alias-normalizable; every spelling (logical, alias-
   normalized, canonical) and every ancestor (<=256) gets a
   CODEX_CREDENTIAL_FILE_<n> parameter (collision with an
   existing -D is an error), symlink ancestors rejected
   unless root-owned standard aliases (/var,/tmp,/etc ->
   /private/ * ); leaf gets read+write deny, ancestors get
   unlink deny, non-alias ancestors also get symlink-read
   deny; policy head denies all file-link/file-clone; params
   splice in before the -- separator, policy appends to the
   -p argument. Caller must guarantee controlled stdio /
   descriptor allowlist: path rules cannot revoke inherited
   descriptors. *)
let credential_max_files = 16
let credential_max_components = 256

let credential_errors =
  [ "credential file protection requires a Seatbelt command";
    "invalid Seatbelt command";
    "too many protected credential files";
    "credential file path must be absolute without parent components";
    "cannot resolve credential file path";
    "cannot inspect credential file";
    "credential file must be a regular file with one hardlink";
    "cannot normalize credential file path";
    "credential file path has too many components";
    "cannot inspect credential file ancestor";
    "credential file has a symlink ancestor";
    "credential file path is not UTF-8";
    "credential file Seatbelt parameter already exists" ]

let credential_standard_aliases =
  [ ("/var", "/private/var"); ("/tmp", "/private/tmp");
    ("/etc", "/private/etc") ]

type credential_probe = {
  cred_is_seatbelt_command : bool;
  cred_has_separator : bool;
  cred_count : int;
  cred_first_failure : string option;
}

let credential_protection_decision probe =
  if probe.cred_count = 0 then Ok "no-op"
  else if not probe.cred_is_seatbelt_command then
    Error "credential file protection requires a Seatbelt command"
  else if not probe.cred_has_separator then Error "invalid Seatbelt command"
  else if probe.cred_count > credential_max_files then
    Error "too many protected credential files"
  else
    match probe.cred_first_failure with
    | Some err -> Error err
    | None -> Ok "append policy + splice -D params before --"

let credential_policy_head = "\n(deny file-link file-clone)\n"

(* create_seatbelt_command_args_with_profile assembly order:
   scratch (process defaults only) -> resolve_for_seatbelt ->
   writable-root validation (even roots a denial revokes;
   denied roots under a grant become read-only subpaths;
   protected entries/ancestors collected) -> write policy
   (full-disk: regex ^/ allow, or root grant minus
   unreadable; else per-grant with nested-grant exclusions
   rebased and metadata names prefixed by relative path) ->
   read policy (full-disk allow, root-minus-unreadable, or
   readable roots + scratch reads; "; allow read-only file
   operations" header when non-empty) -> network policy ->
   unreadable-glob denies. Sections join with \n in order:
   base .sbpl, read, write, network, [preferences if
   full-disk read], [platform defaults if included],
   [/Applications read if process defaults], [daemon
   protection if not full-disk write], mach-lookup xpc deny,
   glob denies, protected-ancestor unlink denies (last, so
   no broader allowance reopens rename), protected-entry
   unlink denies, [system-fcntl 80/110 deny if not full-disk
   write], [TIOCSTI ioctl deny for inherited terminal, very
   last]. Argv: -p <policy>, -D params in read/write/
   protected/network order, --, command verbatim. *)
let seatbelt_full_write_rules = "(allow file-write* (regex #\"^/\"))"
let seatbelt_full_read_rules = "(allow file-read*)"
let seatbelt_read_header = "; allow read-only file operations\n"
let seatbelt_applications_read = "(allow file-read* (subpath \"/Applications\"))"
let seatbelt_mach_lookup_deny = "(deny mach-lookup (xpc-service-name-prefix \"\"))"
let seatbelt_fcntl_deny = "(deny system-fcntl (fcntl-command 80 110))"
(* F_MAKECOMPRESSED = 80, F_TRANSFEREXTENTS = 110: mutate via
   read-only descriptors, bypassing file-write* / file-ioctl. *)
let seatbelt_fcntl_commands = [ 80; 110 ]
let seatbelt_tiocsti_deny tiocsti =
  Printf.sprintf "(deny file-ioctl (ioctl-command %d))" tiocsti

let seatbelt_section_order =
  [ "base policy .sbpl"; "file-read policy"; "file-write policy";
    "network policy"; "preferences policy (full-disk read only)";
    "restricted platform defaults (if included)";
    "/Applications read (process defaults only)";
    "daemon socket protection (not full-disk write)";
    "mach-lookup xpc-service-name-prefix deny";
    "unreadable glob denies"; "protected ancestor unlink denies";
    "protected entry unlink denies";
    "system-fcntl 80/110 deny (not full-disk write)";
    "TIOCSTI ioctl deny (inherited terminal, last)" ]

let seatbelt_argv ~full_policy ~params ~command =
  ("-p" :: full_policy
   :: List.map
        (fun p -> Printf.sprintf "-D%s=%s" p.param_name p.param_path)
        params)
  @ ("--" :: command)

(* Spawn body: exec.command is mem::take-n, args built, then
   command := [/usr/bin/sandbox-exec] ++ args; the plain
   spawn path runs it with no session object, cwd/env/stdio
   untouched by the backend. Preparation failure maps to
   SandboxTransformError::SeatbeltPreparation(message) with
   the FileSystem message verbatim. *)
let seatbelt_spawn_argv ~args = seatbelt_executable :: args

let seatbelt_spawn_facts =
  [ "argv0 is /usr/bin/sandbox-exec only, never PATH-resolved";
    "command taken by mem::take, replaced wholesale";
    "no cwd/env/stdio mutation in prepare";
    "plain spawn, no session object, exit code is child's";
    "sandbox-exec failure surfaces as child exit, not transform error" ]

(* ================================================================= *)
(* 2. Windows setup helper bodies (OCCX-058)                         *)
(*    setup_error / setup_mutex / identity / hide_users / dpapi /    *)
(*    cap / allow / deny-read / workspace ACL.                       *)
(* ================================================================= *)

(* setup_error.rs SetupErrorCode: metric-tag taxonomy, serde
   snake_case. Orchestrator codes run in the CLI, helper codes
   in the elevated process, registered-service codes on the
   provisioning pipe. Display is "<code>: <message>";
   metric_message is the sanitized tag value. Report file is
   setup_error.json under the sandbox dir; clear before
   launch, write on helper failure, read by orchestrator. *)
type setup_error_code =
  | Orchestrator_sandbox_dir_create_failed
  | Orchestrator_elevation_check_failed
  | Orchestrator_elevation_required
  | Orchestrator_payload_serialize_failed
  | Orchestrator_helper_launch_failed
  | Orchestrator_helper_launch_canceled
  | Orchestrator_helper_exit_nonzero
  | Orchestrator_helper_report_read_failed
  | Orchestrator_helper_incomplete
  | Registered_service_timed_out
  | Registered_service_pipe_closed
  | Helper_request_args_failed
  | Helper_sandbox_dir_create_failed
  | Helper_log_failed
  | Helper_user_provision_failed
  | Helper_users_group_create_failed
  | Helper_user_create_or_update_failed
  | Helper_dpapi_protect_failed
  | Helper_users_file_write_failed
  | Helper_setup_marker_write_failed
  | Helper_sid_resolve_failed
  | Helper_capability_sid_failed
  | Helper_firewall_com_init_failed
  | Helper_firewall_policy_access_failed
  | Helper_firewall_policy_ineffective
  | Helper_firewall_rule_create_or_add_failed
  | Helper_firewall_rule_verify_failed
  | Helper_read_acl_helper_spawn_failed
  | Helper_sandbox_lock_failed
  | Helper_unknown_error

let setup_error_code_as_str = function
  | Orchestrator_sandbox_dir_create_failed ->
      "orchestrator_sandbox_dir_create_failed"
  | Orchestrator_elevation_check_failed -> "orchestrator_elevation_check_failed"
  | Orchestrator_elevation_required -> "orchestrator_elevation_required"
  | Orchestrator_payload_serialize_failed ->
      "orchestrator_payload_serialize_failed"
  | Orchestrator_helper_launch_failed -> "orchestrator_helper_launch_failed"
  | Orchestrator_helper_launch_canceled -> "orchestrator_helper_launch_canceled"
  | Orchestrator_helper_exit_nonzero -> "orchestrator_helper_exit_nonzero"
  | Orchestrator_helper_report_read_failed ->
      "orchestrator_helper_report_read_failed"
  | Orchestrator_helper_incomplete -> "orchestrator_helper_incomplete"
  | Registered_service_timed_out -> "registered_service_timed_out"
  | Registered_service_pipe_closed -> "registered_service_pipe_closed"
  | Helper_request_args_failed -> "helper_request_args_failed"
  | Helper_sandbox_dir_create_failed -> "helper_sandbox_dir_create_failed"
  | Helper_log_failed -> "helper_log_failed"
  | Helper_user_provision_failed -> "helper_user_provision_failed"
  | Helper_users_group_create_failed -> "helper_users_group_create_failed"
  | Helper_user_create_or_update_failed -> "helper_user_create_or_update_failed"
  | Helper_dpapi_protect_failed -> "helper_dpapi_protect_failed"
  | Helper_users_file_write_failed -> "helper_users_file_write_failed"
  | Helper_setup_marker_write_failed -> "helper_setup_marker_write_failed"
  | Helper_sid_resolve_failed -> "helper_sid_resolve_failed"
  | Helper_capability_sid_failed -> "helper_capability_sid_failed"
  | Helper_firewall_com_init_failed -> "helper_firewall_com_init_failed"
  | Helper_firewall_policy_access_failed ->
      "helper_firewall_policy_access_failed"
  | Helper_firewall_policy_ineffective -> "helper_firewall_policy_ineffective"
  | Helper_firewall_rule_create_or_add_failed ->
      "helper_firewall_rule_create_or_add_failed"
  | Helper_firewall_rule_verify_failed -> "helper_firewall_rule_verify_failed"
  | Helper_read_acl_helper_spawn_failed -> "helper_read_acl_helper_spawn_failed"
  | Helper_sandbox_lock_failed -> "helper_sandbox_lock_failed"
  | Helper_unknown_error -> "helper_unknown_error"

let setup_error_code_count = 30

let setup_failure_display ~code ~message =
  Printf.sprintf "%s: %s" (setup_error_code_as_str code) message

(* sanitize_setup_metric_tag_value: metric tags keep a bounded
   safe alphabet; the exact sanitizer is utils-string, the
   sandbox-side contract is code + sanitized message only,
   never raw paths/usernames in tags. *)
let setup_metric_tag_contract =
  "metric tag = setup error code; message sanitized via \
   sanitize_metric_tag_value before tagging"

(* setup_mutex.rs: named mutex serializes setup across
   processes; security descriptor creation failure context
   "create sandbox setup mutex security", open failure
   "open sandbox setup mutex", WAIT_TIMEOUT wording below,
   other wait failure "wait for sandbox setup mutex". The
   guard releases on drop; abandoned-owner is not an error
   path distinct from acquisition upstream. *)
let setup_mutex_timeout_error timeout_ms =
  Printf.sprintf "timed out waiting for sandbox setup mutex after %d ms"
    timeout_ms

let setup_mutex_contexts =
  [ "create sandbox setup mutex security"; "open sandbox setup mutex";
    "wait for sandbox setup mutex" ]

(* identity.rs: sandbox_setup_is_complete{,_with_settings}
   reads marker + users file; logon_existing_sandbox_account
   order: read marker ("read sandbox setup marker"), parse
   marker ("parse sandbox setup marker"), read accounts
   ("read sandbox accounts"), parse accounts ("parse sandbox
   accounts"), DPAPI-unprotect password (base64 decode
   context "base64 decode password", UTF-8 context "sandbox
   password not utf-8"), LogonUser ("log on existing sandbox
   account"); credential mismatch is its own marker error
   type (SandboxAccountCredentialMismatch) so callers can
   re-provision instead of failing hard.
   require_logon_sandbox_creds refuses when setup incomplete. *)
let identity_logon_steps =
  [ "read sandbox setup marker"; "parse sandbox setup marker";
    "read sandbox accounts"; "parse sandbox accounts";
    "base64 decode password"; "sandbox password not utf-8";
    "log on existing sandbox account" ]

let identity_credential_mismatch_is_distinct = true

(* hide_users.rs: Winlogon UserList registry hiding is
   best-effort (log, never fail setup): key under
   SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon\
   SpecialAccounts\UserList, DWORD 0 per sandbox username;
   failure log "hide users: failed to update Winlogon
   UserList: {err}"; removal errors accumulate joined by
   "; " ("remove hidden sandbox user {username}: {error}");
   profile dir hiding sets hidden attribute, also logged
   only. *)
let hide_users_userlist_key =
  "SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Winlogon\\\
   SpecialAccounts\\UserList"

let hide_users_failure_log err =
  Printf.sprintf "hide users: failed to update Winlogon UserList: %s" err

let hide_users_best_effort = true

(* dpapi.rs: CryptProtectData/CryptUnprotectData over a
   CRYPT_INTEGER_BLOB, machine/user scope as called; error
   wording "CryptProtectData failed: {err}" /
   "CryptUnprotectData failed: {err}"; output blob freed with
   LocalFree. Protects sandbox account passwords at rest in
   sandbox_users.json (base64 of the protected blob). *)
let dpapi_protect_error err = Printf.sprintf "CryptProtectData failed: %s" err
let dpapi_unprotect_error err =
  Printf.sprintf "CryptUnprotectData failed: %s" err

(* cap.rs CapSids { workspace; readonly; workspace_by_cwd;
   writable_root_by_path } persisted as JSON in
   <codex_home>/cap_sid. Random SID shape S-1-5-21-a-b-c-d
   from four u32s (SmallRng from entropy). Load: existing
   JSON object parses -> use; legacy non-empty plain text ->
   that text is the workspace SID, fresh readonly, persist;
   missing/empty/unparseable -> fresh pair, persist.
   Per-cwd and per-write-root SIDs are created+persisted on
   first use, keyed by canonical_path_key; write-root SIDs
   join a token only while the root is currently allowed so
   stale ACLs never expand later sandboxes. Contexts:
   "create cap sid dir {dir}", "write cap sid file {path}",
   "read cap sid file {path}". *)
let cap_sid_file_name = "cap_sid"
let cap_sid_shape = "S-1-5-21-{a}-{b}-{c}-{d} (four random u32)"

type cap_load_outcome =
  | Cap_existing_json
  | Cap_legacy_plain_text
  | Cap_fresh

let cap_load_decision ~exists ~trimmed ~parses =
  if not exists then Cap_fresh
  else if
    String.length trimmed >= 2
    && trimmed.[0] = '{'
    && trimmed.[String.length trimmed - 1] = '}'
    && parses
  then Cap_existing_json
  else if trimmed <> "" && not (String.length trimmed > 0 && trimmed.[0] = '{')
  then Cap_legacy_plain_text
  else Cap_fresh

(* workspace_write_root_specificity / contains / overlaps:
   longest canonical root wins when several write roots cover
   a path; specificity is component depth. *)
let cap_root_specificity root =
  List.length (String.split_on_char '\\' root)

(* allow.rs compute_allow_paths_for_permissions: allow =
   canonical writable roots that exist, deny = their
   read-only subpaths that exist; non-existent paths are
   dropped from both sets (no materialization here). *)
let allow_deny_existing_only = true

(* deny_read_acl.rs plan_deny_read_acl_paths: keep lexical
   path and, when it exists, its canonical target (reparse
   target covered too); NotFound canonicalize keeps lexical
   only, other errors context "canonicalize deny-read path
   {path}"; dedup by lexical key (backslash->slash, trailing
   slash trimmed, ASCII-lowercased); any filesystem root in
   the plan refuses the whole plan. apply: missing paths
   materialized as directories first ("create deny-read path
   {path}") so the sandbox cannot create-then-read; ACE add
   context "apply deny-read ACE to {path}"; on any failure,
   ACEs added by this call are revoked before returning. *)
let deny_read_root_refusal root =
  Printf.sprintf "refusing to apply a deny-read ACE to filesystem root %s" root

let lexical_path_key path =
  let slashed =
    String.map (fun c -> if c = '\\' then '/' else c) path
  in
  let rec trim s =
    if String.length s > 0 && s.[String.length s - 1] = '/' then
      trim (String.sub s 0 (String.length s - 1))
    else s
  in
  String.lowercase_ascii (trim slashed)

let deny_read_plan ~paths ~canonicals =
  let planned = ref [] in
  let seen = ref [] in
  let push p =
    let key = lexical_path_key p in
    if not (List.mem key !seen) then begin
      seen := key :: !seen;
      planned := p :: !planned
    end
  in
  List.iter
    (fun path ->
      push path;
      match List.assoc_opt path canonicals with
      | Some (Some canonical) -> push canonical
      | _ -> ())
    paths;
  let planned = List.rev !planned in
  match
    List.find_opt
      (fun p ->
        String.length p = 3 && p.[1] = ':' && (p.[2] = '\\' || p.[2] = '/'))
      planned
  with
  | Some root -> Error (deny_read_root_refusal root)
  | None -> Ok planned

(* deny_read_state.rs: persistent per-principal state in
   .sandbox/deny_read_acl_state.json { principals: {sid:
   [paths]} }; sync applies the new desired set first, then
   revokes stale paths of the same SID only; malformed
   bookkeeping is rebuilt after applying current denies
   (unknown historical restrictions stay, never guessed
   away); state write is pretty JSON, context "serialize
   deny-read ACL state"; file access is handle-locked with
   bounded wait so concurrent launchers reconcile serially. *)
let deny_read_state_file = "deny_read_acl_state.json"
let deny_read_sync_order =
  [ "load state"; "apply desired deny-read ACEs";
    "revoke stale paths for same SID"; "persist state" ]

(* workspace_acl.rs: .codex and .agents under the command cwd
   get deny-write ACEs only when they already are directories
   (never materialized); is_command_cwd_root compares
   canonicalized root to canonical cwd. *)
let workspace_protected_subdirs = [ ".codex"; ".agents" ]
let workspace_protect_only_existing_dirs = true

(* path_normalization.rs: canonicalize_path falls back to the
   input on error (dunce, no \\?\ prefix); canonical_path_key
   = canonical, backslash->slash, ASCII-lowercase. *)
let canonical_path_key_of_canonical canonical =
  String.lowercase_ascii
    (String.map (fun c -> if c = '\\' then '/' else c) canonical)

(* ================================================================= *)
(* 3. Windows ACL/token/desktop execution deepening (OCCX-058)       *)
(*    WFP, ConPTY, process, proc-thread-attr, env/transport,        *)
(*    framed IO, stdio bridge, atomic write, no-reparse.             *)
(* ================================================================= *)

(* wfp.rs + wfp/filter_specs.rs + wfp/loopback.rs +
   wfp_setup.rs: persistent provider/sublayer/filter GUIDs
   are Codex-owned identities, never regenerated (orphans
   old objects). Install replaces the whole policy
   atomically in one transaction: open engine (INFINITE txn
   wait), begin, ensure provider, ensure sublayer, delete
   all twelve known filters, build ALE_USER_ID condition
   from account name (BuildExplicitAccessWithNameW
   FWP_ACTRL_MATCH_FILTER/GRANT_ACCESS, BuildSecurity-
   DescriptorW), add 8 base filters with provider key, add
   loopback filters unowned (no auto-start service; BFE
   keeps enforcing across restarts), commit; drop without
   commit aborts. Remove: 1000ms txn wait, delete filters,
   sublayer, provider (NOT_FOUND tolerated), commit.
   ensure_success wording: "{operation} failed: 0x{result:08X}"
   shape via format_error_code. *)
let wfp_session_name = "Codex Windows Sandbox WFP"
let wfp_provider_name = "Codex Windows Sandbox WFP"
let wfp_provider_description =
  "Persistent WFP provider for Codex Windows sandbox filters"
let wfp_sublayer_name = "Codex Windows Sandbox WFP"
let wfp_sublayer_description =
  "Persistent WFP sublayer for Codex Windows sandbox filters"
let wfp_provider_key = "2e31d31c-3948-4753-9117-e5d1a6496f41"
let wfp_sublayer_key = "e65054fd-4d32-4c7c-95ef-621f0cf6431a"

type wfp_condition =
  | Wfp_user
  | Wfp_protocol of int
  | Wfp_remote_port of int

type wfp_filter_spec = {
  wfp_key : string;
  wfp_name : string;
  wfp_description : string;
  wfp_layer : string;
  wfp_conditions : wfp_condition list;
}

let wfp_dns_conditions =
  [ Wfp_user; Wfp_remote_port 53; Wfp_remote_port 853 ]
(* Consecutive conditions on the same field match either port. *)
let wfp_smb_conditions =
  [ Wfp_user; Wfp_remote_port 445; Wfp_remote_port 139 ]
let wfp_udp_conditions = [ Wfp_user; Wfp_protocol 17 ]
let wfp_tcp_conditions = [ Wfp_user; Wfp_protocol 6 ]

let wfp_base_filters =
  [ { wfp_key = "9f5f3812-79f0-4fe9-9615-4c2c92d2f0ff";
      wfp_name = "codex_wfp_icmp_connect_v4";
      wfp_description = "Block sandbox-account ICMP connect v4";
      wfp_layer = "FWPM_LAYER_ALE_AUTH_CONNECT_V4";
      wfp_conditions = [ Wfp_user; Wfp_protocol 1 ] };
    { wfp_key = "87498484-45ab-4510-845e-ece8b791b3bc";
      wfp_name = "codex_wfp_icmp_connect_v6";
      wfp_description = "Block sandbox-account ICMP connect v6";
      wfp_layer = "FWPM_LAYER_ALE_AUTH_CONNECT_V6";
      wfp_conditions = [ Wfp_user; Wfp_protocol 58 ] };
    { wfp_key = "af4751de-f874-4a7b-a34d-f0d0f22d1d9b";
      wfp_name = "codex_wfp_icmp_assign_v4";
      wfp_description = "Block sandbox-account ICMP resource assignment v4";
      wfp_layer = "FWPM_LAYER_ALE_RESOURCE_ASSIGNMENT_V4";
      wfp_conditions = [ Wfp_user; Wfp_protocol 1 ] };
    { wfp_key = "ea10db66-a928-4b2e-a82e-a376a54f93ba";
      wfp_name = "codex_wfp_icmp_assign_v6";
      wfp_description = "Block sandbox-account ICMP resource assignment v6";
      wfp_layer = "FWPM_LAYER_ALE_RESOURCE_ASSIGNMENT_V6";
      wfp_conditions = [ Wfp_user; Wfp_protocol 58 ] };
    (* NAME_RESOLUTION_CACHE filters intentionally omitted:
       static shapes returned FWP_E_OUT_OF_BOUNDS. *)
    { wfp_key = "83172805-f6be-4ae1-9dc6-6847aef04e7f";
      wfp_name = "codex_wfp_dns_v4";
      wfp_description = "Block sandbox-account DNS ports 53 and 853 v4";
      wfp_layer = "FWPM_LAYER_ALE_AUTH_CONNECT_V4";
      wfp_conditions = wfp_dns_conditions };
    { wfp_key = "d23b2efb-1efb-46b2-96f3-b0ccda5690c8";
      wfp_name = "codex_wfp_dns_v6";
      wfp_description = "Block sandbox-account DNS ports 53 and 853 v6";
      wfp_layer = "FWPM_LAYER_ALE_AUTH_CONNECT_V6";
      wfp_conditions = wfp_dns_conditions };
    { wfp_key = "e1d6e0af-ce5f-471b-b2d3-15ca00e966f3";
      wfp_name = "codex_wfp_smb_v4";
      wfp_description = "Block sandbox-account SMB ports 445 and 139 v4";
      wfp_layer = "FWPM_LAYER_ALE_AUTH_CONNECT_V4";
      wfp_conditions = wfp_smb_conditions };
    { wfp_key = "c2bceca4-66ef-4a0f-ba80-f4f761b8c6f0";
      wfp_name = "codex_wfp_smb_v6";
      wfp_description = "Block sandbox-account SMB ports 445 and 139 v6";
      wfp_layer = "FWPM_LAYER_ALE_AUTH_CONNECT_V6";
      wfp_conditions = wfp_smb_conditions } ]

let wfp_loopback_udp_filters =
  [ { wfp_key = "420b026f-9dc9-4aea-88f4-0f2b9feab39a";
      wfp_name = "codex_wfp_loopback_udp_v4";
      wfp_description = "Block unapproved offline sandbox loopback UDP v4";
      wfp_layer = "FWPM_LAYER_ALE_AUTH_CONNECT_V4";
      wfp_conditions = wfp_udp_conditions };
    { wfp_key = "8d917c81-99cc-45e7-84d6-824df860cfb8";
      wfp_name = "codex_wfp_loopback_udp_v6";
      wfp_description = "Block unapproved offline sandbox loopback UDP v6";
      wfp_layer = "FWPM_LAYER_ALE_AUTH_CONNECT_V6";
      wfp_conditions = wfp_udp_conditions } ]

let wfp_loopback_tcp_filters =
  [ { wfp_key = "ba10c618-84e7-4b83-8f74-36e22b2fa1ff";
      wfp_name = "codex_wfp_loopback_tcp_v4";
      wfp_description = "Block unapproved offline sandbox loopback TCP v4";
      wfp_layer = "FWPM_LAYER_ALE_AUTH_CONNECT_V4";
      wfp_conditions = wfp_tcp_conditions };
    { wfp_key = "fe7f22b8-5cf5-4adb-b2aa-71fc0a8f5d44";
      wfp_name = "codex_wfp_loopback_tcp_v6";
      wfp_description = "Block unapproved offline sandbox loopback TCP v6";
      wfp_layer = "FWPM_LAYER_ALE_AUTH_CONNECT_V6";
      wfp_conditions = wfp_tcp_conditions } ]

let wfp_all_filters =
  wfp_base_filters @ wfp_loopback_udp_filters @ wfp_loopback_tcp_filters

(* loopback::install: blocked_tcp None -> 0 filters (local
   binding allowed, policy replaced without loopback set);
   Some ranges -> UDP pair always (loopback flag condition
   FWP_CONDITION_FLAG_IS_LOOPBACK, FLAGS_ALL_SET), TCP pair
   only when ranges non-empty, remote-port range conditions
   consecutive = match any range; count = 2 or 4. *)
let wfp_loopback_count = function
  | None -> 0
  | Some [] -> 2
  | Some _ -> 4

let wfp_install_steps =
  [ "FwpmEngineOpen0 (txnWaitTimeout INFINITE)";
    "FwpmTransactionBegin0"; "ensure provider"; "ensure sublayer";
    "delete all 12 known filters"; "build ALE_USER_ID condition";
    "add 8 base filters (provider-owned)";
    "add loopback filters (unowned)"; "FwpmTransactionCommit0" ]

let wfp_remove_steps =
  [ "FwpmEngineOpen0 (txnWaitTimeout 1000ms)"; "FwpmTransactionBegin0";
    "delete all 12 known filters";
    "FwpmSubLayerDeleteByKey0 (not-found tolerated)";
    "FwpmProviderDeleteByKey0 (not-found tolerated)";
    "FwpmTransactionCommit0" ]

let wfp_error_code_format result = Printf.sprintf "0x%08X" result

(* wfp_setup.rs: install wrapper catches panics, emits
   codex.windows_sandbox.wfp_setup_success/failure metrics
   under service name codex-windows-sandbox-setup, logs
   "WFP setup failed for {offline_username}: {error}", panic
   payloads stringified ("unknown panic payload" fallback,
   "panic: {error}" in report); metrics provider init
   failure context "failed to initialize WFP setup metrics
   provider: {err}" never blocks filter install. *)
let wfp_setup_service_name = "codex-windows-sandbox-setup"
let wfp_setup_success_metric = "codex.windows_sandbox.wfp_setup_success"
let wfp_setup_failure_metric = "codex.windows_sandbox.wfp_setup_failure"
let wfp_setup_failure_log ~offline_username ~error =
  Printf.sprintf "WFP setup failed for %s: %s" offline_username error

(* conpty/mod.rs (windows-sandbox): ConptyInstance owns HPCON
   + input write / output read pipe ends + optional job;
   take_input_write/take_output_read hand ownership to the
   stdio bridge exactly once; spawn_conpty_process_as_user
   builds STARTUPINFOEXW with pseudoconsole + handle list +
   job attributes and CreateProcessAsUserW, error context
   carries the Win32 code. Distinct from utils/pty conpty
   (round-8 Codex_spawn_exec): this one spawns as the sandbox
   user on the private desktop. *)
let conpty_sandbox_facts =
  [ "HPCON + pipe ends owned by ConptyInstance";
    "take_input_write/take_output_read are one-shot";
    "spawn as sandbox user via CreateProcessAsUserW";
    "private desktop + job object attached at creation" ]

(* process.rs: make_env_block sorts keys case-insensitively
   into a double-NUL UTF-16 block; spawn_process_with_pipes
   creates stdin/stdout/stderr pipes ("CreatePipe stdin
   failed: {code}" etc.), job created before spawn ("create
   process job"), std handles made inheritable selectively
   ("GetStdHandle failed: {code}", "SetHandleInformation
   failed: {code}"); ConsoleMode/StdinMode/StderrMode pick
   inherit vs pipe vs null; read_handle_loop drains a handle
   on a thread invoking on_chunk per read. *)
let process_pipe_errors =
  [ "CreatePipe stdin failed"; "CreatePipe stdout failed";
    "CreatePipe stderr failed"; "create process job";
    "GetStdHandle failed"; "SetHandleInformation failed" ]

(* proc_thread_attr.rs: attribute list sized by two-pass
   InitializeProcThreadAttributeList; constants below;
   set_pseudoconsole/set_handle_list/set_job/
   preserve_desktop_app_context each UpdateProcThread-
   Attribute exactly once, backing storage (handle vec,
   HPCON) kept alive until CreateProcess returns. *)
let proc_thread_attribute_handle_list = 0x00020002
let proc_thread_attribute_job_list = 0x0002000D
let proc_thread_attribute_pseudoconsole = 0x00020016

(* env.rs: normalize_null_device_env rewrites /dev/null
   spellings to NUL; ensure_non_interactive_pager sets
   PAGER=cat-class defaults only when unset; inherit_path_env
   fills PATH from the host when the workload env lacks it;
   apply_no_network_to_env strips proxy variables and points
   them at a dead loopback endpoint for offline sandboxes;
   home resolution failure is anyhow "no home dir". *)
let env_no_home_dir_error = "no home dir"

(* environment_transport.rs: payload chunked into
   CODEX_SANDBOX_LAUNCH_<i> variables, 16KiB chunks minus
   framing, count in CODEX_SANDBOX_LAUNCH_COUNT, byte length
   in CODEX_SANDBOX_LAUNCH_BYTES, hard cap 16MiB
   (MAX_CHUNKS derived); decode validates count/length/
   every chunk present, contexts "non-Unicode sandbox launch
   environment value/key", "missing sandbox launch chunk
   count", "missing sandbox launch payload length", "missing
   sandbox launch chunk"; decode_and_scrub removes every
   CODEX_SANDBOX_LAUNCH_* key from the child env even on
   decode failure paths the caller chooses. is_key matches
   the prefix family only. *)
let env_transport_prefix = "CODEX_SANDBOX_LAUNCH_"
let env_transport_count_key = "CODEX_SANDBOX_LAUNCH_COUNT"
let env_transport_bytes_key = "CODEX_SANDBOX_LAUNCH_BYTES"
let env_transport_chunk_bytes = 16 * 1024
let env_transport_max_bytes = 16 * 1024 * 1024
let env_transport_max_chunks =
  env_transport_max_bytes / (env_transport_chunk_bytes - 3) + 1

let env_transport_is_key key =
  String.length key >= String.length env_transport_prefix
  && String.sub key 0 (String.length env_transport_prefix)
     = env_transport_prefix

let env_transport_chunk_count payload_len =
  if payload_len = 0 then 0
  else
    (payload_len + env_transport_chunk_bytes - 4)
    / (env_transport_chunk_bytes - 3)

let env_transport_encode_decision payload_len =
  if payload_len > env_transport_max_bytes then
    Error "sandbox launch payload too large"
  else Ok (env_transport_chunk_count payload_len)

(* launch_environment.rs: payloads over 24,000 UTF-16 units
   move to environment transport (--launch-payload-env),
   small launches keep argv; inherited CODEX_SANDBOX_LAUNCH_*
   keys are always stripped from the child command first so a
   wrapper never leaks its own chunks into setup. *)
let launch_payload_env_arg = "--launch-payload-env"
let launch_payload_env_threshold_utf16 = 24000
let launch_needs_environment utf16_len =
  utf16_len > launch_payload_env_threshold_utf16

(* framed_io.rs: u32 length-prefixed JSON frames, 8MiB cap
   both directions ("frame too large: {len}"), EOF before a
   header is Ok(None), partial frame is an error; reads poll
   at 5ms so named-pipe waits stay cancellable. *)
let framed_max_len = 8 * 1024 * 1024
let framed_poll_interval_ms = 5
let framed_too_large_error len = Printf.sprintf "frame too large: %d" len

let framed_header len =
  [ Char.chr (len land 0xff);
    Char.chr ((len lsr 8) land 0xff);
    Char.chr ((len lsr 16) land 0xff);
    Char.chr ((len lsr 24) land 0xff) ]

(* stdio_bridge.rs: bridges ConPTY/pipe stdio to the framed
   IPC streams; output threads forward chunks as Output
   frames, stdin frames write through, close/resize/terminate
   are control-only; bridge teardown never blocks child exit
   reporting. *)
let stdio_bridge_facts =
  [ "stdout/stderr drained on threads into Output frames";
    "Stdin frames written to child stdin / ConPTY input";
    "CloseStdin/Resize/Terminate are control messages";
    "exit frame sent after drain, not before" ]

(* file_write.rs write_file_atomically: parent + file name
   required ("output must have a parent directory", "output
   must have a file name"), temp file in the same directory
   via NtCreateFile (FILE_CREATE, synchronous non-alert,
   non-directory), contents written + flushed, rename over
   the target (FILE_RENAME_INFORMATION class 10) so readers
   never see a torn file; temp name generation context
   "generate sandbox output name". *)
let file_write_contexts =
  [ "output must have a parent directory"; "output must have a file name";
    "generate sandbox output name" ]

let nt_file_create = 2
let nt_file_synchronous_io_nonalert = 0x20
let nt_file_non_directory_file = 0x40
let nt_file_rename_information_class = 10

(* no_reparse_dir.rs: validate_local_directory_path rejects
   alternate data streams ("directory path cannot contain
   alternate data streams") and relative/nested prefix
   components; open_directory_no_reparse walks components
   with NtCreateFile relative opens, STATUS_REPARSE_POINT_
   ENCOUNTERED (0xC000050B) maps to "path contains a reparse
   point", other failures context "NtCreateFile", drive
   resolution context "resolve directory drive"; guard file
   creation contexts "generate sandbox directory guard name"
   / "create sandbox directory guard"; overlong paths
   "no-reparse path is too long". *)
let nt_status_reparse_point_encountered = 0xC000050B
let no_reparse_errors =
  [ "directory path cannot contain alternate data streams";
    "directory path cannot contain relative or nested prefix components";
    "path contains a reparse point"; "no-reparse path is too long" ]

(* helper_materialization.rs: command runner exe
   codex-command-runner.exe materialized under the sandbox
   bin dir keyed by build version (dev sentinel 0.0.0 always
   refreshes); resolve_exe_for_launch prefers the materialized
   copy, falls back to the source exe; contexts "resolve
   registered Core helper source", "resolve current
   executable for helper lookup"; stale copies replaced
   atomically, never while a runner holds them open. *)
let helper_command_runner_exe = "codex-command-runner.exe"
let helper_dev_build_version_sentinel = "0.0.0"

(* runtime_ownership.rs + installation_record.rs +
   package_identity.rs + app_package.rs + service_identity.rs
   + service_diagnostics.rs: SetupRuntime legacy|registered
   (kebab-case, default legacy); app runner alias
   codex-core-command-runner.exe; service registers its
   package only for offline/online managed accounts.
   Installation record lives in HKLM SOFTWARE\OpenAI\Codex\
   WindowsSandboxService value ProvisionedInstallation
   (UTF-16 JSON, null-terminated, <=4096 units; contexts
   "read protected sandbox installation record", "sandbox
   installation record is not null-terminated", "decode/
   parse/serialize/persist protected sandbox installation
   record"); registered-core state in the RegisteredCore
   child key so old services' whole-key delete fails instead
   of destroying Core state. RuntimeRegistration written
   before registration (restart cannot lose cleanup
   ownership), ready_package committed only after both
   account registrations + metadata grants succeed, retiring
   fences setup during teardown (old non-null phase journals
   fail to decode rather than lose the fence).
   can_resume_registration: not retiring, exactly two
   distinct accounts, both alias paths present, no cleanup
   logon pending. admit_owner: same user SID + codex_home +
   package family (case-insensitive) else "registered
   sandbox resources belong to a different owner or package";
   retiring/cleanup-pending else "registered sandbox cleanup
   must finish before provisioning". Callers hold the setup
   mutex while admitting/changing ownership. *)
let setup_runtime_names = [ "legacy"; "registered" ]
let app_core_runner_alias = "codex-core-command-runner.exe"
let installation_key = "SOFTWARE\\OpenAI\\Codex\\WindowsSandboxService"
let installation_value = "ProvisionedInstallation"
let core_installation_key =
  "SOFTWARE\\OpenAI\\Codex\\WindowsSandboxService\\RegisteredCore"
let installation_max_value_units = 4096

let runtime_can_resume ~retiring ~accounts =
  (not retiring)
  && List.length accounts = 2
  &&
  let a, b = (List.nth accounts 0, List.nth accounts 1) in
  a <> b

let runtime_admit_owner_errors =
  [ "registered sandbox resources belong to a different owner or package";
    "registered sandbox cleanup must finish before provisioning";
    "registered runtime ownership is missing" ]

(* package_identity: two-pass GetPackageFamilyName; contexts
   "query the process package family", "read the process
   package family"; refusals "the process package family has
   an invalid length", "the package-family API returned an
   invalid length", "the process package family is not
   null-terminated", "the process package family is
   malformed", "the package family contains invalid UTF-16".
   Unpackaged process -> None, not an error. *)
let package_identity_errors =
  [ "query the process package family"; "read the process package family";
    "the process package family has an invalid length";
    "the package-family API returned an invalid length";
    "the process package family is not null-terminated";
    "the process package family is malformed";
    "the package family contains invalid UTF-16" ]

(* app_package: registered_core_requested gates the app-
   contained Core path; runner image verified against the
   OS-staged package root ("resolve OS-staged package root",
   "registered Core runner has no package identity",
   "resolve registered Core runner", "inspect registered
   Core runner image", "unterminated package name");
   refresh/launch refusals "app runtime registration
   requires a managed sandbox account", "registered Core
   setup has not completed", "registered Core launch
   requires an installed app", "managed account registration
   is not ready; retry setup", "registered Core alias is not
   ready; retry setup". *)
let app_package_errors =
  [ "app runtime registration requires a managed sandbox account";
    "registered Core setup has not completed";
    "registered Core launch requires an installed app";
    "managed account registration is not ready; retry setup";
    "registered Core alias is not ready; retry setup" ]

(* service_identity: packaged channel service name
   CodexSandboxService.<name-before-last-underscore>,
   unpackaged legacy CodexSandboxService; pipe name is the
   provisioning pipe qualified by full family. Env hint
   CODEX_WINDOWS_SANDBOX_PACKAGE_FAMILY is lookup-only
   (admission verifies OS identity); hint validation: name
   1..50 chars [A-Za-z0-9.-], publisher exactly 13
   alphanumerics, else "invalid service package family";
   non-UTF8 hint "service package family is not UTF-8". *)
let legacy_service_name = "CodexSandboxService"
let service_family_hint_env = "CODEX_WINDOWS_SANDBOX_PACKAGE_FAMILY"

let service_name_of_family = function
  | None -> legacy_service_name
  | Some family -> (
      match String.rindex_opt family '_' with
      | Some i ->
          "CodexSandboxService." ^ String.sub family 0 i
      | None -> legacy_service_name)

let service_family_hint_valid family =
  match String.rindex_opt family '_' with
  | None -> false
  | Some i ->
      let name = String.sub family 0 i in
      let publisher =
        String.sub family (i + 1) (String.length family - i - 1)
      in
      let alnum c =
        (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
      in
      name <> "" && String.length name <= 50
      && String.for_all (fun c -> alnum c || c = '.' || c = '-') name
      && String.length publisher = 13
      && String.for_all alnum publisher

(* service_diagnostics: ServiceStopReason numeric evidence
   only (starting=1 .. registration_interrupted=7), recorded
   as REG_QWORD CodexLastStop = reason<<32 | hresult under
   the service key; never recreates a key Windows is
   uninstalling; failure never affects service lifecycle; no
   event-log text or user data collected. *)
let service_stop_reasons =
  [ (1, "starting"); (2, "stop_requested"); (3, "shutdown");
    (4, "owner_removed"); (5, "startup_failed"); (6, "broker_failed");
    (7, "registration_interrupted") ]

let service_last_stop_value ~reason ~hresult =
  (Int64.shift_left (Int64.of_int reason) 32)
  |> Int64.logor (Int64.of_int hresult)

(* logging.rs: daily sandbox log files (prefix sandbox,
   suffix log, keep 90), command preview truncated at 200
   chars, lines "[YYYY-MM-DD HH:MM:SS.mmm <exe>] START:/
   SUCCESS:/FAILURE: <preview> [(detail)]", debug only when
   SBX_DEBUG=1 (also eprintln), setup log writer is a
   process-global locked handle ("setup log lock poisoned",
   "clone setup log") released without path fallback. *)
let log_command_preview_limit = 200
let log_file_prefix = "sandbox"
let log_file_suffix = "log"
let log_max_files = 90

let log_preview command =
  let joined = String.concat " " command in
  if String.length joined <= log_command_preview_limit then joined
  else String.sub joined 0 log_command_preview_limit

let log_start_line command = "START: " ^ log_preview command
let log_success_line command = "SUCCESS: " ^ log_preview command
let log_failure_line command detail =
  Printf.sprintf "FAILURE: %s (%s)" (log_preview command) detail

(* winutil.rs: SANDBOX_USERS_GROUP CodexSandboxUsers,
   comment "Codex sandbox internal group (managed)";
   to_wide NUL-terminates UTF-16; quote_windows_arg is the
   CRT quoting rule (quote when empty/space/quote, double
   backslashes before quotes and at end);
   argv_to_command_line joins with single spaces;
   format_last_error renders code + system message;
   string_from_sid_bytes via ConvertSidToStringSidW;
   well-known SIDs administrators S-1-5-32-544, users
   S-1-5-32-545, authenticated S-1-5-11, everyone S-1-1-0,
   system S-1-5-18; resolve_sid contexts "resolve Windows
   account name", "GetLengthSid failed for {sid}", "CopySid
   failed for {sid}". *)
let sandbox_users_group = "CodexSandboxUsers"
let sandbox_users_group_comment = "Codex sandbox internal group (managed)"

let well_known_sids =
  [ ("administrators", "S-1-5-32-544"); ("users", "S-1-5-32-545");
    ("authenticated_users", "S-1-5-11"); ("everyone", "S-1-1-0");
    ("system", "S-1-5-18") ]

let quote_windows_arg arg =
  let needs_quote =
    arg = ""
    || String.exists (fun c -> c = ' ' || c = '\t' || c = '"') arg
  in
  if not needs_quote then arg
  else
    let buf = Buffer.create (String.length arg + 8) in
    Buffer.add_char buf '"';
    let backslashes = ref 0 in
    String.iter
      (fun c ->
        if c = '\\' then incr backslashes
        else if c = '"' then begin
          for _ = 1 to (!backslashes * 2) + 1 do
            Buffer.add_char buf '\\'
          done;
          Buffer.add_char buf '"';
          backslashes := 0
        end
        else begin
          for _ = 1 to !backslashes do
            Buffer.add_char buf '\\'
          done;
          backslashes := 0;
          Buffer.add_char buf c
        end)
      arg;
    for _ = 1 to !backslashes * 2 do
      Buffer.add_char buf '\\'
    done;
    Buffer.add_char buf '"';
    Buffer.contents buf

(* cmd_script.rs: exactly [cmd|cmd.exe, /c, script] (case-
   insensitive program/switch, no quote/NUL in program, no
   NUL in script) serializes as "<program>" /s /c "<script>"
   so cmd strips exactly the outer pair; anything else None
   and the caller uses CRT quoting. *)
let cmd_script_command_line = function
  | [ program; switch; script ] ->
      let name =
        match
          max (String.rindex_opt program '/') (String.rindex_opt program '\\')
        with
        | Some i ->
            String.sub program (i + 1) (String.length program - i - 1)
        | None -> program
      in
      let lower = String.lowercase_ascii in
      if
        (lower name = "cmd.exe" || lower name = "cmd")
        && lower switch = "/c"
        && (not (String.contains program '"'))
        && (not (String.contains program '\000'))
        && not (String.contains script '\000')
      then Some (Printf.sprintf "\"%s\" /s /c \"%s\"" program script)
      else None
  | _ -> None

(* winutil.rs argv_to_command_line: cmd-script form first, else
   CRT quoting joined with single spaces. *)
let argv_to_command_line argv =
  match cmd_script_command_line argv with
  | Some command_line -> command_line
  | None -> String.concat " " (List.map quote_windows_arg argv)

(* sandbox_utils.rs: ensure_codex_home_exists creates the
   home dir tree; inject_git_safe_directory adds the cwd as
   a git safe.directory via env config pairs (never writes
   the user's gitconfig) so sandboxed git accepts the
   workspace ownership. *)
let git_safe_directory_env_keys =
  [ "GIT_CONFIG_COUNT"; "GIT_CONFIG_KEY_"; "GIT_CONFIG_VALUE_" ]

(* ssh_config_dependencies.rs: dependency paths start with
   ~/.ssh/config, follow Include directives recursively
   (depth cap 32, visited-set cycle guard, unreadable files
   skipped), and collect profile-path directive targets:
   certificatefile, controlpath, globalknownhostsfile,
   identityagent, identityfile, revokedhostkeys,
   userknownhostsfile. These become read grants so ssh works
   inside the sandbox without opening the whole profile. *)
let ssh_profile_path_directives =
  [ "certificatefile"; "controlpath"; "globalknownhostsfile";
    "identityagent"; "identityfile"; "revokedhostkeys";
    "userknownhostsfile" ]

let ssh_config_max_depth = 32

(* uninstall_windows.rs: legacy cleanup removes accounts/
   group/WFP/firewall/registry state; packaged cleanup is
   prepare (retain tokens, fence via retiring journal) then
   finish, so a restart mid-cleanup resumes instead of
   replaying provisioning; principals/processes submodules
   enumerate sandbox accounts and kill lingering processes
   before account deletion. *)
let uninstall_order =
  [ "fence retiring journal"; "kill lingering sandbox processes";
    "remove WFP filters"; "remove firewall rules";
    "delete sandbox accounts"; "delete sandbox users group";
    "remove installation record"; "remove sandbox dirs" ]

(* resolved_permissions.rs: token mode derives from the
   permission profile (read-only vs workspace-write
   restricting SID sets); validate_elevated_filesystem_policy
   requires a cwd filesystem root ("command cwd has no
   filesystem root") and effective :root read access
   ("elevated Windows sandbox requires effective `:root`
   read access"); resolve_workload_temp_paths materializes
   TMP/TEMP roots inside the grant set. *)
let resolved_permissions_errors =
  [ "command cwd has no filesystem root";
    "elevated Windows sandbox requires effective `:root` read access" ]

(* ================================================================= *)
(* 4. Elevated runner + provisioning service (OCCX-058)              *)
(*    elevated/{ipc_framed,runner_pipe,runner_client,                *)
(*    runner_metrics}, provisioning_protocol/client.                 *)
(* ================================================================= *)

(* ipc_framed.rs: IPC_PROTOCOL_VERSION 6, FramedMessage
   {version, type, payload} JSON, length-prefixed via
   framed_io. Parent->runner: spawn_request, stdin,
   close_stdin, resize, terminate. Runner->parent:
   spawn_ready {process_id}, output {data_b64, stream
   stdout|stderr}, exit {exit_code, timed_out}, error
   {message, stage read_spawn_request|spawn_child|
   write_spawn_ready, windows_error_code}. SpawnRequest
   fields in order: command, cwd, env, permission_profile,
   workspace_roots, codex_home, real_codex_home, cap_sids,
   network_proxy_restricting_sid (default), timeout_ms, tty,
   stdin_open (default), private_desktop_name. Payload bytes
   are standard base64. Legacy restricted-token path does
   not use this protocol. *)
let ipc_protocol_version = 6

type ipc_message_kind =
  | Ipc_spawn_request
  | Ipc_spawn_ready
  | Ipc_output
  | Ipc_stdin
  | Ipc_close_stdin
  | Ipc_resize
  | Ipc_exit
  | Ipc_error
  | Ipc_terminate

let ipc_message_tag = function
  | Ipc_spawn_request -> "spawn_request"
  | Ipc_spawn_ready -> "spawn_ready"
  | Ipc_output -> "output"
  | Ipc_stdin -> "stdin"
  | Ipc_close_stdin -> "close_stdin"
  | Ipc_resize -> "resize"
  | Ipc_exit -> "exit"
  | Ipc_error -> "error"
  | Ipc_terminate -> "terminate"

let ipc_direction = function
  | Ipc_spawn_request | Ipc_stdin | Ipc_close_stdin | Ipc_resize
  | Ipc_terminate ->
      "parent->runner"
  | Ipc_spawn_ready | Ipc_output | Ipc_exit | Ipc_error -> "runner->parent"

let ipc_spawn_request_fields =
  [ "command"; "cwd"; "env"; "permission_profile"; "workspace_roots";
    "codex_home"; "real_codex_home"; "cap_sids";
    "network_proxy_restricting_sid"; "timeout_ms"; "tty"; "stdin_open";
    "private_desktop_name" ]

let ipc_error_stages =
  [ "read_spawn_request"; "spawn_child"; "write_spawn_ready" ]

(* runner_pipe.rs: pipe_pair mints unique inbound/outbound
   named-pipe names; create_named_pipe ACLs the pipe to the
   sandbox username (PIPE_ACCESS_INBOUND 0x1 / OUTBOUND
   0x2); connect_pipe verifies the connecting client PID is
   the expected runner PID before trusting frames;
   find_runner_exe resolves the materialized runner under
   the sandbox bin dir. *)
let pipe_access_inbound = 0x00000001
let pipe_access_outbound = 0x00000002

(* runner_client.rs: spawn-ready and pipe-connect timeouts
   15s each; error-mode flags SEM_FAILCRITICALERRORS|
   SEM_NOGPFAULTERRORBOX (0x1|0x2) set for the runner;
   refreshable Windows errors (access/identity class) trigger
   one setup refresh + retry, others fail; command targeting
   WindowsApps paths gets the app-package treatment; wording
   "runner pipe closed before spawn_ready", "runner
   {pipe_label} connect thread exited before reporting its
   result", "runner {pipe_label} connect thread exited
   before publishing its handle". *)
let runner_spawn_ready_timeout_secs = 15
let runner_pipe_connect_timeout_secs = 15
let runner_error_mode_flags = 0x0001 lor 0x0002
let runner_wait_object_0 = 0

let runner_errors =
  [ "runner pipe closed before spawn_ready";
    "runner {pipe_label} connect thread exited before reporting its result";
    "runner {pipe_label} connect thread exited before publishing its handle" ]

(* runner_metrics.rs: command outcome tag from (exit_code,
   timed_out): success / failure / timeout / unknown. *)
let runner_command_outcome = function
  | None -> "unknown"
  | Some (_, true) -> "timeout"
  | Some (0, false) -> "success"
  | Some (_, false) -> "failure"

(* provisioning_protocol.rs: version 1, pipe
   \\.\pipe\OpenAI.CodexSandbox (family-qualified per
   service_identity), framed JSON like ipc_framed;
   request/response deny_unknown_fields; response status
   ok|error {message}; group-change sentinel wording below;
   proxy listeners payload carries the offline proxy ports. *)
let provisioning_protocol_version = 1
let provisioning_pipe_name = "\\\\.\\pipe\\OpenAI.CodexSandbox"
let provisioning_group_changed_error =
  "sandbox group changed before authentication"

(* provisioning_client.rs: 120s provisioning timeout, 5s
   service startup timeout; refresh_registered_core_via_
   service and provision_windows_sandbox_via_service share
   the exchange: connect (bounded retry until deadline),
   verify pipe server PID matches the running service
   ("the provisioning pipe server does not match the running
   service"), send request, read response ("unexpected
   sandbox provisioning response message"); unavailable
   service is a distinct outcome, not a hard error, for
   unpackaged callers (ordinary elevated setup fallback);
   register_desktop_installation refusal "desktop uninstall
   registration service is unavailable"; service start/open
   via SCM with least access. *)
let provisioning_timeout_secs = 120
let provisioning_service_startup_timeout_secs = 5

let provisioning_errors =
  [ "the provisioning pipe server does not match the running service";
    "unexpected sandbox provisioning response message";
    "desktop uninstall registration service is unavailable" ]

let provisioning_exchange_steps =
  [ "connect pipe before deadline"; "verify server pid == service pid";
    "write provisioning frame"; "read provisioning frame";
    "map status ok/error" ]

(* ================================================================= *)
(* 5. MXC SDK call bodies (OCCX-058)                                 *)
(*    mxc-sandbox/src/{lib,native}.rs; mxc-sdk 1.2.0 pinned to       *)
(*    microsoft/mxc rev d666552e8d88074f337ac522973341221f5f15cb.   *)
(* ================================================================= *)

let mxc_arg1 = "--__codex-windows-mxc"
let mxc_sdk_version = "1.2.0"
let mxc_sdk_rev = "d666552e8d88074f337ac522973341221f5f15cb"

(* validate_managed_network order: ports non-empty, no zero
   port, allow_local_binding required (native host-loopback
   is bidirectional, client-only cannot be enforced). *)
let mxc_validate_managed_network ~ports ~allow_local_binding =
  if ports = [] then
    Error "MXC managed networking requires dedicated proxy ports"
  else if List.mem 0 ports then Error "MXC proxy ports must be nonzero"
  else if not allow_local_binding then
    Error
      "MXC cannot enforce managed networking with \
       allow_local_binding=false: native host-loopback access is \
       bidirectional"
  else Ok ()

(* create_command_args: policy cwd must be Unicode ("MXC
   requires a Unicode policy working directory"), managed
   network validated, MxcCommand {permissions,
   sandbox_policy_cwd, managed_network, command,
   default_child_env} transport-encoded into env (default_
   child_env iff every env key is already a transport key);
   CODEX_HOME resolved from host env (canonicalized dir) or
   ~/.codex, appended as argv2 when Unicode; argv is exactly
   [--__codex-windows-mxc, codex_home?]. The helper removes
   launcher env vars before starting the sandboxed command;
   workload env may omit/override host CODEX_HOME safely. *)
let mxc_create_args_errors =
  [ "MXC requires a Unicode policy working directory" ]

let mxc_argv ~codex_home =
  match codex_home with
  | Some home -> [ mxc_arg1; home ]
  | None -> [ mxc_arg1 ]

(* is_available: windows-only availability probe (round 9);
   deliberately excludes MXC AppContainer fallback backends;
   off-windows false. prepare_file_system_policy order:
   materialize temporary paths from env entries, resolve
   deny-read paths, expand deny globs into the policy,
   full-disk-write returns early, else volume roots +
   implicit read roots materialized. Policy conversion is
   portable; execution requires a usable process security
   environment and never enters ACL fallbacks. *)
let mxc_prepare_policy_steps =
  [ "materialize_temporary_paths(env entries)";
    "resolve_windows_deny_read_paths"; "with_expanded_deny_globs";
    "full-disk-write early return"; "volume_roots";
    "implicit_read_roots"; "materialize_volume_roots" ]

(* native::launch: SpawnExtendedOptions default with stdio
   Inherit; spawn_with_extended_options failure exits via
   spawn_exit_code (diagnostic range, outside common exit
   codes); phase=wait spawn_ms log; child.wait context
   "waiting for the MXC command"; phase=finished outcome/
   wait_ms log; Exited(code) -> code, TimedOut -> bail "MXC
   command timed out". advapi32 linked for tracelogging ETW
   exports the SDK leaves to the application. Job ownership
   rides with the SDK child handle. *)
let mxc_launch_steps =
  [ "SpawnExtendedOptions::default, stdio=Inherit";
    "v1::spawn_with_extended_options(request, options)";
    "log phase=wait spawn_ms"; "child.wait()";
    "log phase=finished outcome wait_ms";
    "Exited(code) | TimedOut bail" ]

let mxc_wait_context = "waiting for the MXC command"
let mxc_timed_out_error = "MXC command timed out"
let mxc_advapi32_link_fact =
  "advapi32 linked for tracelogging ETW exports (mxc-sdk 1.2.3 note)"

(* spawn_exit_code: CreateProcessSecurityEnvironment keeps
   the Win32 number only for HRESULT_FROM_WIN32 (0x8007xxxx)
   as 1100000+win32, else 1000006; BackendUnavailable
   1000002, PolicyValidation 1000003, MalformedRequest
   1000004, anything else 1000005. A child can return any
   i32, so these are diagnostic only. *)
type mxc_error_code =
  | Mxc_backend_unavailable
  | Mxc_policy_validation
  | Mxc_malformed_request
  | Mxc_other_error

let mxc_spawn_exit_code ~operation ~native_code ~code =
  if operation = Some "CreateProcessSecurityEnvironment" then
    match native_code with
    | Some hex
      when String.length hex = 10 && String.sub hex 0 6 = "0x8007" -> (
        match int_of_string_opt ("0x" ^ String.sub hex 6 4) with
        | Some win32 -> 1100000 + win32
        | None -> 1000006)
    | _ -> 1000006
  else
    match code with
    | Mxc_backend_unavailable -> 1000002
    | Mxc_policy_validation -> 1000003
    | Mxc_malformed_request -> 1000004
    | Mxc_other_error -> 1000005

(* run_main: dispatched before ordinary CLI parsing; prepare
   failure exit 1000001, launch/wait failure exit 1 (child
   may already have started), success exits with child code;
   exit_with_error logs "launch failed: {error:#}" and
   eprintln "MXC launcher: {error:#}"; off-windows eprintln
   "MXC sandbox execution requires Windows", exit 1. *)
let mxc_prepare_exit_code = 1000001
let mxc_wait_exit_code = 1
let mxc_off_windows_error = "MXC sandbox execution requires Windows"
let mxc_launcher_error_prefix = "MXC launcher: "

(* ================================================================= *)
(* 6. Tree-sitter C grammar binding + table extraction               *)
(*    shell-command bash/PowerShell lowering consumption;            *)
(*    apply-patch query consumption. Pins: tree-sitter 0.25.10,      *)
(*    tree-sitter-bash 0.25, tree-sitter-powershell =0.26.4.         *)
(* ================================================================= *)

let ts_core_version = "0.25.10"
let ts_bash_version = "0.25"
let ts_powershell_version = "=0.26.4"

(* C binding surface a host implementation must provide.
   Grammar entry points return a TSLanguage* whose tables
   (parse table, symbol/field name tables, node-type metadata,
   external scanner hooks, lex modes) are static generated
   data in parser.c/scanner.c; occx extraction registers the
   table shapes below for host injection and never edits
   grammar tables by hand. ABI version mismatch is a load
   failure (set_language error), surfaced per-grammar below. *)
let ts_c_symbols =
  [ "tree_sitter_bash"; "tree_sitter_powershell";
    "ts_parser_new"; "ts_parser_delete"; "ts_parser_set_language";
    "ts_parser_language"; "ts_parser_parse_string";
    "ts_parser_reset"; "ts_parser_set_timeout_micros";
    "ts_tree_delete"; "ts_tree_root_node"; "ts_tree_copy";
    "ts_node_type"; "ts_node_symbol"; "ts_node_start_byte";
    "ts_node_end_byte"; "ts_node_start_point"; "ts_node_end_point";
    "ts_node_child_count"; "ts_node_named_child_count";
    "ts_node_child"; "ts_node_named_child";
    "ts_node_child_by_field_name"; "ts_node_parent";
    "ts_node_is_named"; "ts_node_is_missing"; "ts_node_is_error";
    "ts_node_has_error"; "ts_node_eq";
    "ts_tree_cursor_new"; "ts_tree_cursor_delete";
    "ts_tree_cursor_current_node"; "ts_tree_cursor_goto_first_child";
    "ts_tree_cursor_goto_next_sibling"; "ts_tree_cursor_goto_parent";
    "ts_query_new"; "ts_query_delete"; "ts_query_cursor_new";
    "ts_query_cursor_exec"; "ts_query_cursor_next_match";
    "ts_language_symbol_count"; "ts_language_symbol_name";
    "ts_language_symbol_type"; "ts_language_field_count";
    "ts_language_field_name_for_id";
    "ts_language_state_count"; "ts_language_version";
    "ts_language_abi_version" ]

(* Table-extraction contract: what the integrator extracts
   from each grammar crate, in order, and the invariant each
   table must satisfy before lowering may trust it. *)
type ts_table_extraction = {
  ts_table : string;
  ts_source : string;
  ts_invariant : string;
}

let ts_table_extractions =
  [ { ts_table = "symbol table (named + anonymous)";
      ts_source = "ts_language_symbol_count/name/type";
      ts_invariant =
        "every allowlisted kind resolves to a named symbol; \
         punctuation tokens resolve to anonymous symbols" };
    { ts_table = "field table";
      ts_source = "ts_language_field_count/name_for_id";
      ts_invariant =
        "command name:/argument: fields exist for bash query use" };
    { ts_table = "node-types metadata";
      ts_source = "grammar node-types.json";
      ts_invariant =
        "named children shapes match lowering walk assumptions" };
    { ts_table = "parse table + lex modes";
      ts_source = "generated parser.c (static)";
      ts_invariant =
        "never hand-edited; regenerated only from grammar.js" };
    { ts_table = "external scanner";
      ts_source = "scanner.c create/destroy/scan/serialize";
      ts_invariant =
        "state serialize/deserialize round-trips; no globals" };
    { ts_table = "ABI version";
      ts_source = "ts_language_abi_version";
      ts_invariant =
        "within ts core supported range or load fails closed" } ]

(* Parser lifecycle per lowering call: fresh Parser, set
   language (bash: expect "load bash grammar" panic -- build
   defect; PowerShell: Err "load grammar: {error}"), parse
   bytes with no old tree (no incremental reparse), root
   has_error -> reject whole script, walk with explicit stack
   (model-controlled nesting stays off the call stack),
   source slices from byte ranges UTF-8 checked. *)
let ts_bash_load_panic = "load bash grammar"
let ts_ps_load_error err = Printf.sprintf "load grammar: %s" err

let ts_parser_lifecycle =
  [ "fresh parser per lowering call"; "set_language once";
    "parse(source, None) -- no incremental tree";
    "root.has_error rejects whole script";
    "explicit-stack CST walk, no recursion on nesting";
    "byte-range source slices, UTF-8 checked" ]

(* PowerShell lowering reject catalog (powershell_tree_sitter
   .rs), in check order. Unicode syntax aliases (curly
   quotes, en/em dashes) reject before parsing; --flag=value
   equals are masked to a space in bare tokens only (one-byte
   replacement keeps CST ranges valid); #requires comments
   reject (evaluated before the body); first unrecognized
   named kind rejects with its name; zero command nodes,
   uncovered source, using declarations, empty words reject.
   Allowed named kinds are the Codex_shell_lowering list. *)
let ts_ps_unicode_aliases =
  [ "\xe2\x80\x98"; "\xe2\x80\x99"; "\xe2\x80\x9c"; "\xe2\x80\x9d";
    "\xe2\x80\x93"; "\xe2\x80\x94"; "\xe2\x80\x95" ]

let ts_ps_reject_catalog =
  [ "PowerShell Unicode syntax alias"; "load grammar: {error}";
    "masked command source is not UTF-8";
    "tree-sitter returned no tree";
    "tree contains ERROR or missing nodes";
    "requires directives can execute before command lowering";
    "unrecognized named node: {kind}"; "no literal command nodes";
    "command source is not UTF-8";
    "source outside literal command nodes";
    "using declarations require the PowerShell AST oracle";
    "empty lowered command or word";
    "adjacent/concatenated command elements"; "empty word";
    "command lowered to no words";
    "unterminated single-quoted string";
    "expandable string contains variable syntax";
    "PowerShell-version-dependent escape";
    "PowerShell Unicode escape";
    "unterminated double-quoted string";
    "dynamic or structural bare character: {ch:?}";
    "empty bare word"; "attached PowerShell parameter value";
    "non-canonical numeric-leading bare word" ]

let ts_ps_allowed_kinds = S.powershell_allowed_named_kinds
let ts_bash_allowed_kinds = S.bash_allowed_named_kinds

(* inline_double_dash_parameter_equals: token = maximal run
   between separators (whitespace or |&;#><(){}); mask the
   first '=' iff token starts --, contains no rejected bare
   character/backtick/#, equals index > 2 and not last. *)
let ts_ps_inline_equals script =
  let is_sep c =
    c = ' ' || c = '\t' || c = '\n' || c = '\r'
    || String.contains "|&;#><(){}" c
  in
  let rejected c =
    is_sep c || c = '`' || c = '#'
    || String.contains "$\"'()[]{}<>|&;*?~" c
  in
  let equals = ref [] in
  let start = ref 0 in
  let push_token stop =
    let token = String.sub script !start (stop - !start) in
    if
      String.length token > 2
      && String.sub token 0 2 = "--"
      && not (String.exists rejected token)
    then
      match String.index_opt token '=' with
      | Some rel when rel > 2 && rel + 1 < String.length token ->
          equals := (!start + rel) :: !equals
      | _ -> ()
  in
  String.iteri
    (fun i c ->
      if is_sep c then begin
        push_token i;
        start := i + 1
      end)
    script;
  push_token (String.length script);
  List.rev !equals

let ts_ps_mask_equals script =
  let bytes = Bytes.of_string script in
  List.iter (fun i -> Bytes.set bytes i ' ') (ts_ps_inline_equals script);
  Bytes.to_string bytes

(* Bash lowering consumption (bash.rs): try_parse_shell ->
   Option<Tree>; word-only sequence walk rejects any named
   kind outside ALLOWED_KINDS, non-literal word/number,
   punctuation outside ALLOWED_PUNCT_TOKENS (non-whitespace);
   extract_bash_command accepts -lc|-c with a known shell
   program name only. apply-patch invocation.rs is the query
   consumer: Query over (command name: (command_name (word))
   @apply_name) with #eq?/#any-of? predicates for cd /
   apply_patch|applypatch and heredoc_body capture; query
   compile failure is a build defect, matches stream via
   QueryCursor. *)
let ts_bash_facts =
  [ "try_parse_shell returns Option<Tree>, None rejects";
    "word/number must be literal (no expansion/escapes)";
    "punctuation outside allowlist rejects unless whitespace";
    "extract_bash_command: -lc|-c + known shell only" ]

let ts_apply_patch_query_captures =
  [ "@apply_name"; "@apply"; "@cd_name"; "@cd_path"; "@heredoc";
    "@statement" ]

(* ================================================================= *)
(* 7. Host error wording catalog                                     *)
(*    Byte-exact templates gathered this round; platform              *)
(*    byte-verify remains post-hard-rule.                            *)
(* ================================================================= *)

type host_wording = { wording_site : string; wording_template : string }

let host_error_wording_catalog =
  [ { wording_site = "seatbelt writable root symlink";
      wording_template =
        "writable root {root} contains symlink component {symlink}; \
         symlinked writable roots are not supported. ..." };
    { wording_site = "seatbelt alias normalize";
      wording_template =
        "failed to normalize top-level alias for path {path}: {err}" };
    { wording_site = "seatbelt writable root inspect";
      wording_template =
        "failed to inspect Seatbelt writable root {path}: {err}" };
    { wording_site = "seatbelt socket allowlist";
      wording_template =
        "ignoring network.allow_unix_sockets entry because it could not \
         be normalized: {socket_path}" };
    { wording_site = "credential files";
      wording_template = "credential file protection requires a Seatbelt command" };
    { wording_site = "setup failure display";
      wording_template = "{setup_error_code}: {message}" };
    { wording_site = "setup mutex timeout";
      wording_template =
        "timed out waiting for sandbox setup mutex after {timeout_ms} ms" };
    { wording_site = "dpapi";
      wording_template = "CryptProtectData failed: {err}" };
    { wording_site = "deny-read root";
      wording_template =
        "refusing to apply a deny-read ACE to filesystem root {root}" };
    { wording_site = "wfp ensure_success";
      wording_template = "{operation} failed: 0x{result:08X}" };
    { wording_site = "wfp setup log";
      wording_template = "WFP setup failed for {offline_username}: {error}" };
    { wording_site = "framed io";
      wording_template = "frame too large: {len}" };
    { wording_site = "no-reparse";
      wording_template = "path contains a reparse point" };
    { wording_site = "runtime ownership";
      wording_template =
        "registered sandbox resources belong to a different owner or package" };
    { wording_site = "runner pipe";
      wording_template = "runner pipe closed before spawn_ready" };
    { wording_site = "provisioning verify";
      wording_template =
        "the provisioning pipe server does not match the running service" };
    { wording_site = "mxc managed network";
      wording_template = "MXC managed networking requires dedicated proxy ports" };
    { wording_site = "mxc wait";
      wording_template = "waiting for the MXC command" };
    { wording_site = "mxc launcher";
      wording_template = "MXC launcher: {error:#}" };
    { wording_site = "mxc off-windows";
      wording_template = "MXC sandbox execution requires Windows" };
    { wording_site = "tree-sitter powershell";
      wording_template = "unrecognized named node: {kind}" };
    { wording_site = "arg0 aliases";
      wording_template =
        "WARNING: proceeding, even though we could not create PATH \
         aliases: {err}" };
    { wording_site = "core apply-patch arg";
      wording_template =
        "Error: {CODEX_CORE_APPLY_PATCH_ARG1} requires a UTF-8 PATCH \
         argument." } ]

(* ================================================================= *)
(* 8. bin/main section-1 sandbox-side deepening (registration)       *)
(*    arg0/src/lib.rs arg0_dispatch exact order. bin/main is NOT     *)
(*    edited by this track; this is the registration contract.       *)
(* ================================================================= *)

(* Exact dispatch order:
   1. Scrub OSC7577_TOKEN + PROGRAM_RESUME_TOKEN from env
      (Linux: linux_startup_env::scrub_value first) before
      helpers/threads; interactive CLI already copied its
      private token.
   2. Linux: init_spawn_helper(args_os).
   3. Linux inner-exe-fd: argv0 parent == /proc/self/fd and
      --inner-exe-fd=<basename> among args before -- ->
      linux_sandbox::run_main (never returns).
   4. argv0 basename codex-linux-sandbox -> run_main;
      apply_patch|applypatch -> apply_patch::main.
   5. argv1 --__codex-windows-mxc -> run_windows_mxc_main
      (all platforms compiled; off-windows exits 1).
   6. argv1 exec-helper (unix only) -> run_arg0_exec_helper_main.
   7. argv1 fs-helper -> run_fs_helper_main.
   8. argv1 windows-sandbox wrapper (windows only) ->
      run_windows_sandbox_wrapper_main.
   9. argv1 core apply-patch + PATCH arg: current-thread
      tokio runtime, apply_patch with LOCAL_FS, no sandbox;
      missing/non-UTF8 PATCH -> eprintln + exit 1; cwd or
      runtime failure -> exit 1 silently.
   10. load_dotenv (CODEX_-filtered).
   11. PATH aliases: package path dir first, alias failure
       warns and proceeds with package path only; updated
       PATH set_var while still single-threaded.
   12. Return Arg0PathEntryGuard (lock file + temp dir +
       paths: codex_self_exe, codex_linux_sandbox_exe,
       main_execve_wrapper_exe always None/retired); guard
       drop closes lock before removing dir (NFS .nfs* ).
   arg0_dispatch_or_else wraps main_fn with the guard held
   across the async main; cli main strips the credential
   before helpers/threads start. *)
let arg0_resume_token_env = "OSC7577_TOKEN"
let arg0_legacy_resume_token_env = "PROGRAM_RESUME_TOKEN"
let arg0_apply_patch_names = [ "apply_patch"; "applypatch" ]
let arg0_lock_filename = ".lock"

let arg0_dispatch_order =
  [ "scrub OSC7577_TOKEN + PROGRAM_RESUME_TOKEN";
    "linux init_spawn_helper";
    "linux inner-exe-fd arm (/proc/self/fd + --inner-exe-fd=)";
    "argv0 codex-linux-sandbox arm";
    "argv0 apply_patch|applypatch arm";
    "argv1 --__codex-windows-mxc arm";
    "argv1 arg0-exec-helper arm (unix)";
    "argv1 fs-helper arm";
    "argv1 windows-sandbox wrapper arm (windows)";
    "argv1 core apply-patch arm (+PATCH)";
    "load_dotenv (CODEX_-filtered)";
    "PATH package dir + aliases (warn-and-proceed)";
    "return Arg0PathEntryGuard" ]

type arg0_probe = {
  probe_platform : host_platform;
  probe_argv0_parent_is_proc_fd : bool;
  probe_inner_exe_fd_marker : bool;
  probe_argv0_basename : string;
  probe_argv1 : string;
}

(* Precedence decision: argv0 arms beat argv1 arms; MXC beats
   exec-helper/fs-helper/wrapper/apply-patch; platform-gated
   arms simply do not match off-platform and fall through. *)
let arg0_dispatch_decision probe =
  if
    probe.probe_platform = Host_linux
    && probe.probe_argv0_parent_is_proc_fd
    && probe.probe_inner_exe_fd_marker
  then L.Arm_inner_exe_fd
  else if probe.probe_argv0_basename = "codex-linux-sandbox" then
    L.Arm_linux_sandbox
  else if List.mem probe.probe_argv0_basename arg0_apply_patch_names then
    L.Arm_apply_patch_arg0
  else if probe.probe_argv1 = mxc_arg1 then L.Arm_windows_mxc
  else if
    probe.probe_platform <> Host_windows
    && probe.probe_argv1 = "--codex-run-as-arg0-exec-helper"
  then L.Arm_arg0_exec_helper
  else if probe.probe_argv1 = "--codex-run-as-fs-helper" then
    L.Arm_fs_helper
  else if
    probe.probe_platform = Host_windows
    && probe.probe_argv1 = "--run-as-windows-sandbox"
  then L.Arm_windows_sandbox_wrapper
  else if probe.probe_argv1 = "--codex-run-as-apply-patch" then
    L.Arm_core_apply_patch
  else L.Arm_regular_cli

let arg0_alias_failure_warning err =
  Printf.sprintf
    "WARNING: proceeding, even though we could not create PATH aliases: %s"
    err

let arg0_core_apply_patch_missing_error =
  "Error: --codex-run-as-apply-patch requires a UTF-8 PATCH argument."

let arg0_guard_facts =
  [ "guard fields drop lock before temp dir (NFS .nfs* avoidance)";
    "main_execve_wrapper_exe always None (retired, retained for clients)";
    "codex_self_exe preferred over current_exe for child re-execs";
    "guard held across async main via arg0_dispatch_or_else";
    "PATH set_var only while single-threaded, before runtime" ]

(* Per-upstream-module tick list for this round. *)
type module_tick = {
  tick_upstream : string;
  tick_status : string;
  tick_where : string;
}

let round10_ticks =
  [ { tick_upstream = "sandboxing/src/seatbelt.rs (full body)";
      tick_status = "semantics-only (OCCX-057)";
      tick_where = "section 1 policy builders + argv assembly" };
    { tick_upstream =
        "sandboxing/src/seatbelt_{daemon,scratch,credential_files}.rs";
      tick_status = "semantics-only (OCCX-057)";
      tick_where = "section 1 daemon/scratch/credential decisions" };
    { tick_upstream =
        "windows-sandbox-rs/src/{setup_error,setup_mutex,identity,\
         hide_users,dpapi,cap,allow,deny_read_*,workspace_acl}.rs";
      tick_status = "semantics-only (OCCX-058)";
      tick_where = "section 2 setup helper bodies" };
    { tick_upstream =
        "windows-sandbox-rs/src/{wfp,wfp/*,wfp_setup,conpty,process,\
         proc_thread_attr,env,environment_transport,framed_io,\
         stdio_bridge,file_write,no_reparse_dir,path_normalization,\
         helper_materialization}.rs";
      tick_status = "semantics-only (OCCX-058)";
      tick_where = "section 3 ACL/token/desktop execution deepening" };
    { tick_upstream =
        "windows-sandbox-rs/src/{runtime_ownership,installation_record,\
         package_identity,app_package,service_identity,\
         service_diagnostics,logging,winutil,cmd_script,sandbox_utils,\
         ssh_config_dependencies,uninstall_windows,\
         resolved_permissions}.rs";
      tick_status = "semantics-only (OCCX-058)";
      tick_where = "section 3 ownership/logging/winutil bodies" };
    { tick_upstream =
        "windows-sandbox-rs/src/elevated/{ipc_framed,runner_pipe,\
         runner_client,runner_metrics}.rs + provisioning_*";
      tick_status = "semantics-only (OCCX-058)";
      tick_where = "section 4 runner IPC + provisioning protocol" };
    { tick_upstream = "mxc-sandbox/src/{lib,native}.rs + mxc-sdk pin";
      tick_status = "semantics-only (OCCX-058)";
      tick_where = "section 5 SDK launch/exit-code bodies" };
    { tick_upstream =
        "shell-command tree-sitter binding + table extraction";
      tick_status = "semantics-only";
      tick_where = "section 6 C ABI + extraction contract" };
    { tick_upstream = "host error wording catalog";
      tick_status = "registered";
      tick_where = "section 7 templates" };
    { tick_upstream = "arg0/src/lib.rs arg0_dispatch (sandbox side)";
      tick_status = "registered (integrator)";
      tick_where = "section 8 order + precedence decision" } ]

(* Remaining long tail after this round (registered, not
   transcribed as live execution): real platform execution
   of every arm (sandbox-exec spawn on macOS OCCX-057;
   setup helper/ACL/token/desktop/WFP/MXC SDK calls on
   Windows OCCX-058), bin/main wiring of the section-1
   registrations, tree-sitter C grammar binding + actual
   table extraction from parser.c, and byte-verify of host
   error wording against real platform APIs post-hard-rule. *)
let round10_longtail =
  [ "macOS seatbelt live spawn (OCCX-057)";
    "Windows setup/ACL/token/desktop/WFP/MXC live execution (OCCX-058)";
    "bin/main section-1 wiring (integrator)";
    "tree-sitter C grammar binding + table extraction from parser.c";
    "host error wording byte-verify on platform post-hard-rule" ]
