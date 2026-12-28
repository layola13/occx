(* Completeness deepening round 55 (sandbox line): guardian /
   bwrap / execpolicy launch-boundary bodies, semantic 1:1
   against upstream 52baeae.  Census: remaining plan-only 0
   (round 4, re-verified), absent-by-name 0 (round 53),
   guardian absent-by-name 0 (round 43); this round re-embodies
   the shallow production projections at three boundaries under
   upstream names with the exact control flow, and fixes the
   production deviations listed in COVERAGE.md round 55.
   48 bodies:
   - sandboxing/src/linux.rs (16): register_self_helper once-cell,
     seal metric outcome, pinned prepare gate (registered exe or
     alias, gate, saved-exe UTF-8), pinned rewrite (native_program
     cleared, /proc/self/exe, insert-at-2 flag order, attached-fd
     push order), seal state transition (other errors stay
     Pending and retry), bundle/route flag selection,
     LinuxSandboxMode::resolve, uses_legacy_landlock,
     ensure_supported_on_wsl1, profile JSON ambient_tmpdir
     insertion (serde_json Map key order), prepare argv insert
     order, transparent-tcp route gate, helper arg0 (Rust
     file_name + UTF-8), create_linux_sandbox_command_args;
   - sandboxing/src/linux_policy.rs (13): LinuxBinding::for_policy,
     needs_encoding, linux_helper_permissions (root encoding,
     full-read denied-restriction rule, legacy equivalence check
     even without a ceiling), bind_linux_policy_environment
     ceiling/check-legacy decisions, bind_linux_paths tmpdir and
     deny-glob arms (lexical absolutize, config-text validation,
     glob-directory validation), implicit tmpdir root filter,
     home_relative_suffix, validate_config_path_text,
     validate_glob_directory;
   - execpolicy sandbox_migration + execpolicycheck (12):
     should_remove_rule, strip_banned_allow_rules,
     parse_json_string_array (serde Vec<String> strictness),
     prefix_rule_migration one-shot decision, clean_rules_file
     decision, write_migration_marker decision, marker filename,
     format_matches_json, decision max, load_policies order and
     error wording, check run decision;
   - guardian boundary (7): check_environment_id byte limit,
     executor_permissions without the id check (upstream
     allowance, kept), host denied globs unsorted vs executor
     sorted/deduped, escalated-exec stamp scope, feedback status
     table, feedback bounded buffer exact cap, score
     authorization field equality.
   Host effects enter as injected inputs: the seal closure, gate,
   route-report open, otel presence, legacy-grants comparison,
   filesystem reads/writes.  Upstream allowances kept exactly,
   never tightened: executor guardian permissions skip the
   environment-id bound, a failed seal with a non-InvalidData/
   Unsupported error retries on the next launch, host denied
   globs keep policy order, and --transparent-tcp without a
   managed route emits nothing.  platform_verified = false.
   ococ overlap registered only: no ococ guardian/bwrap/
   execpolicy launch-boundary code. *)

let platform_verified = false
let deepened_count = 48

module L = Codex_sandbox_launch
module I = Codex_sandbox_integrity
module E = Codex_execpolicy
module Mig = Codex_execpolicy_check_migration
module G = Codex_guardian_host_decision_runtime_semantics
module Fb = Codex_guardian_reviewer_outcome_evidence_semantics

(* ================= sandboxing/src/linux.rs ================= *)

type sealed_bwrap_state = L.sealed_bwrap_state =
  | Sealed_pending
  | Sealed_ready of int option
  | Sealed_rejected
  | Sealed_unsupported

type self_helper = {
  helper_exe : string;
  helper_alias : string option;
  mutable helper_sealed : sealed_bwrap_state;
  mutable helper_route_fd : int option;
}

(* OnceLock<SelfHelper>: the first registration wins, later
   registrations are dropped without replacing the seal closure. *)
type self_helper_registry = { mutable registered : self_helper option }

let self_helper_registry_new () = { registered = None }

let register_self_helper registry ~exe ~alias =
  match registry.registered with
  | Some _ -> false
  | None ->
      registry.registered <-
        Some
          { helper_exe = exe;
            helper_alias = alias;
            helper_sealed = Sealed_pending;
            helper_route_fd = None };
      true

(* Seal metric: recorded only for sealed/unsupported/error, never
   for Ok(None) (no bundle configured). *)
let seal_metric_name = L.pinned_seal_metric
let seal_metric_outcome = L.pinned_seal_outcome
let pinned_gate_name = L.pinned_gate

type pinned_exec = {
  mutable pinned_command : string list;
  mutable pinned_native_program : string option;
  mutable pinned_attached_fds : int list;
}

(* pinned::prepare: no-op unless a helper is registered, the exe
   matches the registered exe or its alias, the gate is enabled,
   and the saved exe is valid UTF-8.  The seal runs at most until
   it settles; route-report fd attaches only when otel is present
   and opening the report channel succeeds (cached afterwards). *)
