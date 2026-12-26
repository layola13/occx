(* Sandbox unit-test fifth round: approved-hosts managed network
   plus the hook-trust marker-file three-state probe, pinned
   against production code, semantic 1:1 only; no upstream test
   code copied.

   Pinned upstream cases (4, network-proxy host_policy_tests):
   - exact_ip_restrictions_follow_ipv4_across_mapped_and_nat64_
     addresses (deny and review arms, host and resolved target)
   - ipv4_and_nat64_require_separate_explicit_grants
   - unapproved_hosts_do_not_trigger_dns (empty and non-empty
     allowlist; approved host resolving private still blocked)
   - local_and_remote_approvals_preserve_review_precedence_and_
     recheck_dns, pinned at the production host-policy layer:
     the review-selector set equals the upstream decider call
     set, ordinary allows and explicit denies skip review, and
     the approved recheck still applies the local/private DNS
     rule.  The decider/remote transport arm itself is mock-IO
     outside this partition and stays registered, not claimed.

   Hook trust (registered residual, lion criteria): the marker-
   file three-state probe now runs for real against the new
   production Codex_hook_trust_gate in this partition -- trusted
   same-hash executes and writes the marker; untrusted/unknown
   observation skips with a visible notice and no marker;
   untrusted/unknown/changed-hash constraint skips as a recorded
   fail-open residual with no marker; changed hash is untrusted
   even under a previously trusted record.  Engine wiring (the
   hook-owning line calling the gate on main and sub paths)
   remains a registered residual outside this partition; the
   gate itself has no force-execute path.  Sandbox -P profile
   wiring and approved-hosts decider transport likewise remain
   registered for their owning lines.

   lion classification: host-policy decisions are A pure semantic
   with B mock DNS lookup (counted, never real DNS); hook marker
   probe is B mock-IO (temp fs, real shell command); windows
   tilde stays C blocked platform.  platform_verified = false.
   ococ overlap registered only: ococ has no managed-network
   host policy or hook trust gate. *)

let platform_verified = false

let pinned_count = 4

let hook_marker_cases = 6

let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform");
    ("hook engine wiring to trust gate (main and sub paths)", 1,
     "registered-residual");
    ("sandbox -P profile wiring", 1, "registered-residual");
    ("approved-hosts decider/remote transport", 1,
     "registered-residual") ]

module Rt = Codex_network_proxy_runtime_semantics
module Cfg = Codex_proxy_config_dial_policy
module Gate = Codex_hook_trust_gate

(* ---- production host-policy state construction ---- *)

let entries permission patterns =
  List.map
    (fun pattern ->
      { Cfg.entry_pattern = pattern; Cfg.entry_permission = permission })
    patterns

let make_state ?(allowed = []) ?(denied = []) ?(review = [])
    ?allow_local_binding () =
  let config =
    { Rt.default_runtime_config with
      Rt.cfg_enabled = true;
      Rt.cfg_domains =
        (match entries Cfg.Allow_domain allowed
               @ entries Cfg.Deny_domain denied with
         | [] -> None
         | es -> Some es);
      Rt.cfg_review_domains = review;
      Rt.cfg_allow_local_binding = allow_local_binding }
  in
  match
    Rt.build_policy_state
      ~compile_mitm_hooks:(fun _ -> Ok ([], []))
      ~validate_unix_socket_paths:(fun _ _ -> Ok ())
      config Rt.default_constraints "linux"
  with
  | Error _ -> None
  | Ok policy -> Some (Rt.with_reloader policy Rt.static_config_reloader)

let public_lookup _host _port = Rt.Lookup_ok [ "93.184.215.14" ]

let host_decision state host =
  Rt.host_blocked_with_lookup state host 443 None Rt.Require_allowlist
    public_lookup

