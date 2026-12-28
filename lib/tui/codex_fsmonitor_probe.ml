(* fsmonitor probe semantics, round 15.

   Upstream: codex-rs/git-utils/src/fsmonitor.rs
   (FsmonitorOverride, FsmonitorProbeRunner,
   detect_fsmonitor_override) and its callers
   git-utils/src/info.rs (LocalFsmonitorProbeRunner,
   local_git_command) and tui/src/get_git_diff.rs
   (detect once, thread through every capture).
   The policy lives in git-utils (another track's
   crate); the TUI consumes it through /diff, so
   the probe is transcribed here at the tui
   boundary exactly as upstream decides it, over an
   injected probe runner.  No git process is run.

   Policy in one line: Codex overrides
   core.fsmonitor so repository configuration cannot
   select an executable helper; Git's built-in
   daemon is preserved only when the effective value
   is boolean true AND Git advertises daemon
   support.

   ococ reuse (header-named, no dune dep per
   CONTRACT section 6): ococ has no git fsmonitor
   policy (mini/notty/permission are paint/popup).
   Reused in code: Codex_git_diff_command argv/env
   pinning vocabulary for the /diff consumer.
   Estimate: 0 lines moved. *)

(* ---- override ---- *)

type fsmonitor_override =
  | Disabled (* core.fsmonitor=false *)
  | Built_in (* core.fsmonitor=true *)

let git_config_arg = function
  | Disabled -> "core.fsmonitor=false"
  | Built_in -> "core.fsmonitor=true"

(* ---- probe runner contract ---- *)

(* Implementations return stdout ONLY when Git exits
   successfully.  Timeouts, spawn/transport
   failures, signal termination and nonzero exits
   are all None, indistinguishably: every failure
   mode fails closed to Disabled. *)
type probe_result = string option (* raw stdout bytes *)

type probe = string list (* argv after the git binary *)

let config_probe = [ "config"; "--null"; "--get"; "core.fsmonitor" ]

let typed_config_probe raw_value =
  [ "config"; "--null"; "--type=bool"; "--fixed-value";
    "--get"; "core.fsmonitor"; raw_value ]

let capability_probe = [ "version"; "--build-options" ]

(* The probe intentionally runs EVERY time: effective
   config is layered, may use conditional includes,
   and can change while Codex runs.  No caching at
   any layer -- not per repo, not per session. *)
let probe_cached = false

(* ---- detect_fsmonitor_override ---- *)

(* Step 1: raw effective value first.  A typed query
   converts every matching value before --get
   selects the effective one, so a shadowed helper
   path in a lower layer could make a local true
   fail conversion; the raw query cannot fail that
   way.  The --null output must end in exactly one
   NUL terminator with no interior NUL, and be
   valid UTF-8; anything else is Disabled. *)
let strip_one_nul s =
  let n = String.length s in
  if n > 0 && s.[n - 1] = '\000' then
    Some (String.sub s 0 (n - 1))
  else None

let contains_nul s = String.contains s '\000'

let valid_utf8 s =
  let n = String.length s in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1)
      else
        let len =
          if c >= 0xF0 then 4
          else if c >= 0xE0 then 3
          else if c >= 0xC0 then 2
          else 0
        in
        if len = 0 || i + len > n then false
        else
          let rec cont j =
            j >= i + len
            || (Char.code s.[j] land 0xC0 = 0x80 && cont (j + 1))
          in
          cont (i + 1) && go (i + len)
  in
  go 0

let raw_config_value = function
  | None -> None
  | Some out -> (
      match strip_one_nul out with
      | None -> None
      | Some v ->
          if contains_nul v then None
          else if not (valid_utf8 v) then None
          else Some v)

(* Step 2: common spellings are decided locally,
   case-insensitively: true/yes/on and false/no/off.
   Everything else -- valueless keys (raw ""),
   nonzero integers, "2k"-style suffixed numbers,
   helper paths -- is normalized by Git itself via
   --type=bool --fixed-value filtered on the raw
   effective value, so a shadowed helper pathname
   cannot make the query fail.  Only the exact
   output "true\0" counts as configured; "false\0",
   failure, or any other bytes are not. *)
type spelling_class =
  | Spelling_true
  | Spelling_false
  | Spelling_needs_typed_query

let classify_spelling v =
  let lower = String.lowercase_ascii v in
  if List.mem lower [ "true"; "yes"; "on" ] then Spelling_true
  else if List.mem lower [ "false"; "no"; "off" ] then
    Spelling_false
  else Spelling_needs_typed_query

let typed_result_configured = function
  | Some "true\000" -> true
  | _ -> false