let pinned_prepare registry ~exe ~gate_enabled ~seal ~otel_present
    ~open_route_report exec =
  match registry.registered with
  | None -> `Skipped_unregistered
  | Some helper ->
      if
        (helper.helper_exe <> exe && helper.helper_alias <> Some exe)
        || not (gate_enabled ())
      then `Skipped_gate
      else if not (L.path_is_valid_utf8 helper.helper_exe) then
        `Skipped_non_utf8
      else begin
        exec.pinned_native_program <- None;
        (match exec.pinned_command with
         | [] -> ()
         | _program :: rest ->
             exec.pinned_command <-
               "/proc/self/exe"
               :: Printf.sprintf "--pin-inner-helper-with-fallback=%s"
                    helper.helper_exe
               :: rest);
        (match helper.helper_sealed with
         | Sealed_pending ->
             helper.helper_sealed <- L.pinned_seal_transition (seal ())
         | Sealed_ready _ | Sealed_rejected | Sealed_unsupported -> ());
        let insert_at_2 flag =
          match exec.pinned_command with
          | a :: b :: rest -> exec.pinned_command <- a :: b :: flag :: rest
          | command -> exec.pinned_command <- command @ [ flag ]
        in
        (match helper.helper_sealed with
         | Sealed_ready (Some fd) ->
             exec.pinned_attached_fds <- exec.pinned_attached_fds @ [ fd ];
             insert_at_2 (Printf.sprintf "--bundled-bwrap-fd=%d" fd)
         | Sealed_unsupported -> insert_at_2 "--allow-unsealed-bwrap"
         | Sealed_rejected -> insert_at_2 "--bundled-bwrap-rejected"
         | Sealed_pending | Sealed_ready None -> ());
        if otel_present then begin
          let route_fd =
            match helper.helper_route_fd with
            | Some fd -> Some fd
            | None -> (
                match open_route_report () with
                | Ok fd ->
                    helper.helper_route_fd <- Some fd;
                    Some fd
                | Error _ -> None)
          in
          match route_fd with
          | Some fd ->
              exec.pinned_attached_fds <- exec.pinned_attached_fds @ [ fd ];
              insert_at_2 (Printf.sprintf "--inner-route-fd=%d" fd)
          | None -> ()
        end;
        `Rewritten
      end

let seal_state_transition = L.pinned_seal_transition

let bundle_flag_of_state = function
  | Sealed_ready (Some fd) -> Some (Printf.sprintf "--bundled-bwrap-fd=%d" fd)
  | Sealed_unsupported -> Some "--allow-unsealed-bwrap"
  | Sealed_rejected -> Some "--bundled-bwrap-rejected"
  | Sealed_pending | Sealed_ready None -> None

let route_report_flag fd = Printf.sprintf "--inner-route-fd=%d" fd

(* Attached fds push bundle-first even though the route flag is
   inserted ahead of the bundle flag in argv. *)
let attached_fds_order = L.pinned_prepare

type linux_sandbox_mode = L.linux_sandbox_mode =
  | Bubblewrap_mode of { managed_network_json : string option }
  | Legacy_landlock_mode

let uses_legacy_landlock = L.uses_legacy_landlock
let linux_sandbox_mode_resolve = L.linux_sandbox_mode_resolve
let ensure_supported_on_wsl1 = L.linux_mode_ensure_supported_on_wsl1

(* Profile JSON with an implicit tmpdir root: serde_json::to_value
   then json["ambient_tmpdir"] = tmpdir.  The default serde_json
   Map is a BTreeMap, so keys render sorted; an existing
   ambient_tmpdir key is replaced.  Fields are (key, raw JSON). *)
let profile_json_with_ambient_tmpdir fields tmpdir =
  let fields =
    ("ambient_tmpdir", E.json_string tmpdir)
    :: List.filter (fun (key, _) -> key <> "ambient_tmpdir") fields
  in
  let fields =
    List.sort (fun (a, _) (b, _) -> String.compare a b) fields
  in
  "{"
  ^ String.concat ","
      (List.map (fun (key, raw) -> E.json_string key ^ ":" ^ raw) fields)
  ^ "}"

let transparent_tcp_emitted = L.transparent_tcp_emitted
let linux_helper_arg0 = L.linux_helper_arg0
let rust_file_name = L.rust_file_name
let create_linux_sandbox_command_args = L.create_linux_sandbox_command_args

(* Linux::prepare argv assembly with the route-aware transparent
   gate: feature flags insert at the front in upstream order, so
   transparent-tcp ends up outermost, then inherit-pid-namespace,
   then expected-cwd-identity. *)
let linux_prepare_argv ~sandbox_exe ~command ~command_cwd
    ~permission_profile_json ~sandbox_policy_cwd ~mode ~bound_cwd_identity
    ~inherit_pid_namespace ~route_transparent_tcp ~manager_transparent_tcp =
  L.linux_prepare_argv ~sandbox_exe ~command ~command_cwd
    ~permission_profile_json ~sandbox_policy_cwd ~mode ~bound_cwd_identity
    ~inherit_pid_namespace
    ~transparent_tcp:
      (transparent_tcp_emitted ~route_transparent_tcp
         ~manager_transparent_tcp)

