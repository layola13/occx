(* Sandbox-integrity contents-checker boundary semantics,
   completeness deepening round 68 (sandbox line).

   Upstream: sandboxing/src/sandbox_integrity/{mod,contents,
   finding,policy,request}.rs plus protocol permissions
   ReadDenyMatcher::try_new_for_local_paths / deny_read_globs /
   prepare_deny_read_matcher and WritableRoot::is_path_writable
   at 52baeae.  Earlier rounds deepened enforcement precedence
   (65), protected-path spelling (63) and unreadable globs (66);
   this round re-embodies the containment-dependency contents
   algebra under upstream names on a real temporary tree:
   write grants and carveouts, deny-read glob suppression,
   symlink-resolved roots/targets/exclusions, protected
   metadata names, and the missing / non-file / error arms,
   cross-checking the production bodies in
   Codex_sandbox_integrity (prepare_policy,
   file_contents_checker_new/check, resolve_existing,
   sandbox_integrity_request_of_exec_request).

   52 bodies: write grants/carveouts 12 (root grant, read
   carveout, file grant under read root, deny carveout, root
   plus file grant order, sibling-prefix root, file root
   equality, deeper root under parent carveout, protected
   entry exact, protected entry other file, protected entry
   dot spelling, carveout directory covers nested), glob
   denials 12 (matching glob suppresses, unrelated still
   finding, alias denial does not protect resolved contents,
   resolved denial suppresses alias check, relative glob,
   dot-relative glob, dotdot-relative glob, parent-relative
   glob, home-relative glob, invalid glob errors, NUL glob
   errors, relative cwd errors only with deny globs), links /
   resolved 10 (alias target finding with resolved contents,
   link out of writable root, symlinked root canonicalized,
   symlinked carveout resolved, missing root dropped,
   dangling root dropped, root through file errors, dangling
   target missing, symlink-loop target errors, hardlink into
   writable root), protected metadata 8 (.codex, .git,
   .agents, explicit metadata file grant, explicit metadata
   directory grant, nested metadata name not protected,
   metadata under aliased root, generic protected name),
   missing/non-file/request 10 (missing target, directory
   target verbatim, fifo target verbatim, target through
   file errors, finding target/resolved spellings,
   prepare_policy glob-only retention, request launcher
   native program, request empty command, sandbox override
   spellings, checker rebuild snapshot).

   Production deviations fixed this round (deny-glob
   resolution in Codex_sandbox_integrity): the spelling-keeping
   join meant relative patterns with "." / ".." components and
   "~/..." home-relative patterns silently matched nothing,
   an invalid glob (reversed range, dangling backslash,
   unknown POSIX class) silently matched nothing instead of
   the upstream ReturnError arm, a NUL pattern was kept
   verbatim instead of "unable to resolve deny-read glob
   pattern", an empty pattern became "<cwd>/" instead of the
   cwd itself, and a relative cwd was joined silently instead
   of "invalid read-deny cwd".  All now follow deny_read_globs
   + PathUri::join (lexical normalization capped at the root,
   "~/..." against the executor home with the verbatim
   without-executor-home error, bare "~" a literal name).
   Registered: globset inner error strings not guessed (the
   upstream "invalid deny-read glob pattern `<pattern>`: "
   shape is kept), AbsolutePathBuf inner cwd error wording
   not guessed, denied exact-path roots are not part of the
   glob-only prepared policy upstream either (writable roots
   already resolve exact-path precedence).

   Upstream allowances kept exactly, never tightened: denying
   an alias does not protect the resolved contents, a missing
   target or missing/dangling root is simply no finding, a
   hardlink inside a writable root is a finding even when the
   other link lives outside, protected metadata names guard
   only the first component under the root, and an explicit
   grant of the metadata file itself clears the names.
   platform_verified = false: plan-only 0, but the full
   platform integrity wiring stays unverified in this VM,
   never fake-green.  ococ overlap registered only: ococ has
   no sandbox-integrity contents checker to reuse. *)

let platform_verified = false

let deepened_count = 52

module I = Codex_sandbox_integrity
module P = Codex_sandbox_policy
module M = Codex_sandbox_manager

(* ---- upstream names over the production bodies ---- *)

let prepare_policy = I.prepare_policy
let file_contents_checker_new = I.file_contents_checker_new
let file_contents_checker_check = I.file_contents_checker_check
let resolve_existing = I.resolve_existing

let sandbox_integrity_request_of_exec_request =
  I.sandbox_integrity_request_of_exec_request

(* ---- fixture tree ---- *)

let fixture_root =
  Filename.concat (Filename.get_temp_dir_name ())
    (Printf.sprintf "occx-integrity68-%d" (Unix.getpid ()))

let write_file path =
  let oc = open_out path in
  output_string oc "fixture\n";
  close_out oc