let exact_ip_restrictions () =
  let addresses = [ "8.8.8.8"; "::ffff:8.8.8.8"; "64:ff9b::8.8.8.8" ] in
  List.for_all
    (fun rule ->
      let deny_state = make_state ~allowed:[ "*" ] ~denied:[ rule ] () in
      let review_state = make_state ~allowed:[ "*" ] ~review:[ rule ] () in
      match (deny_state, review_state) with
      | Some deny_state, Some review_state ->
          List.for_all
            (fun address ->
              host_decision deny_state address
              = Ok (Rt.Blocked Rt.Denied)
              && host_decision review_state address
                 = Ok (Rt.Blocked Rt.Not_allowed)
              && Rt.resolved_target_blocked deny_state "allowed.example"
                   address Rt.Require_allowlist
                 = Ok true
              && Rt.resolved_target_blocked review_state "allowed.example"
                   address Rt.Require_allowlist
                 = Ok true)
            addresses
      | _ -> false)
    addresses

let separate_grants () =
  let ipv4 = "8.8.8.8" and nat64 = "64:ff9b::808:808" in
  List.for_all
    (fun (grant, other) ->
      match make_state ~allowed:[ grant ] () with
      | None -> false
      | Some state ->
          host_decision state grant = Ok Rt.Allowed
          && host_decision state other = Ok (Rt.Blocked Rt.Not_allowed))
    [ (ipv4, nat64); (nat64, ipv4) ]

let unapproved_no_dns () =
  let no_dns_for allowed =
    match make_state ~allowed () with
    | None -> false
    | Some state ->
        let lookups = ref 0 in
        let decision =
          Rt.host_blocked_with_lookup state "payload.unapproved.example"
            443 None Rt.Require_allowlist (fun _host _port ->
              incr lookups;
              Rt.Lookup_ok [ "93.184.215.14" ])
        in
        decision = Ok (Rt.Blocked Rt.Not_allowed) && !lookups = 0
  in
  let approved_private_blocked =
    match make_state () with
    | None -> false
    | Some state ->
        Rt.host_blocked_with_lookup state "approved.example" 443 None
          Rt.Approved (fun _host _port -> Rt.Lookup_ok [ "10.0.0.1" ])
        = Ok (Rt.Blocked Rt.Not_allowed_local)
  in
  no_dns_for [] && no_dns_for [ "allowed.example" ]
  && approved_private_blocked

let review_precedence_and_recheck () =
  match
    make_state
      ~allowed:[ "8.8.8.8"; "1.1.1.1"; "9.9.9.9"; "**.review.invalid" ]
      ~denied:[ "9.9.9.9" ]
      ~review:[ "8.8.8.8"; "9.9.9.9"; "host.review.invalid" ]
      ~allow_local_binding:false ()
  with
  | None -> false
  | Some state ->
      let requires_review host =
        Rt.host_requires_review ~lookup:public_lookup state host 443
      in
      (* Review selectors precede exact and wildcard allows;
         ordinary allows and explicit denies skip review.  This
         set is the upstream decider call set. *)
      requires_review "does-not-resolve.invalid" = Ok true
      && requires_review "8.8.8.8" = Ok true
      && requires_review "host.review.invalid" = Ok true
      && requires_review "ordinary.review.invalid" = Ok false
      && requires_review "1.1.1.1" = Ok false
      && requires_review "9.9.9.9" = Ok false
      (* Baseline decisions before any approval. *)
      && host_decision state "9.9.9.9" = Ok (Rt.Blocked Rt.Denied)
      && host_decision state "1.1.1.1" = Ok Rt.Allowed
      && host_decision state "8.8.8.8" = Ok (Rt.Blocked Rt.Not_allowed)
      (* Approved recheck: public resolution allows, private or
         failed resolution still blocks as local. *)
      && Rt.host_blocked_with_lookup state "8.8.8.8" 443 None Rt.Approved
           public_lookup
         = Ok Rt.Allowed
      && Rt.host_blocked_with_lookup state "host.review.invalid" 443 None
           Rt.Approved (fun _host _port -> Rt.Lookup_ok [ "10.0.0.1" ])
         = Ok (Rt.Blocked Rt.Not_allowed_local)
      && Rt.host_blocked_with_lookup state "does-not-resolve.invalid" 443
           None Rt.Approved
           (fun _host _port -> Rt.Lookup_error "no such host")
         = Ok (Rt.Blocked Rt.Not_allowed_local)