(* ================= sandboxing/src/linux_policy.rs ================= *)

type fs_entry = L.fs_entry = { path : L.fs_path; access : L.access }
type linux_binding = L.linux_binding

let binding_for_policy = L.linux_binding_for_policy
let binding_needs_encoding = L.linux_binding_needs_encoding
let linux_helper_permissions = L.linux_helper_encode_entries
let bind_linux_policy_environment = L.bind_linux_policy_environment
let bind_linux_paths = L.bind_linux_paths
let home_relative_suffix = L.home_relative_suffix
let validate_config_path_text = L.validate_config_path_text_posix
let validate_glob_directory = L.validate_glob_directory_posix
let resolve_bound_path = L.resolve_bound_path
let legacy_grants_changed_message = L.linux_legacy_grants_changed

(* bind_linux_policy_environment decisions, factored: the ceiling
   exists only when :tmpdir binds and the original policy is not
   already full-write; Read when already full-read, else Deny. *)
let full_disk_access_ceiling ~binds_tmpdir policy =
  if (not binds_tmpdir) || L.has_full_disk_write_access policy then None
  else if L.has_full_disk_read_access policy then Some I.Read
  else Some I.Deny

(* check_legacy: legacy landlock plus a :tmpdir bind or a
   home-relative deny glob. *)
let check_legacy_decision ~legacy_landlock ~binds_tmpdir entries =
  legacy_landlock
  && (binds_tmpdir
      || List.exists
           (fun (entry : fs_entry) ->
             match entry.path with
             | L.Fs_glob pattern ->
                 entry.access = I.Deny && home_relative_suffix pattern <> None
             | _ -> false)
           entries)

(* A binding is returned only when something actually bound. *)
let binding_returned ~ceiling ~check_legacy ~command_cwd_bound
    ~implicit_tmpdir_root =
  ceiling <> None || check_legacy || command_cwd_bound <> None
  || implicit_tmpdir_root <> None

(* ================= execpolicy migration + check ================= *)

let migration_marker_filename = Mig.migration_marker_filename
let parse_json_string_array = Mig.parse_json_string_array
let should_remove_rule = Mig.should_remove_rule
let strip_banned_allow_rules = Mig.strip_banned_allow_rules
let format_matches_json = Mig.format_matches_json
let load_policies = Mig.load_policies

(* Decision Ord is declaration order Allow < Prompt < PromptUser
   < Forbidden; format_matches_json reports the maximum, omitted
   when nothing matched. *)
let decision_max matched_rules =
  List.fold_left
    (fun acc m ->
      let d = E.rule_match_decision m in
      match acc with
      | None -> Some d
      | Some current -> if E.decision_rank d > E.decision_rank current
          then Some d else acc)
    None matched_rules

(* prefix_rule_migration decision: marker present is a no-op;
   otherwise clean then write the marker, errors in that order. *)
let migration_decision ~marker_exists ~clean_result ~marker_result =
  if marker_exists then Ok `Already_migrated
  else
    match clean_result with
    | Error _ as error -> error
    | Ok () -> (
        match marker_result with
        | Error _ as error -> error
        | Ok () -> Ok `Migrated)

(* clean_rules_file decision: missing file Ok, unchanged Ok
   without opening for write, changed rewrites in place. *)
let clean_rules_decision ~read_result ~contents ~banned_prefixes =
  match read_result with
  | Error "not-found" -> `Missing_ok
  | Error message -> `Propagate message
  | Ok () ->
      if strip_banned_allow_rules contents banned_prefixes = contents then
        `Unchanged
      else `Rewrite_in_place

(* write_migration_marker: create_dir_all then noclobber persist;
   AlreadyExists is Ok. *)