(* Step 3: capability.  Git <= 2.35.1 interprets
   "true" as a hook pathname, and before 2.26 a
   successful empty hook response can hide tracked
   changes, so the feature line Git added for
   capability checks is required verbatim:
   a build-options line whose ASCII-trimmed content
   is exactly "feature: fsmonitor--daemon".
   Substring or prefix matches do not count. *)
let trim_ascii s =
  let is_ws c =
    c = ' ' || c = '\t' || c = '\r' || c = '\x0b' || c = '\x0c'
  in
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while !i < n && is_ws s.[!i] do incr i done;
  while !j >= !i && is_ws s.[!j] do decr j done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let capability_advertised build_options =
  String.split_on_char '\n' build_options
  |> List.exists (fun line ->
         trim_ascii line = "feature: fsmonitor--daemon")

(* The full decision as a pure function over a probe
   oracle: probes are issued in order and lazily --
   a false spelling never issues the capability
   probe, a missing config never issues either
   follow-up.  The returned probe list is the exact
   sequence issued, for golden comparison. *)
let detect ~run_probe =
  let issued = ref [] in
  let probe args =
    issued := args :: !issued;
    run_probe args
  in
  let result =
    match raw_config_value (probe config_probe) with
    | None -> Disabled
    | Some raw -> (
        let configured =
          match classify_spelling raw with
          | Spelling_true -> true
          | Spelling_false -> false
          | Spelling_needs_typed_query ->
              typed_result_configured
                (probe (typed_config_probe raw))
        in
        if not configured then Disabled
        else
          match probe capability_probe with
          | None -> Disabled
          | Some options ->
              if capability_advertised options then Built_in
              else Disabled)
  in
  (result, List.rev !issued)

(* ---- local runner (info.rs) ---- *)

(* LocalFsmonitorProbeRunner: git -c
   safe.bareRepository=explicit <probe args>, cwd =
   repo, GIT_COMMAND_TIMEOUT 5s; stdout only on
   success status.  The probes are fast bounded
   metadata queries that inspect neither worktree
   nor index, so the requested command's timeout is
   not reduced for them.  Note the probe command
   does NOT carry the fsmonitor/hooks overrides:
   it must read the effective config as-is. *)
let safe_bare_repository_config = "safe.bareRepository=explicit"
let git_command_timeout_ms = 5_000
let disabled_hooks_path_unix = "/dev/null"
let disabled_hooks_path_windows = "NUL"

let probe_argv args =
  [ "-c"; safe_bare_repository_config ] @ args

(* local_git_command: GIT_OPTIONAL_LOCKS=0, then
   -c safe.bareRepository=explicit, -c
   core.hooksPath=<disabled>, -c core.fsmonitor=
   <override>, then the command args, cwd pinned.
   Override order matters: these -c values beat
   every config layer, which is the whole point. *)
let local_git_argv ~windows override_ args =
  [ "-c"; safe_bare_repository_config;
    "-c";
    "core.hooksPath="
    ^ (if windows then disabled_hooks_path_windows
       else disabled_hooks_path_unix);
    "-c"; git_config_arg override_ ]
  @ args

let local_git_env = [ ("GIT_OPTIONAL_LOCKS", "0") ]

(* Callers that only inspect repository metadata
   (run_git_command_with_timeout) pass Disabled
   unconditionally and never probe; worktree
   workflows probe once and pass the override
   through every command of the operation
   (diff_against_sha: diff + ls-files + per-file
   no-index diffs share one detection).  /diff
   (get_git_diff.rs) likewise detects once and
   threads it through filter-driver discovery and
   all three captures. *)
type caller_policy =
  | Metadata_only_always_disabled
  | Probe_once_thread_through

