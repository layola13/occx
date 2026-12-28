(* Seatbelt profile boundary semantics, completeness
   deepening round 71 (sandbox line).

   Upstream: sandboxing/src/seatbelt.rs (+ seatbelt_daemon.rs,
   seatbelt_scratch.rs, seatbelt_credential_files.rs) at
   52baeae -- normalize_path_for_sandbox, proxy_policy_inputs,
   unix_socket_policy, build_seatbelt_network_policy,
   nested_symlink_component, normalize_writable_root_for_sandbox,
   write_exclusions, build_seatbelt_access_policy,
   seatbelt_protected_metadata_name_regex,
   build_seatbelt_unreadable_glob_policy, seatbelt_regex_for_glob,
   daemon protection_policy, scratch paths/read_roots, and
   create_seatbelt_command_args_with_profile assembly.  Earlier
   rounds transcribed the seatbelt surface (round 46 seatbelt +
   execpolicy-rules); this round re-embodies the profile
   boundary algebra under upstream names, cross-checking all
   three production copies (Codex_seatbelt_windows assembly,
   Codex_seatbelt_terminal_semantics, Codex_platform_exec) on
   shared scenarios.  No sandbox-exec is spawned; macOS-only
   execution stays registered, platform_verified = false.

   52 bodies: socket/proxy/normalize 12 (relative socket
   dropped with warning, nonexistent absolute kept logical,
   canonical wins, extra sockets appended, allow-all disjoint,
   no managed context, empty restricted policy, allow-all
   rules, restricted sort/dedup parameters, platform-exec
   allowlist warnings, proxy inputs copied, warning wording),
   network policy 8 (disabled empty, enabled full with TLS,
   enforced restricted without TLS, proxy ports, local
   binding block, disabled with sockets, proxy config without
   ports, platform-exec cross-check), writable root 8 (nested
   symlink rejected, top-level alias allowed, depth measured
   from root, top alias unflagged, missing root subpath, file
   root literal, inspect error wording, write exclusions
   order), access policy 8 (readable parameters, write anchor
   deny, excluded literal+subpath, metadata regex, metadata
   regex at root, metadata regex escaping, empty roots,
   literal vs subpath filter), glob policy 8 (star, doublestar
   slash, question, character class, unclosed class, brace
   alternation and partial close, subtree tail vs exact,
   global literal basename vs scoped ancestors), assembly 8
   (daemon protection shape, daemon quote escaping, full-write
   assembly, missing daemon directory refused, restricted
   assembly section order, inherited-terminal TIOCSTI last,
   scratch paths and read roots, credential command gate).

   Production fail-open deviations fixed this round:
   (1) Codex_platform_exec.seatbelt_nested_symlink_component
   measured symlink depth from the leaf, so a symlink at /a/b
   under writable root /a/b/c was missed while the top-level
   alias /a was flagged; depth is now the ancestor's own
   component count, as upstream parent().and_then(parent).
   (2) Codex_platform_exec.seatbelt_daemon_protection_policy
   interpolated the directory into SBPL quotes unescaped, so
   a quote or backslash in the path broke out of the string
   literal; it now JSON-quotes like serde_json::to_string.
   (3) Codex_seatbelt_windows assembly silently omitted the
   daemon protection section when no directory was supplied;
   upstream always resolves the directory or propagates the
   error, so a missing directory is now a preparation error
   (full-disk-write profiles still skip it, as upstream).
   (4) strip_prefix_path in both seatbelt copies sliced by
   string length, so /a//b under /a stripped to "/b" and
   /a/b under /a/ stripped to ""; nested-grant exclusions and
   metadata names rebased onto those spellings never matched
   the real paths.  Stripping is component-wise now, and
   Codex_seatbelt_terminal_semantics.starts_with is
   component-wise too (/a/b starts with /a/).
   (5) ancestors_of kept the trailing-slash leaf spelling, so
   lstat on /a/b/ followed a leaf symlink to its target and
   the nested-symlink check saw a directory; ancestors now
   yield the trimmed leaf, and parent_of ignores trailing
   separators.  (6) join_path invented dir ^ "/" ^ name for
   absolute names; Path::join replaces dir entirely.
   (7) Protected ancestor/entry parameters sorted by raw
   string instead of BTreeSet<PathBuf> component order, and
   platform-exec unreadable-glob variants were not in
   BTreeSet order.

   Upstream allowances kept exactly, never tightened:
   top-level macOS aliases (/tmp) stay compatible, a missing
   writable root grants subpath creation, allow-all unix
   sockets grant bind/outbound without parameters, and
   full-disk write skips daemon/fcntl denies.
   platform_verified = false.  ococ overlap registered only:
   ococ has no seatbelt profile builder to reuse. *)