let marker_write_decision = function
  | Ok () -> `Written
  | Error "already-exists" -> `Already_exists_ok
  | Error message -> `Propagate message

let marker_contents = "v1\n"

(* ExecPolicyCheckCommand::run: load, match with no heuristics
   fallback, render. *)
let check_run_decision ~load_result ~matched_rules ~pretty =
  match load_result with
  | Error _ as error -> error
  | Ok () -> Ok (format_matches_json matched_rules ~pretty)

(* ================= guardian boundary ================= *)

let max_environment_id_bytes = G.max_guardian_environment_id_bytes
let check_environment_id = G.check_environment_id
let host_permissions = G.host_permissions
let executor_permissions = G.executor_permissions
let for_mcp_environment = G.for_mcp_environment

(* Feedback status table entry points (ext/guardian-reviewer
   feedback.rs): disabled/ephemeral and Allow/StaleAuthorization
   select nothing. *)
let feedback_for_outcome = Fb.failed_review_feedback_for_outcome
let feedback_max_record_bytes = Fb.max_record_bytes
let feedback_bounded_write = Fb.bounded_buffer_write
let feedback_bounded_buffer_new = Fb.bounded_buffer_new

(* ScoreAuthorization equality is field-for-field, environments
   in order, model by value. *)
let score_authorization_equal (a : G.score_authorization)
    (b : G.score_authorization) =
  a = b

(* ================= negative / constraint probes ================= *)

type probe = { probe_name : string; probe_passed : bool }

let entry path access : fs_entry = { path; access }
let root_entry access = entry (L.Fs_special L.Root) access

let binding ?(ceiling = None) ?(original_legacy = None) () : linux_binding =
  { L.command_cwd = None;
    ceiling;
    implicit_tmpdir_root = None;
    original_legacy }

let restricted entries : L.fs_policy =
  { L.kind = L.Restricted; entries; glob_scan_max_depth = None }

let negative_probes =
  let registry = self_helper_registry_new () in
  let first_registered =
    register_self_helper registry ~exe:"/opt/codex" ~alias:(Some "/opt/alias")
  in
  let second_registered =
    register_self_helper registry ~exe:"/other" ~alias:None
  in
  let exec =
    { pinned_command = [ "/opt/codex"; "--sandbox-policy-cwd"; "/ws" ];
      pinned_native_program = Some "/opt/codex";
      pinned_attached_fds = [] }
  in
  let seal_calls = ref 0 in
  let rewritten =
    pinned_prepare registry ~exe:"/opt/alias" ~gate_enabled:(fun () -> true)
      ~seal:(fun () ->
        incr seal_calls;
        Ok (Some 7))
      ~otel_present:true ~open_route_report:(fun () -> Ok 9) exec
  in
  let retry_registry = self_helper_registry_new () in
  ignore (register_self_helper retry_registry ~exe:"/opt/codex" ~alias:None);
  let retry_exec =
    { pinned_command = [ "/opt/codex"; "arg" ];
      pinned_native_program = Some "/opt/codex";
      pinned_attached_fds = [] }
  in
  let retry_seals = ref 0 in
  let retry_first =
    pinned_prepare retry_registry ~exe:"/opt/codex"
      ~gate_enabled:(fun () -> true)
      ~seal:(fun () ->
        incr retry_seals;
        Error `Other)
      ~otel_present:false ~open_route_report:(fun () -> Error "none")
      retry_exec
  in
  let retry_second =
    pinned_prepare retry_registry ~exe:"/opt/codex"
      ~gate_enabled:(fun () -> true)
      ~seal:(fun () ->
        incr retry_seals;
        Error `Invalid_data)
      ~otel_present:false ~open_route_report:(fun () -> Error "none")
      retry_exec
  in
  let gate_exec =
    { pinned_command = [ "/opt/codex"; "arg" ];
      pinned_native_program = Some "/opt/codex";
      pinned_attached_fds = [] }
  in
  let gate_skipped =
    pinned_prepare registry ~exe:"/opt/codex" ~gate_enabled:(fun () -> false)
      ~seal:(fun () -> Ok None) ~otel_present:true
      ~open_route_report:(fun () -> Ok 3) gate_exec
  in
  let profile =
    { G.ppp_id = "p";
      ppp_unreadable_roots_with_cwd = (fun _ -> [ "/b"; "/a"; "/a" ]);
      ppp_unreadable_globs_with_cwd = (fun _ -> [ "z/**"; "a/**"; "z/**" ]);
      ppp_unreadable_roots_with_context = (fun _ -> Ok [ "/b"; "/a"; "/a" ]);
      ppp_unreadable_globs_with_context =
        (fun _ -> Ok [ "z/**"; "a/**"; "z/**" ]) }
  in
  let long_id = String.make 257 'x' in
  let feedback_settings =
    { Fb.settings_enabled = true; settings_ephemeral = false }
  in
  let response outcome =
    { Fb.response_raw = "{}";
      response_assessment =
        Ok
          { Codex_guardian_review.risk_level = Codex_guardian_review.Low;
            user_authorization = Codex_guardian_review.Auth_unknown;
            outcome;
            rationale = "" };
      response_inference = None;
      response_truncated = None;
      response_recovered_denial = false }
  in
  let feedback_status outcome =
    Option.map
      (fun feedback -> feedback.Fb.feedback_status)
      (feedback_for_outcome outcome feedback_settings)
  in
  let cap_buffer = feedback_bounded_buffer_new () in
  [ { probe_name = "register-self-helper-first-wins";
      probe_passed = first_registered && not second_registered };
    { probe_name = "pinned-prepare-alias-rewrite";
      probe_passed =
        rewritten = `Rewritten
        && exec.pinned_command
           = [ "/proc/self/exe";
               "--pin-inner-helper-with-fallback=/opt/codex";
               "--inner-route-fd=9"; "--bundled-bwrap-fd=7";
               "--sandbox-policy-cwd"; "/ws" ]
        && exec.pinned_attached_fds = [ 7; 9 ]
        && exec.pinned_native_program = None && !seal_calls = 1 };
    { probe_name = "pinned-seal-other-error-retries";
      probe_passed =
        retry_first = `Rewritten && retry_second = `Rewritten
        && !retry_seals = 2
        && List.mem "--bundled-bwrap-rejected" retry_exec.pinned_command };
    { probe_name = "pinned-gate-off-skips";
      probe_passed =
        gate_skipped = `Skipped_gate
        && gate_exec.pinned_command = [ "/opt/codex"; "arg" ]
        && gate_exec.pinned_native_program = Some "/opt/codex" };
    { probe_name = "seal-metric-outcomes";
      probe_passed =
        seal_metric_outcome (Ok (Some 1)) = Some "sealed"
        && seal_metric_outcome (Ok None) = None
        && seal_metric_outcome (Error `Unsupported) = Some "unsupported"
        && seal_metric_outcome (Error `Other) = Some "error"
        && seal_metric_name = "codex.linux_sandbox.bwrap_seal.duration"
        && pinned_gate_name = "codex_linux_pin_sandbox_helpers" };
    { probe_name = "seal-transition-table";
      probe_passed =
        seal_state_transition (Ok (Some 5)) = Sealed_ready (Some 5)
        && seal_state_transition (Error `Invalid_data) = Sealed_rejected
        && seal_state_transition (Error `Unsupported) = Sealed_unsupported
        && seal_state_transition (Error `Other) = Sealed_pending };
    { probe_name = "legacy-landlock-managed-network-wins";
      probe_passed =
        uses_legacy_landlock ~requested:true ~enforce_managed_network:true
        = false
        && uses_legacy_landlock ~requested:true
             ~enforce_managed_network:false
        && linux_sandbox_mode_resolve ~use_legacy_landlock:true
             ~managed_network_json:(Some "{}")
           = Bubblewrap_mode { managed_network_json = Some "{}" } };
    { probe_name = "wsl1-full-write-bubblewrap-allowed";
      probe_passed =
        ensure_supported_on_wsl1
          (Bubblewrap_mode { managed_network_json = None })
          (restricted [ root_entry I.Write ])
        = Ok ()
        && ensure_supported_on_wsl1
             (Bubblewrap_mode { managed_network_json = Some "{}" })
             (restricted [ root_entry I.Write ])
           <> Ok ()
        && ensure_supported_on_wsl1 Legacy_landlock_mode (restricted [])
           = Ok () };
    { probe_name = "ambient-tmpdir-sorted-keys-replaced";
      probe_passed =
        profile_json_with_ambient_tmpdir
          [ ("type", "\"workspace-write\"");
            ("ambient_tmpdir", "\"/old\"");
            ("network", "false") ]
          "/tmp/x"
        = "{\"ambient_tmpdir\":\"/tmp/x\",\"network\":false,\"type\":\
           \"workspace-write\"}" };
    { probe_name = "transparent-tcp-needs-route";
      probe_passed =
        transparent_tcp_emitted ~route_transparent_tcp:None
          ~manager_transparent_tcp:true
        = false
        && transparent_tcp_emitted ~route_transparent_tcp:(Some false)
             ~manager_transparent_tcp:true
        && transparent_tcp_emitted ~route_transparent_tcp:(Some true)
             ~manager_transparent_tcp:false
        && not
             (transparent_tcp_emitted ~route_transparent_tcp:(Some false)
                ~manager_transparent_tcp:false) };
    { probe_name = "helper-arg0-file-name-semantics";
      probe_passed =
        linux_helper_arg0 "/opt/codex-linux-sandbox/."
        = "/opt/codex-linux-sandbox/."
        && linux_helper_arg0 "/opt/codex-linux-sandbox/"
           = "/opt/codex-linux-sandbox/"
        && linux_helper_arg0 "/opt/codex-linux-sandbox/.."
           = "codex-linux-sandbox"
        && linux_helper_arg0 "/" = "codex-linux-sandbox"
        && linux_helper_arg0 "/opt/other" = "codex-linux-sandbox"
        && linux_helper_arg0 "/opt/\xff/codex-linux-sandbox"
           = "codex-linux-sandbox" };
    { probe_name = "prepare-argv-insert-order";
      probe_passed =
        (match
           linux_prepare_argv ~sandbox_exe:(Some "/opt/codex")
             ~command:[ "/bin/true" ] ~command_cwd:"/ws"
             ~permission_profile_json:"{}" ~sandbox_policy_cwd:"/ws"
             ~mode:(Bubblewrap_mode { managed_network_json = None })
             ~bound_cwd_identity:(Some "1:2") ~inherit_pid_namespace:true
             ~route_transparent_tcp:(Some false)
             ~manager_transparent_tcp:true
         with
         | Ok (argv, arg0) ->
             argv
             = [ "/opt/codex"; "--transparent-tcp";
                 "--inherit-pid-namespace"; "--expected-cwd-identity=1:2";
                 "--sandbox-policy-cwd"; "/ws"; "--command-cwd"; "/ws";
                 "--permission-profile"; "{}"; "--"; "/bin/true" ]
             && arg0 = "codex-linux-sandbox"
         | Error _ -> false) };
    { probe_name = "binding-for-policy-ceiling-filter";
      probe_passed =
        (binding_for_policy (binding ~ceiling:(Some I.Read) ())
           (restricted [ root_entry I.Read ]))
          .ceiling
        = None
        && (binding_for_policy (binding ~ceiling:(Some I.Read) ())
              (restricted [ root_entry I.Write ]))
             .ceiling
           = Some I.Read
        && (binding_for_policy (binding ~ceiling:(Some I.Deny) ())
              (restricted [ root_entry I.Read ]))
             .ceiling
           = Some I.Deny };
    { probe_name = "encode-full-read-appends-root-read";
      probe_passed =
        linux_helper_permissions [ root_entry I.Write ]
          (Some (binding ~ceiling:(Some I.Read) ()))
          ~legacy_equivalent:(fun _ _ -> Ok true)
        = Ok
            (Some
               [ entry (L.Fs_path "/") I.Write;
                 entry (L.Fs_special L.Root) I.Read ]) };
    { probe_name = "encode-denied-read-no-root-append";
      probe_passed =
        linux_helper_permissions
          [ root_entry I.Write;
            entry (L.Fs_path "/secret") I.Deny ]
          (Some (binding ~ceiling:(Some I.Read) ()))
          ~legacy_equivalent:(fun _ _ -> Ok true)
        = Ok
            (Some
               [ entry (L.Fs_path "/") I.Write;
                 entry (L.Fs_path "/secret") I.Deny ]) };
    { probe_name = "encode-deny-ceiling-no-root-append";
      probe_passed =
        linux_helper_permissions [ root_entry I.Read ]
          (Some (binding ~ceiling:(Some I.Deny) ()))
          ~legacy_equivalent:(fun _ _ -> Ok true)
        = Ok (Some [ entry (L.Fs_path "/") I.Read ]) };
    { probe_name = "legacy-check-runs-without-ceiling";
      probe_passed =
        linux_helper_permissions [ root_entry I.Read ]
          (Some
             (binding ~original_legacy:(Some [ root_entry I.Read ]) ()))
          ~legacy_equivalent:(fun _ _ -> Ok false)
        = Error legacy_grants_changed_message
        && linux_helper_permissions [ root_entry I.Read ]
             (Some
                (binding ~original_legacy:(Some [ root_entry I.Read ]) ()))
             ~legacy_equivalent:(fun _ _ -> Ok true)
           = Ok None };
    { probe_name = "encode-no-binding-no-legacy";
      probe_passed =
        linux_helper_permissions [ root_entry I.Read ] None
          ~legacy_equivalent:(fun _ _ -> Ok false)
        = Ok None
        && linux_helper_permissions [ root_entry I.Read ]
             (Some (binding ()))
             ~legacy_equivalent:(fun _ _ -> Ok false)
           = Ok None };
    { probe_name = "ceiling-decision-table";
      probe_passed =
        full_disk_access_ceiling ~binds_tmpdir:false (restricted [])
        = None
        && full_disk_access_ceiling ~binds_tmpdir:true
             (restricted [ root_entry I.Write ])
           = None
        && full_disk_access_ceiling ~binds_tmpdir:true
             (restricted [ root_entry I.Read ])
           = Some I.Read
        && full_disk_access_ceiling ~binds_tmpdir:true (restricted [])
           = Some I.Deny };
    { probe_name = "check-legacy-decision";
      probe_passed =
        check_legacy_decision ~legacy_landlock:true ~binds_tmpdir:true []
        && check_legacy_decision ~legacy_landlock:true ~binds_tmpdir:false
             [ entry (L.Fs_glob "~/secret/**") I.Deny ]
        && not
             (check_legacy_decision ~legacy_landlock:true
                ~binds_tmpdir:false
                [ entry (L.Fs_glob "~/secret/**") I.Read ])
        && not
             (check_legacy_decision ~legacy_landlock:false
                ~binds_tmpdir:true []) };
    { probe_name = "bind-tmpdir-normalizes";
      probe_passed =
        (match
           bind_linux_paths
             [ entry (L.Fs_special L.Tmpdir) I.Write ]
             ~command_cwd:"/ws" ~env:[ ("TMPDIR", "/a//b/../c/./d") ]
             ~policy_cwd:"/ws" ~home:(Some "/home/u")
         with
         | Ok ([ bound ], _, implicit) ->
             bound.path = L.Fs_path "/a/c/d" && implicit = Some "/a/c/d"
         | _ -> false) };
    { probe_name = "bind-tmpdir-relative-normalizes";
      probe_passed =
        (match
           bind_linux_paths
             [ entry (L.Fs_special L.Tmpdir) I.Write ]
             ~command_cwd:"/" ~env:[ ("TMPDIR", "../tmp/../x") ]
             ~policy_cwd:"/ws" ~home:None
         with
         | Ok ([ bound ], _, _) -> bound.path = L.Fs_path "/x"
         | _ -> false) };
    { probe_name = "bind-tmpdir-nul-rejected";
      probe_passed =
        (match
           bind_linux_paths
             [ entry (L.Fs_special L.Tmpdir) I.Write ]
             ~command_cwd:"/ws" ~env:[ ("TMPDIR", "/tmp/\x00x") ]
             ~policy_cwd:"/ws" ~home:None
         with
         | Error message ->
             String.length message > 0
             && L.validate_config_path_text_posix "/tmp/\x00x" <> Ok ()
         | Ok _ -> false) };
    { probe_name = "bind-glob-home-metachar-rejected";
      probe_passed =
        (match
           bind_linux_paths
             [ entry (L.Fs_glob "~/secret/**") I.Deny ]
             ~command_cwd:"/ws"
             ~env:[ ("HOME", "/home/u[1]") ]
             ~policy_cwd:"/ws" ~home:None
         with
         | Error _ -> true
         | Ok _ -> false)
        && (match validate_glob_directory "/home/u\\x" with
            | Error _ -> true
            | Ok _ -> false)
        && validate_glob_directory "/home/u" = Ok "/home/u" };
    { probe_name = "bind-glob-normalizes";
      probe_passed =
        (match
           bind_linux_paths
             [ entry (L.Fs_glob "~/a/../secret/**") I.Deny ]
             ~command_cwd:"/ws" ~env:[ ("HOME", "/home/u") ]
             ~policy_cwd:"/ws" ~home:None
         with
         | Ok ([ bound ], _, _) ->
             bound.path = L.Fs_glob "/home/u/secret/**"
         | _ -> false) };
    { probe_name = "bind-implicit-filter-normalized-grant";
      probe_passed =
        (match
           bind_linux_paths
             [ entry (L.Fs_special L.Tmpdir) I.Write;
               entry (L.Fs_path "/a/c") I.Write ]
             ~command_cwd:"/ws" ~env:[ ("TMPDIR", "/a/b/../c") ]
             ~policy_cwd:"/ws" ~home:None
         with
         | Ok (_, _, implicit) -> implicit = None
         | Error _ -> false) };
    { probe_name = "home-relative-suffix-forms";
      probe_passed =
        home_relative_suffix "~" = Some ""
        && home_relative_suffix "~/x" = Some "/x"
        && home_relative_suffix "~someone/x" = None
        && home_relative_suffix "/~/x" = None };
    { probe_name = "migration-json-tab-whitespace";
      probe_passed =
        should_remove_rule
          "prefix_rule(pattern=[\"git\",\t\"push\"], decision=\"allow\")\n"
          [ [ "git"; "push" ] ] };
    { probe_name = "migration-json-unicode-escape";
      probe_passed =
        should_remove_rule
          "prefix_rule(pattern=[\"\\u0067it\"], decision=\"allow\")"
          [ [ "git" ] ]
        && parse_json_string_array "[\"\\ud83d\\ude00\"]"
           = Some [ "\xf0\x9f\x98\x80" ] };
    { probe_name = "migration-json-trailing-comma-kept";
      probe_passed =
        not
          (should_remove_rule
             "prefix_rule(pattern=[\"git\",], decision=\"allow\")"
             [ [ "git" ] ])
        && parse_json_string_array "[\"git\" \"push\"]" = None
        && parse_json_string_array "[\"git\"] garbage" = None
        && parse_json_string_array "[1]" = None };
    { probe_name = "migration-json-lone-surrogate-kept";
      probe_passed =
        parse_json_string_array "[\"\\ud800\"]" = None
        && parse_json_string_array "[\"\\udc00\"]" = None
        && parse_json_string_array "[\"a\\x\"]" = None
        && parse_json_string_array "[\"a\x01b\"]" = None };
    { probe_name = "migration-case-insensitive-ascii";
      probe_passed =
        should_remove_rule
          "prefix_rule(pattern=[\"GIT\", \"Push\"], decision=\"allow\")\r\n"
          [ [ "git"; "push" ] ]
        && not
             (should_remove_rule
                "prefix_rule(pattern=[\"git\"], decision=\"prompt\")"
                [ [ "git" ] ]) };
    { probe_name = "strip-banned-keeps-other-lines";
      probe_passed =
        strip_banned_allow_rules
          "prefix_rule(pattern=[\"rm\"], decision=\"allow\")\nkeep\n"
          [ [ "rm" ] ]
        = "keep\n"
        && marker_contents = "v1\n"
        && migration_marker_filename = ".sandbox_migration" };
    { probe_name = "migration-decision-order";
      probe_passed =
        migration_decision ~marker_exists:true ~clean_result:(Error "x")
          ~marker_result:(Error "y")
        = Ok `Already_migrated
        && migration_decision ~marker_exists:false
             ~clean_result:(Error "x") ~marker_result:(Ok ())
           = Error "x"
        && clean_rules_decision ~read_result:(Error "not-found")
             ~contents:"" ~banned_prefixes:[]
           = `Missing_ok
        && marker_write_decision (Error "already-exists")
           = `Already_exists_ok };
    { probe_name = "check-json-heuristics-tag";
      probe_passed =
        format_matches_json
          [ E.Heuristics_rule_match
              { command = [ "ls" ]; decision = E.Allow } ]
          ~pretty:false
        = "{\"matchedRules\":[{\"heuristicsRuleMatch\":{\"command\":\
           [\"ls\"],\"decision\":\"allow\"}}],\"decision\":\"allow\"}" };
    { probe_name = "check-json-pretty-nested";
      probe_passed =
        format_matches_json
          [ E.Prefix_rule_match
              { matched_prefix = [ "rm" ];
                decision = E.Forbidden;
                resolved_program = None;
                justification = Some "no" } ]
          ~pretty:true
        = "{\n  \"matchedRules\": [\n    {\n      \"prefixRuleMatch\": {\n\
          \        \"matchedPrefix\": [\n          \"rm\"\n        ],\n\
          \        \"decision\": \"forbidden\",\n        \"justification\": \
           \"no\"\n      }\n    }\n  ],\n  \"decision\": \"forbidden\"\n}" };
    { probe_name = "check-json-backspace-formfeed-escapes";
      probe_passed =
        format_matches_json
          [ E.Prefix_rule_match
              { matched_prefix = [ "a\x08\x0cb" ];
                decision = E.Allow;
                resolved_program = None;
                justification = None } ]
          ~pretty:false
        = "{\"matchedRules\":[{\"prefixRuleMatch\":{\"matchedPrefix\":\
           [\"a\\b\\fb\"],\"decision\":\"allow\"}}],\"decision\":\"allow\"}" };
    { probe_name = "decision-max-order";
      probe_passed =
        decision_max
          [ E.Heuristics_rule_match { command = []; decision = E.Allow };
            E.Heuristics_rule_match
              { command = []; decision = E.Prompt_user };
            E.Heuristics_rule_match { command = []; decision = E.Prompt } ]
        = Some E.Prompt_user
        && decision_max [] = None };
    { probe_name = "guardian-environment-id-byte-limit";
      probe_passed =
        check_environment_id (Some (String.make 256 'x')) = Ok ()
        && check_environment_id (Some long_id)
           = Error
               "approval environment id exceeds Guardian's 256-byte limit"
        && check_environment_id None = Ok () };
    { probe_name = "guardian-executor-skips-id-check";
      probe_passed =
        (match executor_permissions long_id profile "ctx" with
         | Ok permissions ->
             permissions.G.gpc_environment_id = Some long_id
         | Error _ -> false)
        && (match
              for_mcp_environment long_id
                { G.fssc_cwd = "/ws";
                  fssc_cwd_abs = Ok "/ws";
                  fssc_permissions = profile;
                  fssc_policy_context = "ctx" }
            with
            | Error _ -> true
            | Ok _ -> false) };
    { probe_name = "guardian-glob-sort-executor-only";
      probe_passed =
        (host_permissions (Some "local") profile "/ws").G.gpc_denied_globs
        = [ "z/**"; "a/**"; "z/**" ]
        && (match executor_permissions "remote" profile "ctx" with
            | Ok permissions ->
                permissions.G.gpc_denied_globs = [ "a/**"; "z/**" ]
                && permissions.G.gpc_denied_paths = [ "/b"; "/a"; "/a" ]
            | Error _ -> false) };
    { probe_name = "feedback-status-table";
      probe_passed =
        feedback_status
          (Fb.Session_completed
             (Ok (Some (response Codex_guardian_review.Allow))))
        = None
        && feedback_status
             (Fb.Session_completed
                (Ok (Some (response Codex_guardian_review.Deny))))
           = Some "denied"
        && feedback_status (Fb.Session_completed (Ok None))
           = Some "missing_decision"
        && feedback_status Fb.Session_timed_out = Some "timed_out"
        && feedback_status Fb.Session_aborted = Some "aborted"
        && feedback_status Fb.Session_stale_authorization = None
        && feedback_status Fb.Session_input_budget_exceeded
           = Some "failed" };
    { probe_name = "feedback-disabled-ephemeral-select-nothing";
      probe_passed =
        feedback_for_outcome Fb.Session_timed_out
          { Fb.settings_enabled = false; settings_ephemeral = false }
        = None
        && feedback_for_outcome Fb.Session_timed_out
             { Fb.settings_enabled = true; settings_ephemeral = true }
           = None };
    { probe_name = "feedback-bounded-exact-cap";
      probe_passed =
        feedback_bounded_write cap_buffer
          (String.make feedback_max_record_bytes 'x')
        = Ok feedback_max_record_bytes
        && feedback_bounded_write cap_buffer "y" <> Ok 1
        && feedback_max_record_bytes = 4 * 1024 * 1024 };
    { probe_name = "score-authorization-field-equality";
      probe_passed =
        (let permissions =
           { G.gpc_environment_id = Some "local";
             gpc_denied_paths = [];
             gpc_denied_globs = [];
             gpc_reviewing_escalated_exec = false }
         in
         let authorization : G.score_authorization =
           { G.sa_permissions = permissions;
             sa_settings = "s";
             sa_environments = [ "a"; "b" ];
             sa_local =
               { G.gav_id = "1"; gav_retained_context_complete = true };
             sa_review_context_revision = 3;
             sa_root = None;
             sa_root_review_context_revision = None;
             sa_model = Some "m" }
         in
         score_authorization_equal authorization authorization
         && not
              (score_authorization_equal authorization
                 { authorization with sa_environments = [ "b"; "a" ] })
         && not
              (score_authorization_equal authorization
                 { authorization with sa_model = None })) } ]

let negative_probes_pass =
  List.for_all (fun probe -> probe.probe_passed) negative_probes