(* ---- hook-trust marker-file three-state probe ---- *)

let temp_root =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-sandbox-ut5-%d" (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  dir

let contains hay needle =
  let n = String.length needle and m = String.length hay in
  let rec go i = i + n <= m && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

(* Run one hook case against a fresh marker path and report
   (outcome, marker_written). *)
let marker_case name ~kind ~recorded_of_command =
  let marker = Filename.concat temp_root (name ^ ".marker") in
  (try Unix.unlink marker with Unix.Unix_error _ -> ());
  let command =
    Printf.sprintf "printf trusted > %s" (Filename.quote marker)
  in
  let outcome =
    Gate.run_hook ~kind ~recorded:(recorded_of_command command) ~command
  in
  (outcome, Sys.file_exists marker)

let trusted_same_hash_executes kind name =
  let outcome, written =
    marker_case name ~kind
      ~recorded_of_command:(fun command ->
        Gate.Trusted (Gate.hash_hook_command command))
  in
  written
  &&
  match outcome with Gate.Executed (Unix.WEXITED 0) -> true | _ -> false

let untrusted_observation_skips_visible () =
  let outcome, written =
    marker_case "untrusted-observation" ~kind:Gate.Observation
      ~recorded_of_command:(fun _ -> Gate.Untrusted)
  in
  (not written)
  &&
  match outcome with
  | Gate.Skipped_visible notice ->
      notice <> "" && contains notice "not trusted"
  | _ -> false

let unknown_observation_skips_visible () =
  let outcome, written =
    marker_case "unknown-observation" ~kind:Gate.Observation
      ~recorded_of_command:(fun _ -> Gate.Unknown)
  in
  (not written)
  &&
  match outcome with
  | Gate.Skipped_visible notice -> contains notice "skipped"
  | _ -> false

let untrusted_constraint_fail_open_residual () =
  let outcome, written =
    marker_case "untrusted-constraint" ~kind:Gate.Constraint
      ~recorded_of_command:(fun _ -> Gate.Untrusted)
  in
  (not written)
  &&
  match outcome with
  | Gate.Skipped_fail_open_residual entry ->
      contains entry "fail-open residual"
  | _ -> false

let changed_hash_is_untrusted () =
  (* Trust was granted for a different (earlier) command text;
     the current command must not run under that record. *)
  let outcome, written =
    marker_case "changed-hash-constraint" ~kind:Gate.Constraint
      ~recorded_of_command:(fun _ ->
        Gate.Trusted (Gate.hash_hook_command "printf old > elsewhere"))
  in
  (not written)
  &&
  match outcome with
  | Gate.Skipped_fail_open_residual _ -> true
  | _ -> false

let hash_stability () =
  Gate.hash_hook_command "printf a" = Gate.hash_hook_command "printf a"
  && Gate.hash_hook_command "printf a" <> Gate.hash_hook_command "printf b"

let checks =
  [ ( "unit host_policy exact_ip_restrictions_follow_ipv4_across_mapped_and_nat64",
      exact_ip_restrictions () );
    ( "unit host_policy ipv4_and_nat64_require_separate_explicit_grants",
      separate_grants () );
    ("unit host_policy unapproved_hosts_do_not_trigger_dns",
     unapproved_no_dns ());
    ( "unit host_policy review_precedence_and_recheck_dns",
      review_precedence_and_recheck () );
    ( "hook trust marker trusted observation executes",
      trusted_same_hash_executes Gate.Observation "trusted-observation" );
    ( "hook trust marker trusted constraint executes",
      trusted_same_hash_executes Gate.Constraint "trusted-constraint" );
    ( "hook trust marker untrusted observation skips visible",
      untrusted_observation_skips_visible () );
    ( "hook trust marker unknown observation skips visible",
      unknown_observation_skips_visible () );
    ( "hook trust marker untrusted constraint fail-open residual",
      untrusted_constraint_fail_open_residual () );
    ("hook trust marker changed hash is untrusted",
     changed_hash_is_untrusted ());
    ("hook trust hash stability and change sensitivity", hash_stability ()) ]