let platform_verified = false

let deepened_count = 52

module W = Codex_seatbelt_windows
module T = Codex_seatbelt_terminal_semantics
module P = Codex_platform_exec

type probe = { probe_name : string; probe_passed : bool }

let probe probe_name probe_passed = { probe_name; probe_passed }

let contains s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

let find_from s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    if i + m > n then -1
    else if String.sub s i m = sub then i
    else go (i + 1)
  in
  go 0

let managed ports binding allow_all allowlist : T.managed_network_context =
  { loopback_ports = ports;
    allow_local_binding = binding;
    dangerously_allow_all_unix_sockets = allow_all;
    allow_unix_sockets = allowlist }

let resolved_base : W.resolved_permissions =
  { has_full_disk_read_access = false;
    has_full_disk_write_access = false;
    include_platform_defaults = false;
    readable_roots = [];
    writable_roots = [];
    unreadable_roots = [];
    unreadable_globs = [];
    protected_entries = [];
    allows_grant = (fun _ _ -> true) }

let params_base : W.create_seatbelt_command_args_params =
  { command = [ "echo"; "hi" ];
    resolved = resolved_base;
    network_enabled = false;
    enforce_managed_network = false;
    managed_network = None;
    extra_allow_unix_sockets = [];
    daemon_socket_directory = Some "/private/tmp/codex-daemon-501";
    daemon_error = None }