let caller_policy = function
  | `Metadata -> Metadata_only_always_disabled
  | `Worktree_diff | `Tui_get_git_diff ->
      Probe_once_thread_through

(* ---- upstream test matrix (fsmonitor_tests.rs) ---- *)

(* The eight deciding cases, transcribed as data:
   (name, scripted probe outputs in order, expected,
   probes issued).  The fake runner asserts argv
   equality per probe and that every scripted
   response is consumed. *)
let capability_output = "feature: fsmonitor--daemon\n"

type test_case = {
  name : string;
  outputs : probe_result list;
  expected : fsmonitor_override;
}

let upstream_test_cases =
  [ { name = "missing config"; outputs = [ None ];
      expected = Disabled };
    { name = "helper path";
      outputs = [ Some "/tmp/fsmonitor-helper\000"; None ];
      expected = Disabled };
    { name = "false spelling"; outputs = [ Some "OFF\000" ];
      expected = Disabled };
    { name = "unsupported Git";
      outputs = [ Some "yes\000"; Some "" ];
      expected = Disabled };
    { name = "common true spelling";
      outputs = [ Some "On\000"; Some capability_output ];
      expected = Built_in };
    { name = "numeric true";
      outputs =
        [ Some "2k\000"; Some "true\000";
          Some capability_output ];
      expected = Built_in };
    { name = "valueless true";
      outputs =
        [ Some "\000"; Some "true\000";
          Some capability_output ];
      expected = Built_in };
    { name = "explicit empty false";
      outputs = [ Some "\000"; Some "false\000" ];
      expected = Disabled } ]

(* Scripted runner: pops outputs in order; running
   dry is a test bug upstream (expect), here None. *)
let run_scripted outputs =
  let remaining = ref outputs in
  detect ~run_probe:(fun _args ->
      match !remaining with
      | [] -> None
      | out :: rest ->
          remaining := rest;
          out)

let upstream_matrix_holds =
  List.for_all
    (fun case ->
      let result, issued = run_scripted case.outputs in
      result = case.expected
      && List.length issued = List.length case.outputs)
    upstream_test_cases

(* info.rs integration cases: a configured helper
   is rejected with exactly the probe sequence
   config -> typed config -> status with
   core.fsmonitor=false; layered config (global
   helper shadowed by local true) preserves the
   daemon with config -> version -> status with
   core.fsmonitor=true.  The shadowed helper never
   reaches a typed conversion. *)
let helper_rejection_probe_order =
  [ config_probe; typed_config_probe "/tmp/fsmonitor-helper" ]

let layered_true_probe_order = [ config_probe; capability_probe ]

(* ---- corners ---- *)

let corner_raw_value =
  raw_config_value None = None
  && raw_config_value (Some "true") = None
(* no NUL terminator *)
  && raw_config_value (Some "true\000\000") = None
(* interior NUL after one strip *)
  && raw_config_value (Some "\000") = Some ""
(* valueless key *)
  && raw_config_value (Some "yes\000") = Some "yes"
  && raw_config_value (Some "\xff\000") = None
(* invalid UTF-8 *)

let corner_spelling =
  classify_spelling "TRUE" = Spelling_true
  && classify_spelling "oN" = Spelling_true
  && classify_spelling "Off" = Spelling_false
  && classify_spelling "" = Spelling_needs_typed_query
  && classify_spelling "1" = Spelling_needs_typed_query
  && classify_spelling " true" = Spelling_needs_typed_query
(* no trimming: git normalizes, or rejects *)
  && typed_result_configured (Some "true\000")
  && not (typed_result_configured (Some "true"))
  && not (typed_result_configured (Some "false\000"))

let corner_capability =
  capability_advertised "feature: fsmonitor--daemon\n"
  && capability_advertised
       "git version 2.40\n  feature: fsmonitor--daemon \r\n"
  && not (capability_advertised "feature: fsmonitor--daemon2\n")
  && not (capability_advertised "xfeature: fsmonitor--daemon\n")
  && not (capability_advertised "")

let corner_detect_laziness =
  let _, issued = run_scripted [ Some "off\000" ] in
  issued = [ config_probe ]
  && (let _, issued = run_scripted [ None ] in
      issued = [ config_probe ])
  && (let result, issued =
        run_scripted
          [ Some "2k\000"; Some "true\000";
            Some capability_output ]
      in
      result = Built_in
      && issued
         = [ config_probe; typed_config_probe "2k";
             capability_probe ])

(* ---- deciding goldens (registered, not run) ---- *)

type golden_case = {
  id : string;
  source : string;
  probe : string;
  pinned : string;
  alternative : string;
}

let golden_cases =
  [ { id = "fsmonitor-shadowed-helper-layered";
      source = "upstream info.rs integration test";
      probe = "global helper path, local core.fsmonitor=true";
      pinned =
        "raw-first query preserves BuiltIn; helper \
         never typed-converted";
      alternative = "typed-first query fails conversion" };
    { id = "fsmonitor-old-git-true-is-hook";
      source = "git <=2.35.1 oracle";
      probe = "core.fsmonitor=true, no daemon feature line";
      pinned = "Disabled: true would name a hook pathname";
      alternative = "true trusted without capability check" };
    { id = "fsmonitor-valueless-vs-empty";
      source = "upstream fsmonitor_tests";
      probe = "valueless key vs explicit empty value";
      pinned =
        "both raw \"\"; typed query decides true vs false";
      alternative = "raw empty read as false outright" };
    { id = "fsmonitor-probe-every-time";
      source = "oracle: config flips between /diff calls";
      probe = "toggle core.fsmonitor between operations";
      pinned = "re-probed per operation, never cached";
      alternative = "session-cached override goes stale" } ]

let golden_ids_unique =
  let ids = List.map (fun c -> c.id) golden_cases in
  List.length ids = List.length (List.sort_uniq compare ids)
