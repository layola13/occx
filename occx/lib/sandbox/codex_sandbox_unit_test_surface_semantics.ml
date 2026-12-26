(* Sandbox unit-test surface expansion, round 87 (sandbox line).

   Upstream: linux-sandbox, sandboxing and execpolicy test
   assertion surfaces at 52baeae, semantic 1:1 only; no upstream
   test code is copied.  The earlier unit scan registered a
   selected subset of 207 cases; this round registers the full
   per-crate denominators and pins the previously unregistered
   execpolicy/tests/basic.rs cluster (31 cases) against the
   production Codex_execpolicy parser/evaluator, plus the three
   sandbox modes, network access, writable_roots, protected
   metadata spelling variants and the hook-trust three-state
   decision algebra.  platform_verified = false: seatbelt and
   windows-cfg cases stay platform-excluded, never claimed, and
   the linux-sandbox integration suite stays host/live-excluded
   (its semantics are exercised by the bwrap interception
   probes, not by transcribing the suite).  No cross-track sum
   is formed; denominators are per crate.

   Census (#[test] / #[tokio::test] count at 52baeae):
   - linux-sandbox: denominator 303 = src unit 194 + tests/suite
     109 (host/live exclusion).  Previously selected 110
     (bwrap 46, linux_run_main 35, seccomp 9, launcher 7,
     bundled 8, fd_mount 5).  Residual unselected 193, of which
     109 suite exclusion and 84 src-unit residual (daemon_mounts
     30, bwrap_wslg 10, proxy_routing 10, seccomp extra 9,
     proxy_lifecycle 8, linux_run_main extra 4, managed_tcp 4,
     wslg 3, bwrap extra 2, credential_file_env 1, exec_util 1,
     helper_mounts 1, tcp_net_setup 1).
   - sandboxing: denominator 165.  Previously selected 90
     (manager 25, policy_transforms 34, bwrap 17, violation 9,
     linux 5).  Residual unselected 75, of which 66 platform
     exclusion (seatbelt cluster 65, windows 1) and 9 residual
     (sandbox_integrity contents 5, terminal_queries 2, launch
     1, manager extra 1).
   - execpolicy: denominator 38.  Previously selected 7
     (amend 6, sandbox_migration 1); this round pins basic.rs
     31, leaving residual 0 for this crate.

   Hook trust: the hook engine wiring lives outside this
   library, so only the decision algebra is pinned here --
   untrusted hooks never execute and the skip is visible,
   observation hooks skipped only with a visible notice,
   constraint hooks skipped are recorded as a fail-open
   residual while following upstream behaviour, and a changed
   hash is untrusted (new code never runs under old trust).
   The marker-file three-state wiring probe remains a
   registered residual for the hook-owning line; it is not
   claimed here.  ococ overlap registered only: ococ has no
   execpolicy evaluator or permission-profile algebra to reuse. *)

let platform_verified = false

module E = Codex_execpolicy
module P = Codex_sandbox_policy

(* ---- census registry ---- *)

type crate_census = {
  crate_name : string;
  denominator : int;
  previously_selected : int;
  newly_pinned : int;
  platform_excluded : int;
  host_live_excluded : int;
}

let census =
  [ { crate_name = "linux-sandbox"; denominator = 303;
      previously_selected = 110; newly_pinned = 0;
      platform_excluded = 0; host_live_excluded = 109 };
    { crate_name = "sandboxing"; denominator = 165;
      previously_selected = 90; newly_pinned = 0;
      platform_excluded = 66; host_live_excluded = 0 };
    { crate_name = "execpolicy"; denominator = 38;
      previously_selected = 7; newly_pinned = 31;
      platform_excluded = 0; host_live_excluded = 0 } ]

let residual c =
  c.denominator - c.previously_selected - c.newly_pinned
  - c.platform_excluded - c.host_live_excluded

(* ---- hook-trust three-state decision algebra ---- *)

type hook_kind = Observation | Constraint

type hook_trust =
  | Trusted of string (* hash recorded at trust time *)
  | Untrusted
  | Unknown

type hook_decision =
  | Execute
  | Skip_visible_notice
  | Skip_fail_open_residual

(* A changed hash is untrusted: new code never runs under the
   old trust record. *)
let effective_trust ~recorded ~current_hash =
  match recorded with
  | Trusted hash -> if hash = current_hash then Trusted hash else Untrusted
  | (Untrusted | Unknown) as t -> t

let hook_decision ~kind ~recorded ~current_hash =
  match effective_trust ~recorded ~current_hash with
  | Trusted _ -> Execute
  | Untrusted | Unknown -> (
      match kind with
      | Observation -> Skip_visible_notice
      | Constraint -> Skip_fail_open_residual)

(* ---- probes ---- *)

type probe = { probe_name : string; probe_passed : bool }

let probe probe_name probe_passed = { probe_name; probe_passed }

let contains hay needle =
  let n = String.length needle and m = String.length hay in
  let rec go i = i + n <= m && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let parse src = E.parse_policy ~policy_identifier:"test.rules" src

let decision_of src cmd =
  match parse src with
  | Error _ -> None
  | Ok policy ->
      Some
        (E.check policy cmd ~heuristics_fallback:(fun _ -> E.Prompt))
          .E.decision

let decision_resolved src cmd =
  match parse src with
  | Error _ -> None
  | Ok policy ->
      Some
        (E.check_with_options policy cmd
           ~heuristics_fallback:(fun _ -> E.Allow)
           { E.resolve_host_executables = true })
          .E.decision

let parse_error_contains src needle =
  match parse src with
  | Ok _ -> false
  | Error e -> contains (E.error_to_string e) needle

let matched_count src cmd =
  match parse src with
  | Error _ -> -1
  | Ok policy ->
      List.length
        (E.check policy cmd ~heuristics_fallback:(fun _ -> E.Prompt))
          .E.matched_rules

let justification_of src cmd =
  match parse src with
  | Error _ -> None
  | Ok policy -> (
      match
        (E.check policy cmd ~heuristics_fallback:(fun _ -> E.Prompt))
          .E.matched_rules
      with
      | [ E.Prefix_rule_match { justification; _ } ] -> justification
      | _ -> None)

let negative_probes =
  [ (* census arithmetic, per crate, no cross-track sum *)
    probe "census linux-sandbox residual"
      (residual (List.nth census 0) = 84);
    probe "census sandboxing residual"
      (residual (List.nth census 1) = 9);
    probe "census execpolicy residual zero"
      (residual (List.nth census 2) = 0);
    probe "census previously selected subset 207"
      (List.fold_left (fun a c -> a + c.previously_selected) 0 census
       = 207);
    (* execpolicy basic.rs cluster (31 cases, semantic) *)
    probe "basic append allow dedupes"
      (let dir =
         Filename.concat (Filename.get_temp_dir_name ())
           (Printf.sprintf "occx-unit87-%d" (Unix.getpid ()))
       in
       (try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ());
       let path = Filename.concat dir "rules/default.rules" in
       match
         ( E.blocking_append_allow_prefix_rule ~policy_path:path
             [ "python3" ],
           E.blocking_append_allow_prefix_rule ~policy_path:path
             [ "python3" ] )
       with
       | Ok (), Ok () ->
           let ic = open_in path in
           let contents = really_input_string ic (in_channel_length ic) in
           close_in ic;
           contents
           = "prefix_rule(pattern=[\"python3\"], decision=\"allow\")\n"
       | _ -> false);
    probe "basic network rules compile domains"
      (match
         parse
           "network_rule(host = \"google.com\", protocol = \"http\", \
            decision = \"allow\")\n\
            network_rule(host = \"api.github.com\", protocol = \
            \"https\", decision = \"allow\")\n\
            network_rule(host = \"blocked.example.com\", protocol = \
            \"https\", decision = \"deny\")\n\
            network_rule(host = \"prompt-only.example.com\", protocol \
            = \"https\", decision = \"prompt\")\n"
       with
       | Ok policy ->
           List.length policy.E.network_rules = 4
           && E.compiled_network_domains policy
              = ([ "google.com"; "api.github.com" ],
                 [ "blocked.example.com" ])
       | Error _ -> false);
    probe "basic network wildcard host rejected"
      (parse_error_contains
         "network_rule(host=\"*\", protocol=\"http\", \
          decision=\"allow\")"
         "wildcards are not allowed");
    probe "basic match default allow"
      (decision_of "prefix_rule(pattern = [\"git\", \"status\"])"
         [ "git"; "status" ]
       = Some E.Allow
       && matched_count "prefix_rule(pattern = [\"git\", \"status\"])"
            [ "git"; "status" ]
          = 1);
    probe "basic justification forbidden attached"
      (justification_of
         "prefix_rule(pattern = [\"rm\"], decision = \"forbidden\", \
          justification = \"destructive command\")"
         [ "rm"; "-rf"; "/some/important/folder" ]
       = Some "destructive command");
    probe "basic justification allow attached"
      (justification_of
         "prefix_rule(pattern = [\"ls\"], decision = \"allow\", \
          justification = \"safe and commonly used\")"
         [ "ls"; "-l" ]
       = Some "safe and commonly used");
    probe "basic justification empty rejected"
      (parse_error_contains
         "prefix_rule(pattern = [\"ls\"], decision = \"prompt\", \
          justification = \"   \")"
         "justification cannot be empty");
    probe "basic add prefix rule extends"
      (match E.add_prefix_rule E.empty_policy [ "ls"; "-l" ] E.Prompt with
       | Ok policy ->
           (E.check policy [ "ls"; "-l"; "/x" ]
              ~heuristics_fallback:(fun _ -> E.Allow))
             .E.decision
           = E.Prompt
       | Error _ -> false);
    probe "basic add prefix rule empty rejected"
      (E.add_prefix_rule E.empty_policy [] E.Allow
       = Error (E.Invalid_pattern "prefix cannot be empty"));
    probe "basic multiple policy files strictest"
      (match
         parse
           "prefix_rule(pattern = [\"git\"], decision = \"prompt\")\n\
            prefix_rule(pattern = [\"git\", \"commit\"], decision = \
            \"forbidden\")"
       with
       | Ok policy ->
           (E.check policy [ "git"; "status" ]
              ~heuristics_fallback:(fun _ -> E.Allow))
             .E.decision
           = E.Prompt
           && (E.check policy [ "git"; "commit"; "-m"; "hi" ]
                 ~heuristics_fallback:(fun _ -> E.Allow))
                .E.decision
              = E.Forbidden
       | Error _ -> false);
    probe "basic first token alias expands"
      (decision_of
         "prefix_rule(pattern = [[\"bash\", \"sh\"], [\"-c\", \"-l\"]])"
         [ "sh"; "-l"; "echo" ]
       = Some E.Allow
       && decision_of
            "prefix_rule(pattern = [[\"bash\", \"sh\"], [\"-c\", \"-l\"]])"
            [ "zsh"; "-c" ]
          = Some E.Prompt);
    probe "basic tail aliases not cartesian"
      (decision_of
         "prefix_rule(pattern = [\"npm\", [\"i\", \"install\"], \
          [\"--legacy-peer-deps\", \"--no-save\"]])"
         [ "npm"; "install"; "--no-save"; "leftpad" ]
       = Some E.Allow
       && decision_of
            "prefix_rule(pattern = [\"npm\", [\"i\", \"install\"], \
             [\"--legacy-peer-deps\", \"--no-save\"]])"
            [ "npm"; "remove"; "--no-save" ]
          = Some E.Prompt);
    probe "basic match not-match examples enforced"
      (decision_of
         "prefix_rule(pattern = [\"git\", \"status\"], match = \
          [[\"git\", \"status\"], \"git status\"], not_match = \
          [[\"git\", \"--config\", \"color.status=always\", \
          \"status\"]])"
         [ "git"; "status" ]
       = Some E.Allow
       && parse_error_contains
            "prefix_rule(pattern = [\"git\", \"status\"], not_match = \
             [[\"git\", \"status\"]])"
            "expected example to not match");
    probe "basic strictest across matches"
      (matched_count
         "prefix_rule(pattern = [\"git\"], decision = \"prompt\")\n\
          prefix_rule(pattern = [\"git\", \"commit\"], decision = \
          \"forbidden\")"
         [ "git"; "commit" ]
       = 2);
    probe "basic strictest across multiple commands"
      (match
         parse
           "prefix_rule(pattern = [\"git\"], decision = \"prompt\")\n\
            prefix_rule(pattern = [\"git\", \"commit\"], decision = \
            \"forbidden\")"
       with
       | Ok policy ->
           let ev =
             E.check_multiple_with_options policy
               [ [ "git"; "status" ]; [ "git"; "commit"; "-m"; "hi" ] ]
               ~heuristics_fallback:(fun _ -> E.Allow)
               E.default_match_options
           in
           ev.E.decision = E.Forbidden
           && List.length ev.E.matched_rules = 3
       | Error _ -> false);
    probe "basic heuristics when no match"
      (let ev =
         E.check E.empty_policy [ "python" ]
           ~heuristics_fallback:(fun _ -> E.Prompt)
       in
       ev.E.decision = E.Prompt
       && ev.E.matched_rules
          = [ E.Heuristics_rule_match
                { command = [ "python" ]; decision = E.Prompt } ]);
    probe "basic host executable paths parsed"
      (match
         parse
           "host_executable(name = \"git\", paths = \
            [\"/opt/homebrew/bin/git\", \"/usr/bin/git\"])"
       with
       | Ok policy ->
           List.assoc_opt "git" policy.E.host_executables_by_name
           = Some [ "/opt/homebrew/bin/git"; "/usr/bin/git" ]
       | Error _ -> false);
    probe "basic host executable non-absolute rejected"
      (parse_error_contains
         "host_executable(name = \"git\", paths = [\"git\"])"
         "host_executable paths must be absolute");
    probe "basic host executable separator name rejected"
      (parse_error_contains
         "host_executable(name = \"/usr/bin/git\", paths = \
          [\"/usr/bin/git\"])"
         "host_executable name must be a bare executable name");
    probe "basic host executable wrong basename rejected"
      (parse_error_contains
         "host_executable(name = \"git\", paths = [\"/usr/bin/rg\"])"
         "must have basename `git`");
    probe "basic host executable last definition wins"
      (match
         parse
           "host_executable(name = \"git\", paths = [\"/usr/bin/git\"])\n\
            host_executable(name = \"git\", paths = \
            [\"/opt/homebrew/bin/git\"])"
       with
       | Ok policy ->
           List.assoc_opt "git" policy.E.host_executables_by_name
           = Some [ "/opt/homebrew/bin/git" ]
       | Error _ -> false);
    probe "basic host resolution uses basename rule"
      (decision_resolved
         "prefix_rule(pattern = [\"git\", \"status\"], decision = \
          \"prompt\")\n\
          host_executable(name = \"git\", paths = [\"/usr/bin/git\"])"
         [ "/usr/bin/git"; "status" ]
       = Some E.Prompt);
    probe "basic inherited amendment canonical restriction"
      (decision_of
         "prefix_rule(pattern = [\"git\", [\"push\", \"send-pack\"]], \
          canonical_matching=True, decision = \"forbidden\")"
         [ "GIT"; "PUSH" ]
       = Some E.Forbidden
       && decision_of
            "prefix_rule(pattern = [\"git\", [\"push\", \"send-pack\"]], \
             canonical_matching=True, decision = \"forbidden\")"
            [ "git"; "status" ]
          = Some E.Prompt);
    probe "basic inherited amendment exact denial stands"
      (match E.add_prefix_rule E.empty_policy [ "git"; "push" ] E.Forbidden with
       | Ok managed -> (
           match E.add_prefix_rule managed [ "/usr/bin/git" ] E.Allow with
           | Ok snapshot ->
               (E.check snapshot [ "git"; "push" ]
                  ~heuristics_fallback:(fun _ -> E.Allow))
                 .E.decision
               = E.Forbidden
           | Error _ -> false)
       | Error _ -> false);
    probe "basic examples honor host resolution"
      (match
         parse
           "prefix_rule(pattern = [\"git\", \"status\"], decision = \
            \"prompt\", match = [[\"/usr/bin/git\", \"status\"]])\n\
            host_executable(name = \"git\", paths = [\"/usr/bin/git\"])"
       with
       | Ok _ -> true
       | Error _ -> false);
    probe "basic canonical resolution relevant declarations only"
      (decision_resolved
         "prefix_rule(pattern = [\"bash\"], canonical_matching = \
          True, decision = \"forbidden\")\n\
          host_executable(name = \"git\", paths = [\"/usr/bin/git\"])"
         [ "/usr/bin/git"; "status" ]
       = Some E.Allow);
    probe "basic host resolution empty allowlist respected"
      (decision_resolved
         "prefix_rule(pattern = [\"git\"], decision = \"prompt\")\n\
          host_executable(name = \"git\", paths = [])"
         [ "/usr/bin/git"; "status" ]
       = Some E.Allow);
    probe "basic host resolution ignores unlisted path"
      (decision_resolved
         "prefix_rule(pattern = [\"git\"], decision = \"prompt\")\n\
          host_executable(name = \"git\", paths = [\"/usr/bin/git\"])"
         [ "/opt/evil/git"; "status" ]
       = Some E.Allow);
    probe "basic host resolution falls back without mapping"
      (decision_resolved
         "prefix_rule(pattern = [\"git\"], decision = \"prompt\")"
         [ "/usr/bin/git"; "status" ]
       = Some E.Prompt);
    probe "basic host resolution exact match wins"
      (decision_resolved
         "prefix_rule(pattern = [\"/usr/bin/git\"], decision = \
          \"allow\")\n\
          prefix_rule(pattern = [\"git\"], decision = \"prompt\")\n\
          host_executable(name = \"git\", paths = [\"/usr/bin/git\"])"
         [ "/usr/bin/git"; "status" ]
       = Some E.Allow);
    probe "basic canonical matching each token"
      (decision_of
         "prefix_rule(pattern = [\"git\", \"status\"], \
          canonical_matching = True, decision = \"forbidden\")"
         [ "GIT"; "STATUS" ]
       = Some E.Forbidden);
    (* three modes / network / writable_roots *)
    probe "mode read-only no write no network"
      (not (P.has_full_disk_write_access P.new_read_only_policy)
       && not (P.has_full_network_access P.new_read_only_policy)
       && P.get_writable_roots_with_cwd P.new_read_only_policy
            ~cwd:"/work"
          = []);
    probe "mode workspace-write roots and network off"
      (let roots =
         P.get_writable_roots_with_cwd
           ~tmpdir:(Some "/nonexistent-tmp87")
           P.new_workspace_write_policy ~cwd:"/work"
       in
       List.exists (fun wr -> wr.P.root = "/work") roots
       && not (P.has_full_network_access P.new_workspace_write_policy)
       && not (P.has_full_disk_write_access P.new_workspace_write_policy));
    probe "mode danger-full-access unrestricted"
      (P.has_full_disk_write_access P.Danger_full_access
       && P.has_full_network_access P.Danger_full_access
       && P.file_system_sandbox_kind P.Danger_full_access
          = P.Unrestricted);
    probe "mode network enabled variants"
      (P.has_full_network_access (P.Read_only { network_access = true })
       && P.has_full_network_access
            (P.External_sandbox { network_access = P.Enabled })
       && not
            (P.has_full_network_access
               (P.External_sandbox { network_access = P.Restricted })));
    probe "writable roots explicit plus excludes"
      (let policy =
         P.Workspace_write
           { writable_roots = [ "/data" ]; network_access = false;
             exclude_tmpdir_env_var = true; exclude_slash_tmp = true }
       in
       let roots =
         P.get_writable_roots_with_cwd ~tmpdir:(Some "/tmp")
           policy ~cwd:"/work"
       in
       List.map (fun wr -> wr.P.root) roots = [ "/data"; "/work" ]);
    (* protected metadata spelling / symlink-shape variants *)
    probe "protected spelling variants refused"
      (let wr =
         { P.root = "/work"; read_only_subpaths = [];
           protected_entries = [];
           protected_metadata_names = P.protected_metadata_path_names }
       in
       List.for_all
         (fun path -> not (P.writable_root_is_path_writable wr path))
         [ "/work/.git/config"; "/work//.git/config";
           "/work/./.agents/x"; "/work/.codex/x"; "/work/.aws/x";
           "/work/.git" ]
       && P.writable_root_is_path_writable wr "/work/src/main.ml"
       && P.writable_root_is_path_writable wr "/work/.gitx/config");
    probe "protected dotdot lexical predicate allowance"
      (let wr =
         { P.root = "/work"; read_only_subpaths = [];
           protected_entries = [];
           protected_metadata_names = P.protected_metadata_path_names }
       in
       (* Rust Path components keep .. literal, so the pure
          lexical predicate sees first relative component ".."
          and allows; real enforcement is the bwrap mount, pinned
          by the dotdot interception probe.  Allowance kept
          exactly, never tightened in the predicate. *)
       P.writable_root_is_path_writable wr "/work/../work/.git/x"
       && not (P.writable_root_is_path_writable wr "/other/.git/x"));
    (* hook trust three-state *)
    probe "hook untrusted observation visible skip"
      (hook_decision ~kind:Observation ~recorded:Untrusted
         ~current_hash:"h1"
       = Skip_visible_notice
       && hook_decision ~kind:Observation ~recorded:Unknown
            ~current_hash:"h1"
          = Skip_visible_notice);
    probe "hook untrusted constraint fail-open residual"
      (hook_decision ~kind:Constraint ~recorded:Untrusted
         ~current_hash:"h1"
       = Skip_fail_open_residual);
    probe "hook hash change is untrusted"
      (hook_decision ~kind:Constraint ~recorded:(Trusted "old")
         ~current_hash:"new"
       = Skip_fail_open_residual
       && hook_decision ~kind:Observation ~recorded:(Trusted "old")
            ~current_hash:"new"
          = Skip_visible_notice);
    probe "hook trusted same hash executes"
      (hook_decision ~kind:Constraint ~recorded:(Trusted "h1")
         ~current_hash:"h1"
       = Execute
       && hook_decision ~kind:Observation ~recorded:(Trusted "h1")
            ~current_hash:"h1"
          = Execute);
    probe "census platform and host exclusions registered"
      ((List.nth census 1).platform_excluded = 66
       && (List.nth census 0).host_live_excluded = 109
       && not platform_verified);
    probe "mode serde spellings"
      (P.sandbox_policy_to_string P.Danger_full_access
       = "danger-full-access"
       && P.sandbox_policy_to_string P.new_read_only_policy
          = "read-only"
       && P.sandbox_policy_to_string P.new_workspace_write_policy
          = "workspace-write");
    probe "protected entry exact spelling refused"
      (let wr =
         { P.root = "/work"; read_only_subpaths = [];
           protected_entries = [ "/work/.git" ];
           protected_metadata_names = [] }
       in
       not (P.writable_root_is_path_writable wr "/work//.git")
       && P.writable_root_is_path_writable wr "/work/.git/config");
    probe "read only subpath refused writable root"
      (let wr =
         { P.root = "/work";
           read_only_subpaths = [ "/work/vendor" ];
           protected_entries = []; protected_metadata_names = [] }
       in
       not (P.writable_root_is_path_writable wr "/work/vendor/x")
       && P.writable_root_is_path_writable wr "/work/vendorx");
    probe "decision rank strictest ordering"
      (E.decision_rank E.Allow < E.decision_rank E.Prompt
       && E.decision_rank E.Prompt < E.decision_rank E.Forbidden);
    probe "network deny wins compiled domains"
      (match
         parse
           "network_rule(host = \"x.example.com\", protocol = \
            \"https\", decision = \"allow\")\n\
            network_rule(host = \"x.example.com\", protocol = \
            \"https\", decision = \"deny\")"
       with
       | Ok policy ->
           E.compiled_network_domains policy
           = ([], [ "x.example.com" ])
       | Error _ -> false) ]


let negative_probes_pass =
  List.for_all (fun p -> p.probe_passed) negative_probes

let deepened_count = List.length negative_probes