let negative_probes =
  [ (* ---- socket / proxy / normalize (12) ---- *)
    probe "relative socket dropped with warning"
      (let warnings = ref [] in
       let policy =
         T.unix_domain_socket_policy_from_allowlist
           ~canonicalize:(fun _ -> None)
           ~warn:(fun message -> warnings := message :: !warnings)
           [ "relative.sock"; "/run/a.sock" ] []
       in
       policy = T.Restricted [ "/run/a.sock" ]
       && List.length !warnings = 1
       && contains (List.hd !warnings) "relative.sock");
    probe "nonexistent absolute kept logical"
      (W.normalize_path_for_sandbox "/nonexistent-occx71/./a/../b"
       = Some "/nonexistent-occx71/b"
       && W.normalize_path_for_sandbox "a/b" = None);
    probe "canonical form wins"
      (W.normalize_path_for_sandbox "/tmp"
       = Some (Unix.realpath "/tmp"));
    probe "extra sockets appended after allowlist"
      (T.unix_domain_socket_policy_from_allowlist
         ~canonicalize:(fun _ -> None) ~warn:(fun _ -> ())
         [ "/run/a.sock" ] [ "/run/extra.sock" ]
       = T.Restricted [ "/run/a.sock"; "/run/extra.sock" ]);
    probe "allow-all disjoint from allowlist"
      (let inputs =
         T.proxy_policy_inputs ~canonicalize:(fun _ -> None)
           ~warn:(fun _ -> ())
           (Some (managed [ 3128 ] false true [ "/run/a.sock" ]))
           [ "/run/extra.sock" ]
       in
       inputs.unix_domain_socket_policy = T.Allow_all
       && inputs.ports = [ 3128 ] && inputs.has_proxy_config);
    probe "no managed context restricted extra only"
      (let inputs =
         T.proxy_policy_inputs ~canonicalize:(fun _ -> None)
           ~warn:(fun _ -> ()) None [ "/run/extra.sock" ]
       in
       inputs.ports = [] && not inputs.has_proxy_config
       && not inputs.allow_local_binding
       && inputs.unix_domain_socket_policy
          = T.Restricted [ "/run/extra.sock" ]);
    probe "empty restricted socket policy empty"
      ((T.unix_socket_policy (T.Restricted [])).rules = ""
       && (W.unix_socket_policy (W.Restricted [])).rules = "");
    probe "allow-all socket rules"
      (let policy = W.unix_socket_policy W.Allow_all in
       contains policy.rules "(allow system-socket (socket-domain AF_UNIX))"
       && contains policy.rules "(allow network-bind (local unix-socket))"
       && contains policy.rules
            "(allow network-outbound (remote unix-socket))"
       && policy.path_parameters = []);
    probe "restricted sockets sorted dedup parameters"
      (let policy =
         W.unix_socket_policy
           (W.Restricted [ "/run/b.sock"; "/run/a.sock"; "/run/a.sock" ])
       in
       List.map
         (fun (param : W.seatbelt_path_parameter) ->
           (param.name, param.path))
         policy.path_parameters
       = [ ("UNIX_SOCKET_PATH_0", "/run/a.sock");
           ("UNIX_SOCKET_PATH_1", "/run/b.sock") ]
       && contains policy.rules
            "(subpath (param \"UNIX_SOCKET_PATH_0\"))");
    probe "platform-exec allowlist warnings and extra"
      (let policy, warnings =
         P.unix_socket_policy_of_allowlist
           ~configured:
             [ ("relative.sock", None); ("/run/a.sock", None) ]
           ~extra_allowed:[ "/run/extra.sock" ]
       in
       policy
       = P.Unix_restricted [ "/run/a.sock"; "/run/extra.sock" ]
       && List.length warnings = 1);
    probe "proxy inputs copied"
      (let inputs =
         W.proxy_policy_inputs
           (Some
              { W.loopback_ports = [ 8080; 3128 ];
                allow_local_binding = true;
                dangerously_allow_all_unix_sockets = false;
                allow_unix_sockets = [ "/nonexistent-occx71/s.sock" ] })
           []
       in
       inputs.ports = [ 8080; 3128 ] && inputs.allow_local_binding
       && inputs.has_proxy_config
       && inputs.unix_domain_socket_policy
          = W.Restricted [ "/nonexistent-occx71/s.sock" ]);
    probe "unnormalizable warning wording"
      (P.seatbelt_unnormalizable_socket_warning "rel.sock"
       = "ignoring network.allow_unix_sockets entry because it could \
          not be normalized: rel.sock");
    (* ---- network policy (8) ---- *)
    probe "network disabled empty"
      (let policy =
         W.build_seatbelt_network_policy ~network_enabled:false
           ~enforce_managed_network:false
           { W.ports = [];
             has_proxy_config = false;
             allow_local_binding = false;
             unix_domain_socket_policy = W.Restricted [] }
       in
       policy.rules = "" && policy.path_parameters = []);
    probe "network enabled full with tls"
      (let policy =
         W.build_seatbelt_network_policy ~network_enabled:true
           ~enforce_managed_network:false
           { W.ports = [];
             has_proxy_config = false;
             allow_local_binding = false;
             unix_domain_socket_policy = W.Restricted [] }
       in
       contains policy.rules "(allow network-outbound)\n(allow network-inbound)"
       && contains policy.rules "TrustEvaluationAgent");
    probe "enforced restricted without tls"
      (let policy =
         T.build_seatbelt_network_policy ~network_enabled:false
           ~enforce_managed_network:true T.proxy_policy_inputs_default
       in
       policy.rules <> ""
       && not (contains policy.rules "TrustEvaluationAgent")
       && not (contains policy.rules "(allow network-inbound)"));
    probe "proxy ports outbound with tls"
      (let policy =
         T.build_seatbelt_network_policy ~network_enabled:true
           ~enforce_managed_network:true
           { T.proxy_policy_inputs_default with ports = [ 3128 ] }
       in
       contains policy.rules
         "(allow network-outbound (remote ip \"localhost:3128\"))"
       && contains policy.rules "TrustEvaluationAgent"
       && not (contains policy.rules "(allow network-inbound)"));
    probe "local binding block"
      (let policy =
         W.build_seatbelt_network_policy ~network_enabled:false
           ~enforce_managed_network:true
           { W.ports = [];
             has_proxy_config = true;
             allow_local_binding = true;
             unix_domain_socket_policy = W.Restricted [] }
       in
       contains policy.rules "(allow network-bind (local ip \"*:*\"))"
       && contains policy.rules
            "(allow network-inbound (local ip \"localhost:*\"))"
       && contains policy.rules "TrustEvaluationAgent");
    probe "disabled with sockets restricted"
      (let policy =
         W.build_seatbelt_network_policy ~network_enabled:false
           ~enforce_managed_network:false
           { W.ports = [];
             has_proxy_config = false;
             allow_local_binding = false;
             unix_domain_socket_policy =
               W.Restricted [ "/run/a.sock" ] }
       in
       contains policy.rules "UNIX_SOCKET_PATH_0"
       && not (contains policy.rules "(allow network-outbound)\n")
       && not (contains policy.rules "TrustEvaluationAgent"));
    probe "proxy config without ports restricted"
      (let policy =
         W.build_seatbelt_network_policy ~network_enabled:true
           ~enforce_managed_network:false
           { W.ports = [];
             has_proxy_config = true;
             allow_local_binding = false;
             unix_domain_socket_policy = W.Restricted [] }
       in
       not (contains policy.rules "(allow network-outbound)\n")
       && not (contains policy.rules "TrustEvaluationAgent"));
    probe "platform-exec network cross-check"
      (let proxy : P.proxy_policy_inputs =
         { proxy_ports = [ 3128 ];
           proxy_has_config = true;
           proxy_allow_local_binding = false;
           proxy_unix_sockets = P.Unix_restricted [] }
       in
       let policy =
         P.seatbelt_network_policy ~network_enabled:true
           ~enforce_managed_network:false ~proxy
           ~network_sbpl:"; network sbpl marker\n"
       in
       contains policy.policy_rules "localhost:3128"
       && contains policy.policy_rules "; network sbpl marker"
       && contains policy.policy_rules "TrustEvaluationAgent");
    (* ---- writable root (8) ---- *)
    probe "nested symlink rejected"
      (T.nested_symlink_component
         ~is_symlink:(fun path -> path = "/a/b") "/a/b/c"
       = Some "/a/b");
    probe "top-level alias allowed"
      (T.nested_symlink_component
         ~is_symlink:(fun path -> path = "/tmp") "/tmp/x"
       = None);
    probe "nested depth measured from root"
      (P.seatbelt_nested_symlink_component
         [ ("/a/b/c", false); ("/a/b", true); ("/a", false);
           ("/", false) ]
       = Some "/a/b");
    probe "top alias unflagged platform-exec"
      (P.seatbelt_nested_symlink_component
         [ ("/tmp/x", false); ("/tmp", true); ("/", false) ]
       = None);
    probe "missing writable root subpath"
      (T.normalize_writable_root_for_sandbox
         ~is_symlink:(fun _ -> false)
         ~canonicalize:(fun _ -> None)
         ~metadata:(fun _ -> Error ("NotFound", "no such file"))
         ~root:"/a/b" ~physical:"/a/b"
         ~allowed_symlinked_codex_home:None
       = Ok ("/a/b", T.Subpath));
    probe "file writable root literal"
      (T.normalize_writable_root_for_sandbox
         ~is_symlink:(fun _ -> false)
         ~canonicalize:(fun _ -> None)
         ~metadata:(fun _ -> Ok false)
         ~root:"/a/file" ~physical:"/a/file"
         ~allowed_symlinked_codex_home:None
       = Ok ("/a/file", T.Literal));
    probe "inspect writable root error wording"
      (match
         T.normalize_writable_root_for_sandbox
           ~is_symlink:(fun _ -> false)
           ~canonicalize:(fun _ -> None)
           ~metadata:(fun _ -> Error ("PermissionDenied", "denied"))
           ~root:"/a/b" ~physical:"/a/b"
           ~allowed_symlinked_codex_home:None
       with
       | Error (T.File_system message) ->
           message
           = "failed to inspect Seatbelt writable root /a/b: denied"
       | Ok _ -> false);
    probe "write exclusions logical then resolved"
      (P.seatbelt_write_exclusions
         [ ("/a/.git", Some "/real/.git"); ("/a/.codex", Some "/a/.codex");
           ("/a/.aws", None) ]
       = [ "/a/.git"; "/real/.git"; "/a/.codex"; "/a/.aws" ]);
    (* ---- access policy (8) ---- *)
    probe "readable root parameters"
      (let policy =
         W.build_seatbelt_access_policy W.Read
           [ { W.path_match = W.Subpath;
               root = "/repo";
               excluded_subpaths = [];
               protected_metadata_names = [] } ]
       in
       contains policy.rules "(allow file-read*"
       && contains policy.rules "(subpath (param \"READABLE_ROOT_0\"))"
       && List.map
            (fun (param : W.seatbelt_path_parameter) ->
              (param.name, param.path))
            policy.path_parameters
          = [ ("READABLE_ROOT_0", "/repo") ]);
    probe "write root anchor deny"
      (let policy =
         W.build_seatbelt_access_policy W.Write
           [ { W.path_match = W.Subpath;
               root = "/repo";
               excluded_subpaths = [];
               protected_metadata_names = [] } ]
       in
       contains policy.rules
         "(deny file-write-unlink (require-all (literal (param \
          \"WRITABLE_ROOT_0\")) (vnode-type DIRECTORY)))");
    probe "excluded literal and subpath"
      (let policy =
         W.build_seatbelt_access_policy W.Write
           [ { W.path_match = W.Subpath;
               root = "/repo";
               excluded_subpaths = [ "/repo/.git" ];
               protected_metadata_names = [] } ]
       in
       contains policy.rules
         "(require-not (literal (param \"WRITABLE_ROOT_0_EXCLUDED_0\")))"
       && contains policy.rules
            "(require-not (subpath (param \"WRITABLE_ROOT_0_EXCLUDED_0\")))");
    probe "protected metadata regex"
      (W.seatbelt_protected_metadata_name_regex "/repo/" ".git"
       = "^/repo/\\.git(/.*)?$");
    probe "protected metadata regex at root"
      (W.seatbelt_protected_metadata_name_regex "/" ".codex"
       = "^/\\.codex(/.*)?$");
    probe "protected metadata regex escaping"
      (P.seatbelt_protected_metadata_regex ~root:"/a+b" ~name:".git"
       = "^/a\\+b/\\.git(/.*)?$");
    probe "empty access roots empty policy"
      ((W.build_seatbelt_access_policy W.Read []).rules = ""
       && (P.seatbelt_access_policy ~kind:P.Access_read []).policy_rules
          = "");
    probe "literal vs subpath root filter"
      (let literal =
         W.build_seatbelt_access_policy W.Read
           [ { W.path_match = W.Literal;
               root = "/repo/file";
               excluded_subpaths = [];
               protected_metadata_names = [] } ]
       in
       contains literal.rules "(literal (param \"READABLE_ROOT_0\"))"
       && not (contains literal.rules "(subpath (param"));
    (* ---- glob policy (8) ---- *)
    probe "glob star stays in component"
      (W.seatbelt_regex_for_glob "/a/*.txt" W.Subtree
       = Some "^/a/[^/]*\\.txt$");
    probe "glob doublestar slash zero or more"
      (W.seatbelt_regex_for_glob "/a/**/secret" W.Subtree
       = Some "^/a/(.*/)?secret(/.*)?$");
    probe "glob question single component char"
      (W.seatbelt_regex_for_glob "/a/file?" W.Exact
       = Some "^/a/file[^/]$");
    probe "glob character class negation"
      (W.seatbelt_regex_for_glob "/a/[!x]y" W.Exact
       = Some "^/a/[^x]y$"
       && W.seatbelt_regex_for_glob "/a/[^x]y" W.Exact
          = Some "^/a/[\\^x]y$");
    probe "glob unclosed class literal"
      (match W.seatbelt_regex_for_glob "/a/[bc" W.Exact with
       | Some regex -> contains regex "\\[bc"
       | None -> false);
    probe "glob brace alternation partial close"
      (W.seatbelt_regex_for_glob "/a/{x,y}/z" W.Exact
       = Some "^/a/(x|y)/z$"
       && W.seatbelt_regex_for_glob "/repo/{private" W.Exact
          = Some "^/repo/(private)$");
    probe "glob subtree tail vs exact"
      (W.seatbelt_regex_for_glob "/a/secret" W.Subtree
       = Some "^/a/secret(/.*)?$"
       && W.seatbelt_regex_for_glob "/a/secret" W.Exact
          = Some "^/a/secret$"
       && W.seatbelt_regex_for_glob "" W.Subtree = None);
    probe "unreadable global vs scoped ancestors"
      (let global =
         T.build_seatbelt_unreadable_glob_policy
           ~canonicalize:(fun _ -> None) [ "/**/secret" ]
       in
       let scoped =
         T.build_seatbelt_unreadable_glob_policy
           ~canonicalize:(fun _ -> None) [ "/repo/*.key" ]
       in
       contains global "(deny file-read*"
       && not (contains global "file-write-unlink")
       && contains scoped "file-write-unlink"
       && contains scoped "^/repo$");
    (* ---- assembly / daemon / scratch / credential (8) ---- *)
    probe "daemon protection shape"
      (match W.daemon_protection_policy "/private/tmp/codex-daemon-501" with
       | Ok policy ->
           contains policy
             "(deny file-read* file-write* (literal \
              \"/private/tmp/codex-daemon-501\") (subpath \
              \"/private/tmp/codex-daemon-501\"))"
           && contains policy
                "(deny network-outbound (remote unix-socket (subpath \
                 \"/private/tmp/codex-daemon-501\")))"
           && contains policy
                "(deny file-write-unlink (require-all (vnode-type \
                 DIRECTORY) (literal \"/private/tmp\")))"
       | Error _ -> false);
    probe "daemon quote escaping platform-exec"
      (let policy =
         P.seatbelt_daemon_protection_policy
           ~directory:"/tmp/evil\" (allow file-write*) ;"
       in
       contains policy "\\\""
       && not (contains policy "\"/tmp/evil\" (allow"));
    probe "full-write assembly skips daemon and fcntl"
      (let params =
         { params_base with
           resolved =
             { resolved_base with
               has_full_disk_read_access = true;
               has_full_disk_write_access = true };
           daemon_socket_directory = None }
       in
       match
         W.create_seatbelt_command_args_with_profile params W.Process
           None
       with
       | Ok args ->
           List.hd args = "-p"
           && contains (List.nth args 1)
                "(allow file-write* (regex #\"^/\"))"
           && not (contains (List.nth args 1) "system-fcntl")
           && not (contains (List.nth args 1) "codex-daemon")
           && List.rev args |> List.hd = "hi"
       | Error _ -> false);
    probe "missing daemon directory refused"
      (let params = { params_base with daemon_socket_directory = None } in
       match
         W.create_seatbelt_command_args_with_profile params W.Process
           None
       with
       | Error (W.File_system _) -> true
       | Ok _ -> false);
    probe "restricted assembly section order"
      (let params =
         { params_base with
           resolved =
             { resolved_base with
               readable_roots = [ "/nonexistent-occx71" ] } }
       in
       match
         W.create_seatbelt_command_args_with_profile params W.Process
           None
       with
       | Ok args ->
           let policy = List.nth args 1 in
           let daemon = find_from policy "codex-daemon-501" in
           let mach = find_from policy "xpc-service-name-prefix" in
           let fcntl = find_from policy "system-fcntl" in
           daemon >= 0 && mach > daemon && fcntl > mach
           && contains policy "; allow read-only file operations"
           && List.mem "-DREADABLE_ROOT_0=/nonexistent-occx71" args
       | Error _ -> false);
    probe "inherited terminal tiocsti last"
      (match
         W.create_seatbelt_command_args_with_profile params_base
           W.Process_with_inherited_terminal None
       with
       | Ok args ->
           let policy = List.nth args 1 in
           contains policy "(deny file-ioctl (ioctl-command 2147767410))"
           && find_from policy "(deny file-ioctl"
              > find_from policy "system-fcntl"
       | Error _ -> false);
    probe "scratch paths and read roots"
      (W.scratch_paths () = Ok [ "/private/tmp"; "/private/var/tmp" ]
       && (let roots =
             W.scratch_read_roots [ "/private/tmp" ] [ "/private/tmp/x" ]
           in
           match roots with
           | [ root ] ->
               root.W.root = "/private/tmp"
               && root.excluded_subpaths = [ "/private/tmp/x" ]
               && root.path_match = W.Subpath
           | _ -> false));
    probe "credential command gate"
      (W.protect_credential_files [ "/bin/sh"; "-c"; "true" ] []
       = Ok [ "/bin/sh"; "-c"; "true" ]
       && W.protect_credential_files [ "/bin/sh"; "-c"; "true" ]
            [ "/a/cred" ]
          = Error "credential file protection requires a Seatbelt command"
       && W.protect_credential_files
            [ "/usr/bin/sandbox-exec"; "-p"; "policy" ] [ "/a/cred" ]
          = Error "invalid Seatbelt command") ]

let negative_probes_pass =
  List.length negative_probes = deepened_count
  && List.for_all (fun p -> p.probe_passed) negative_probes