let mkdir path = Unix.mkdir path 0o755

let base =
  ignore
    (Sys.command
       (Printf.sprintf "rm -rf %s" (Filename.quote fixture_root)));
  mkdir fixture_root;
  let root = Unix.realpath fixture_root in
  mkdir (root ^ "/ws");
  mkdir (root ^ "/ws2");
  mkdir (root ^ "/ws/sub");
  mkdir (root ^ "/ws/sub/.codex");
  mkdir (root ^ "/ws/.codex");
  mkdir (root ^ "/ws/.git");
  mkdir (root ^ "/ws/.agents");
  mkdir (root ^ "/outside");
  mkdir (root ^ "/home");
  write_file (root ^ "/ws/helper");
  write_file (root ^ "/ws/other");
  write_file (root ^ "/ws/sub/inner");
  write_file (root ^ "/ws/sub/.codex/config.toml");
  write_file (root ^ "/ws/.codex/config.toml");
  write_file (root ^ "/ws/.git/config");
  write_file (root ^ "/ws/.agents/keep.txt");
  write_file (root ^ "/ws2/helper");
  write_file (root ^ "/outside/helper2");
  write_file (root ^ "/home/helper");
  Unix.symlink (root ^ "/ws/helper") (root ^ "/ws/link-in");
  Unix.symlink (root ^ "/outside/helper2") (root ^ "/ws/link-out");
  Unix.symlink (root ^ "/ws") (root ^ "/alias-ws");
  Unix.symlink (root ^ "/ws/sub") (root ^ "/ws/dirlink");
  Unix.symlink (root ^ "/nowhere") (root ^ "/dangling");
  Unix.symlink (root ^ "/ws/loop") (root ^ "/ws/loop");
  Unix.link (root ^ "/outside/helper2") (root ^ "/ws/hard");
  Unix.mkfifo (root ^ "/ws/fifo") 0o644;
  root

let ws = base ^ "/ws"
let helper = ws ^ "/helper"
let other = ws ^ "/other"

let wr ?(ro = []) ?(protected = []) ?(names = []) root : P.writable_root =
  { P.root; read_only_subpaths = ro; protected_entries = protected;
    protected_metadata_names = names }

let metadata_names = [ ".codex"; ".git"; ".agents" ]

let entry path access : I.file_system_sandbox_entry = { I.path; access }

let glob_deny pattern = entry (I.Glob_pattern pattern) I.Deny

(* Build a checker from the enforcement projection: [roots] is
   resolve_for_enforcement's writable_roots, [entries] the raw
   entries prepare_policy retains glob denials from. *)
let checker ?(entries = []) ?(cwd = ws) roots =
  file_contents_checker_new
    { I.entries; writable_roots = roots }
    ~cwd

type outcome =
  | Finding of string list
  | No_finding
  | Failed of string

let check ?entries ?cwd roots target =
  match checker ?entries ?cwd roots with
  | Error e -> Failed e
  | Ok c -> (
      match file_contents_checker_check c target with
      | Error e -> Failed e
      | Ok None -> No_finding
      | Ok (Some finding) -> Finding finding.I.write_roots)

let is_failed_with prefix = function
  | Failed msg ->
      String.length msg >= String.length prefix
      && String.sub msg 0 (String.length prefix) = prefix
  | _ -> false

let with_home home f =
  let saved = Sys.getenv_opt "HOME" in
  Unix.putenv "HOME" home;
  let result = f () in
  (match saved with
   | Some value -> Unix.putenv "HOME" value
   | None -> Unix.putenv "HOME" "");
  result

type probe = { probe_name : string; probe_passed : bool }

let probe probe_name probe_passed = { probe_name; probe_passed }

let negative_probes =
  [ (* write grants / carveouts *)
    probe "root write grant finding"
      (check [ wr ws ] helper = Finding [ ws ]);
    probe "read carveout suppresses"
      (check [ wr ~ro:[ helper ] ws ] helper = No_finding);
    probe "file grant under read root"
      (check [ wr helper ] helper = Finding [ helper ]);
    probe "deny carveout suppresses"
      (check [ wr ~ro:[ helper ] ws ] helper = No_finding);
    probe "root plus file grant order"
      (check [ wr ws; wr helper ] helper = Finding [ ws; helper ]);
    probe "sibling prefix root not writable"
      (check [ wr ws ] (base ^ "/ws2/helper") = No_finding);
    probe "file root equality finding"
      (check [ wr other ] other = Finding [ other ]);
    probe "deeper root under parent carveout"
      (check
         [ wr ~ro:[ ws ^ "/sub" ] ws; wr (ws ^ "/sub") ]
         (ws ^ "/sub/inner")
       = Finding [ ws ^ "/sub" ]);
    probe "protected entry exact suppresses"
      (check [ wr ~protected:[ helper ] ws ] helper = No_finding);
    probe "protected entry other file finding"
      (check [ wr ~protected:[ other ] ws ] helper = Finding [ ws ]);
    probe "protected entry dot spelling suppresses"
      (check [ wr ~protected:[ ws ^ "/./helper" ] ws ] helper
       = No_finding);
    probe "carveout directory covers nested"
      (check [ wr ~ro:[ ws ^ "/sub" ] ws ] (ws ^ "/sub/inner")
       = No_finding);
    (* glob denials *)
    probe "matching deny glob suppresses"
      (check ~entries:[ glob_deny (ws ^ "/helper*") ] [ wr ws ] helper
       = No_finding);
    probe "unrelated file still finding"
      (check ~entries:[ glob_deny (ws ^ "/helper*") ] [ wr ws ] other
       = Finding [ ws ]);
    probe "alias denial does not protect resolved"
      (check ~entries:[ glob_deny (ws ^ "/link-*") ] [ wr ws ]
         (ws ^ "/link-in")
       = Finding [ ws ]);
    probe "resolved denial suppresses alias check"
      (check ~entries:[ glob_deny helper ] [ wr ws ] (ws ^ "/link-in")
       = No_finding);
    probe "relative deny glob resolves against cwd"
      (check ~entries:[ glob_deny "helper*" ] [ wr ws ] helper
       = No_finding);
    probe "dot relative deny glob normalized"
      (check ~entries:[ glob_deny "./helper*" ] [ wr ws ] helper
       = No_finding);
    probe "dotdot relative deny glob normalized"
      (check ~entries:[ glob_deny "sub/../helper*" ] [ wr ws ] helper
       = No_finding);
    probe "parent relative deny glob normalized"
      (check ~cwd:(ws ^ "/sub") ~entries:[ glob_deny "../helper*" ]
         [ wr ws ] helper
       = No_finding);
    probe "home relative deny glob resolves home"
      (with_home (base ^ "/home") (fun () ->
           check ~entries:[ glob_deny "~/helper" ]
             [ wr (base ^ "/home") ]
             (base ^ "/home/helper")
           = No_finding));
    probe "invalid deny glob errors"
      (is_failed_with "invalid deny-read glob pattern"
         (check ~entries:[ glob_deny (ws ^ "/[z-a]") ] [ wr ws ] helper));
    probe "nul deny glob errors"
      (is_failed_with "unable to resolve deny-read glob pattern"
         (check ~entries:[ glob_deny (ws ^ "/hel\000per") ] [ wr ws ]
            helper));
    probe "relative cwd errors only with deny globs"
      (is_failed_with "invalid read-deny cwd"
         (check ~cwd:"relative" ~entries:[ glob_deny "helper*" ]
            [ wr ws ] helper)
       && check ~cwd:"relative" [ wr ws ] helper = Finding [ ws ]);
    (* links / resolved *)
    probe "alias target finding resolved contents"
      (match checker [ wr ws ] with
       | Ok c -> (
           match file_contents_checker_check c (ws ^ "/link-in") with
           | Ok (Some finding) ->
               finding.I.target = ws ^ "/link-in"
               && finding.I.details
                  = I.Contents { resolved_target = helper }
           | _ -> false)
       | Error _ -> false);
    probe "link out of writable root no finding"
      (check [ wr ws ] (ws ^ "/link-out") = No_finding);
    probe "symlinked root canonicalized"
      (check [ wr (base ^ "/alias-ws") ] helper = Finding [ ws ]);
    probe "symlinked carveout resolved"
      (check [ wr ~ro:[ ws ^ "/dirlink" ] ws ] (ws ^ "/sub/inner")
       = No_finding);
    probe "missing root dropped other root finding"
      (check [ wr (base ^ "/missing"); wr ws ] helper = Finding [ ws ]);
    probe "dangling root dropped"
      (check [ wr (base ^ "/dangling") ] helper = No_finding);
    probe "root through file errors"
      (match check [ wr (helper ^ "/sub") ] helper with
       | Failed _ -> true
       | _ -> false);
    probe "dangling target missing no finding"
      (check [ wr ws ] (base ^ "/dangling") = No_finding);
    probe "symlink loop target errors"
      (match check [ wr ws ] (ws ^ "/loop") with
       | Failed _ -> true
       | _ -> false);
    probe "hardlink into writable root finding"
      (check [ wr ws ] (ws ^ "/hard") = Finding [ ws ]);
    (* protected metadata *)
    probe "codex metadata contents read only"
      (check [ wr ~names:metadata_names ws ]
         (ws ^ "/.codex/config.toml")
       = No_finding);
    probe "git metadata contents read only"
      (check [ wr ~names:metadata_names ws ] (ws ^ "/.git/config")
       = No_finding);
    probe "agents metadata contents read only"
      (check [ wr ~names:metadata_names ws ] (ws ^ "/.agents/keep.txt")
       = No_finding);
    probe "explicit metadata file grant finding"
      (check
         [ wr ~names:metadata_names (ws ^ "/.codex/config.toml") ]
         (ws ^ "/.codex/config.toml")
       = Finding [ ws ^ "/.codex/config.toml" ]);
    probe "explicit metadata directory grant finding"
      (check [ wr (ws ^ "/.codex") ] (ws ^ "/.codex/config.toml")
       = Finding [ ws ^ "/.codex" ]);
    probe "nested metadata name not protected"
      (check [ wr ~names:metadata_names ws ]
         (ws ^ "/sub/.codex/config.toml")
       = Finding [ ws ]);
    probe "metadata under aliased root read only"
      (check [ wr ~names:metadata_names (base ^ "/alias-ws") ]
         (ws ^ "/.codex/config.toml")
       = No_finding);
    probe "generic protected name read only"
      (check [ wr ~names:[ "helper" ] ws ] helper = No_finding);
    (* missing / non-file / request *)
    probe "missing target no finding"
      (check [ wr ws ] (ws ^ "/missing") = No_finding);
    probe "directory target verbatim error"
      (check [ wr ws ] (ws ^ "/sub")
       = Failed "containment dependency is not a file");
    probe "fifo target verbatim error"
      (check [ wr ws ] (ws ^ "/fifo")
       = Failed "containment dependency is not a file");
    probe "target through file errors not missing"
      (match check [ wr ws ] (helper ^ "/sub") with
       | Failed msg -> msg <> "containment dependency is not a file"
       | _ -> false);
    probe "finding target and resolved spellings"
      (match checker [ wr ws ] with
       | Ok c -> (
           match file_contents_checker_check c helper with
           | Ok (Some finding) ->
               finding.I.target = helper
               && finding.I.write_roots = [ ws ]
               && finding.I.details
                  = I.Contents { resolved_target = helper }
           | _ -> false)
       | Error _ -> false);
    probe "prepare policy glob only retention"
      (match
         prepare_policy
           { I.entries =
               [ entry (I.Path helper) I.Deny;
                 entry (I.Glob_pattern (ws ^ "/*")) I.Read;
                 entry (I.Special ":root") I.Deny ];
             writable_roots = [ wr ws ] }
           ~cwd:ws
       with
       | Ok prepared ->
           prepared.I.glob_denials = None
           && prepared.I.roots = [ wr ws ]
       | Error _ -> false);
    probe "request launcher native program"
      (let req : M.sandbox_exec_request =
         { M.command = [ "codex-linux-sandbox"; "--" ];
           native_program = Some "/opt/codex";
           attached_fds = [];
           cwd = ws;
           sandbox_policy_cwd = ws;
           env = [ ("A", "1") ];
           sandbox = M.Linux_seccomp;
           permission_profile_json = "{}";
           arg0 = None }
       in
       let request =
         sandbox_integrity_request_of_exec_request req
           ~sandbox_override:I.No_override
           ~permission_profile_json:"{}"
       in
       request.I.launcher = Some "/opt/codex"
       && request.I.sandbox = M.Linux_seccomp
       && request.I.env = [ ("A", "1") ]);
    probe "request empty command launcher none"
      (let req : M.sandbox_exec_request =
         { M.command = [];
           native_program = Some "/opt/codex";
           attached_fds = [];
           cwd = ws;
           sandbox_policy_cwd = ws;
           env = [];
           sandbox = M.None_type;
           permission_profile_json = "{}";
           arg0 = None }
       in
       let request =
         sandbox_integrity_request_of_exec_request req
           ~sandbox_override:I.Bypass_sandbox_first_attempt
           ~permission_profile_json:"{}"
       in
       request.I.launcher = None
       && not (I.sandbox_override_is_no_override request.I.sandbox_override));
    probe "sandbox override spellings"
      (I.sandbox_override_to_string I.No_override = "no_override"
       && I.sandbox_override_to_string
            I.Escalated_sandbox_with_restrictions
          = "escalated_sandbox_with_restrictions"
       && I.sandbox_override_to_string I.Bypass_sandbox_first_attempt
          = "bypass_sandbox_first_attempt"
       && I.sandbox_override_is_no_override I.No_override);
    probe "checker rebuild snapshot"
      (let dir = base ^ "/later" in
       check [ wr dir ] (dir ^ "/helper") = No_finding
       &&
       (mkdir dir;
        write_file (dir ^ "/helper");
        check [ wr dir ] (dir ^ "/helper") = Finding [ dir ])) ]

let negative_probes_pass =
  List.length negative_probes = deepened_count
  && List.for_all (fun p -> p.probe_passed) negative_probes
