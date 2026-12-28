(* Execpolicy canonical-matching / prefix-rule boundary
   semantics, completeness deepening round 69 (sandbox line).

   Upstream: execpolicy-rules/src/{decision,executable_name,
   policy,rule}.rs at 52baeae -- canonical_key (NFD, full case
   folding, NFD), PrefixPattern::matches_prefix, Policy
   candidates / match_host_executable_rules /
   preserves_managed_requirements / can_weaken_fallback,
   normalize_network_rule_host, Decision::parse.  Earlier
   rounds deepened execpolicy evaluation (59) and
   parser/amend (52); this round re-embodies the spelling /
   argv-injection algebra under upstream names, cross-checking
   production Codex_execpolicy and the preserves bodies in
   Codex_seccomp_domain_policy.

   52 bodies: canonical spelling 16 (Armenian, Georgian
   Asomtavruli, Cherokee upper/small, Deseret, Osage, Adlam,
   Cyrillic Extended, Cyrillic U+1C88, fullwidth fold,
   fullwidth is not ASCII, micro sign, Ohm sign, capital
   sharp s, Greek Extended ypogegrammeni, Vietnamese mark
   ordering, Cyrillic precomposed), prefix argv 8 (canonical
   program+argument, non-canonical case mismatch, alternatives
   match/mismatch, extra arguments are the upstream prefix
   allowance, shorter command, empty command heuristics,
   canonical forbidden beats exact allow), host-executable
   resolution 8 (basename match with resolved program,
   declared paths restrict, dotdot spelling normalized,
   relative spelling absolutized, home-relative spelling,
   trailing slash, root has no basename, dotdot program),
   network host normalization 8 (case + trailing dot, port
   stripped, bracketed IPv6 port, wildcard rejected, scheme
   rejected, unicode whitespace rejected, non-digit port kept
   verbatim, empty rejected), managed-requirement preservation
   8 (identical, missing managed rule, exact-path weaker
   shadow, relative-spelling weaker shadow, dotdot-spelling
   weaker shadow under a declaration, protecting rule covers,
   network denial overridden by later allow, declarations
   differ), decision surface 4 (prompt-user not parseable,
   rank order, empty prefix rejected, allowed prefixes sorted
   and deduplicated with alternatives rendered).

   Production fail-open deviations fixed this round:
   (1) canonical_key tables covered only Latin/Greek/Cyrillic
   basics, so a canonical-matching managed rule could be
   evaded by respelling the program or an argument in another
   script's case or precomposed form; the full Unicode
   decomposition / case-folding / combining-class tables now
   live in Codex_unicode_canonical_data (Unicode 15.0.0 data;
   newer codepoints are a registered skew, not guessed).
   (2) utf8_decode accepted overlong sequences, so a raw
   invalid byte spelling could canonicalize onto a valid
   token; decoding is strict now and invalid bytes stay
   distinct sentinels.  (3) preserves_managed_requirements
   skipped snapshot program keys that were not absolute, but
   upstream passes every key through
   AbsolutePathBuf::try_from, which absolutizes relative and
   home-relative spellings -- a "bin/git" allow rule could
   shadow a managed basename forbidden rule unchecked; the
   key is absolutized now (both production copies), and
   declared host paths compare after absolutization, so a
   dotdot spelling no longer slips past a declaration.
   (4) match_host_executable_rules invented "/" as the cwd
   when getcwd failed; upstream construction errors and
   matches nothing, and so does production now.  The
   execpolicy-rules semantics copy also gated host-executable
   matching on an absolute spelling; it absolutizes now.

   Upstream allowances kept exactly, never tightened: a
   prefix rule matches any extra arguments, fullwidth letters
   fold only to fullwidth small letters (never ASCII), a
   non-digit single-colon suffix stays part of the network
   host, and relative program spellings absolutize against
   the cwd for host-executable matching.  platform_verified
   = false.  ococ overlap registered only: ococ has no
   execpolicy canonical matcher to reuse. *)

let platform_verified = false

let deepened_count = 52

module E = Codex_execpolicy
module S = Codex_seccomp_domain_policy

(* ---- upstream names over the production bodies ---- *)

let canonical_key = E.canonical_key
let decision_parse = E.decision_parse
let normalize_network_rule_host = E.normalize_network_rule_host
let preserves_managed_requirements = S.preserves_managed_requirements

let rule ?(canonical = false) first rest decision : E.prefix_rule =
  { E.pattern =
      { E.canonical_matching = canonical; first; rest };
    decision;
    justification = None }

let single token = E.Single token

let policy ?(network_rules = []) ?(host_executables = []) rules : E.policy =
  E.policy_of_parts ~rules ~network_rules
    ~host_executables_by_name:host_executables

let decide ?(resolve_host = false) policy cmd =
  (E.check_with_options policy cmd
     ~heuristics_fallback:(fun _ -> E.Prompt)
     { E.resolve_host_executables = resolve_host })
    .E.decision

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

let git_forbidden =
  rule "git" [ single "push" ] E.Forbidden

let managed = policy [ git_forbidden ]

let negative_probes =
  [ (* canonical spelling *)
    probe "armenian case folds"
      (canonical_key "\u{0531}\u{0532}" = canonical_key "\u{0561}\u{0562}");
    probe "georgian asomtavruli folds"
      (canonical_key "\u{10a0}\u{10a1}"
       = canonical_key "\u{2d00}\u{2d01}");
    probe "cherokee upper small fold together"
      (canonical_key "\u{13a0}" = canonical_key "\u{ab70}"
       && canonical_key "\u{13f0}" = canonical_key "\u{13f8}");
    probe "deseret case folds"
      (canonical_key "\u{10400}" = canonical_key "\u{10428}");
    probe "osage case folds"
      (canonical_key "\u{104b0}" = canonical_key "\u{104d8}");
    probe "adlam case folds"
      (canonical_key "\u{1e900}" = canonical_key "\u{1e922}");
    probe "cyrillic extended case folds"
      (canonical_key "\u{a640}" = canonical_key "\u{a641}");
    probe "cyrillic capital short i folds"
      (canonical_key "\u{1c88}" = canonical_key "\u{a64b}");
    probe "fullwidth folds to fullwidth small"
      (canonical_key "\u{ff21}" = canonical_key "\u{ff41}");
    probe "fullwidth is not ascii"
      (canonical_key "\u{ff21}" <> canonical_key "a");
    probe "micro sign folds to mu"
      (canonical_key "\u{00b5}" = canonical_key "\u{03bc}");
    probe "ohm sign folds to omega"
      (canonical_key "\u{2126}" = canonical_key "\u{03c9}");
    probe "capital sharp s folds to ss"
      (canonical_key "\u{1e9e}" = canonical_key "ss"
       && canonical_key "\u{1e9e}" = canonical_key "\u{00df}");
    probe "greek extended ypogegrammeni"
      (canonical_key "\u{1f88}"
       = canonical_key "\u{1f00}\u{03b9}");
    probe "vietnamese mark ordering"
      (canonical_key "\u{1ec6}"
       = canonical_key "e\xcc\xa3\xcc\x82");
    probe "cyrillic precomposed decomposes"
      (canonical_key "\u{0419}"
       = canonical_key "\u{0438}\xcc\x86");
    (* prefix argv *)
    probe "canonical program and argument match"
      (decide
         (policy
            [ rule ~canonical:true "\u{0531}rm" [ single "Push" ]
                E.Forbidden ])
         [ "\u{0561}RM"; "push"; "--force" ]
       = E.Forbidden);
    probe "non-canonical case mismatch"
      (decide (policy [ git_forbidden ]) [ "GIT"; "push" ] = E.Prompt);
    probe "alternatives token matches"
      (decide
         (policy
            [ rule "git"
                [ E.Alts [ "status"; "diff" ] ]
                E.Allow ])
         [ "git"; "diff" ]
       = E.Allow);
    probe "alternatives token mismatch"
      (decide
         (policy
            [ rule "git"
                [ E.Alts [ "status"; "diff" ] ]
                E.Allow ])
         [ "git"; "push" ]
       = E.Prompt);
    probe "extra arguments prefix allowance"
      (decide
         (policy [ rule "git" [ single "status" ] E.Allow ])
         [ "git"; "status"; "--porcelain"; "extra" ]
       = E.Allow);
    probe "shorter command no match"
      (decide (policy [ git_forbidden ]) [ "git" ] = E.Prompt);
    probe "empty command heuristics"
      (let evaluation =
         E.check (policy [ git_forbidden ]) []
           ~heuristics_fallback:(fun _ -> E.Prompt)
       in
       evaluation.E.decision = E.Prompt
       && not (E.evaluation_is_match evaluation));
    probe "canonical forbidden beats exact allow"
      (decide
         (policy
            [ rule "git" [ single "push" ] E.Allow;
              rule ~canonical:true "GIT" [ single "PUSH" ]
                E.Forbidden ])
         [ "git"; "push" ]
       = E.Forbidden);
    (* host-executable resolution *)
    probe "basename match resolved program"
      (let evaluation =
         E.check_with_options
           (policy [ rule "git" [ single "status" ] E.Allow ])
           [ "/usr/bin/git"; "status" ]
           ~heuristics_fallback:(fun _ -> E.Prompt)
           { E.resolve_host_executables = true }
       in
       evaluation.E.decision = E.Allow
       &&
       match evaluation.E.matched_rules with
       | [ E.Prefix_rule_match { resolved_program; _ } ] ->
           resolved_program = Some "/usr/bin/git"
       | _ -> false);
    probe "declared paths restrict basename"
      (decide ~resolve_host:true
         (policy
            ~host_executables:[ ("git", [ "/usr/bin/git" ]) ]
            [ rule "git" [ single "status" ] E.Allow ])
         [ "/opt/bin/git"; "status" ]
       = E.Prompt);
    probe "dotdot spelling normalized to declared"
      (decide ~resolve_host:true
         (policy
            ~host_executables:[ ("git", [ "/usr/bin/git" ]) ]
            [ rule "git" [ single "status" ] E.Allow ])
         [ "/usr/bin/../bin/git"; "status" ]
       = E.Allow);
    probe "relative spelling absolutized"
      (decide ~resolve_host:true
         (policy [ rule "git" [ single "status" ] E.Allow ])
         [ "./git"; "status" ]
       = E.Allow);
    probe "home relative spelling absolutized"
      (with_home "/home/tester69" (fun () ->
           decide ~resolve_host:true
             (policy
                ~host_executables:
                  [ ("git", [ "/home/tester69/bin/git" ]) ]
                [ rule "git" [ single "status" ] E.Allow ])
             [ "~/bin/git"; "status" ]
           = E.Allow));
    probe "trailing slash basename"
      (decide ~resolve_host:true
         (policy [ rule "git" [ single "status" ] E.Allow ])
         [ "/usr/bin/git/"; "status" ]
       = E.Allow);
    probe "root has no basename"
      (decide ~resolve_host:true
         (policy [ rule "git" [ single "status" ] E.Allow ])
         [ "/" ]
       = E.Prompt);
    probe "dotdot program no basename rule"
      (decide ~resolve_host:true
         (policy [ rule "git" [ single "status" ] E.Allow ])
         [ ".." ]
       = E.Prompt);
    (* network host normalization *)
    probe "host case and trailing dot"
      (normalize_network_rule_host "Example.COM."
       = Ok "example.com");
    probe "host port stripped"
      (normalize_network_rule_host "example.com:443"
       = Ok "example.com");
    probe "bracketed ipv6 port stripped"
      (normalize_network_rule_host "[::1]:443" = Ok "::1");
    probe "wildcard host rejected"
      (match normalize_network_rule_host "*.example.com" with
       | Error _ -> true
       | Ok _ -> false);
    probe "scheme host rejected"
      (match normalize_network_rule_host "https://example.com" with
       | Error _ -> true
       | Ok _ -> false);
    probe "unicode whitespace host rejected"
      (match normalize_network_rule_host "exam\xc2\xa0ple.com" with
       | Error _ -> true
       | Ok _ -> false);
    probe "non-digit port kept verbatim"
      (normalize_network_rule_host "example.com:abc"
       = Ok "example.com:abc");
    probe "empty host rejected"
      (match normalize_network_rule_host "  " with
       | Error _ -> true
       | Ok _ -> false);
    (* managed-requirement preservation *)
    probe "identical snapshot preserves"
      (preserves_managed_requirements managed managed);
    probe "missing managed rule rejected"
      (not (preserves_managed_requirements (policy []) managed));
    probe "exact path weaker shadow rejected"
      (not
         (preserves_managed_requirements
            (policy
               [ git_forbidden;
                 rule "/usr/bin/git" [ single "push" ] E.Allow ])
            managed));
    probe "relative spelling weaker shadow rejected"
      (not
         (preserves_managed_requirements
            (policy
               [ git_forbidden;
                 rule "bin/git" [ single "push" ] E.Allow ])
            managed));
    probe "dotdot spelling weaker shadow rejected"
      (let managed_declared =
         policy
           ~host_executables:[ ("git", [ "/usr/bin/git" ]) ]
           [ git_forbidden ]
       in
       not
         (preserves_managed_requirements
            (policy
               ~host_executables:[ ("git", [ "/usr/bin/git" ]) ]
               [ git_forbidden;
                 rule "/usr/bin/../bin/git" [ single "push" ]
                   E.Allow ])
            managed_declared));
    probe "protecting rule covers overlap"
      (preserves_managed_requirements
         (policy
            [ git_forbidden;
              rule "/usr/bin/git" [ single "push" ] E.Allow;
              rule "/usr/bin/git" [ single "push" ] E.Forbidden ])
         managed);
    probe "network denial overridden rejected"
      (let network_rule decision : E.network_rule =
         { E.host = "example.com";
           protocol = E.Https;
           decision;
           justification = None }
       in
       not
         (preserves_managed_requirements
            (policy
               ~network_rules:
                 [ network_rule E.Forbidden; network_rule E.Allow ]
               [ git_forbidden ])
            (policy
               ~network_rules:[ network_rule E.Forbidden ]
               [ git_forbidden ])));
    probe "host declarations differ rejected"
      (not
         (preserves_managed_requirements
            (policy
               ~host_executables:[ ("git", [ "/opt/bin/git" ]) ]
               [ git_forbidden ])
            (policy
               ~host_executables:[ ("git", [ "/usr/bin/git" ]) ]
               [ git_forbidden ])));
    (* decision surface *)
    probe "prompt-user not parseable"
      (match decision_parse "prompt-user" with
       | Error _ -> true
       | Ok _ -> false);
    probe "decision rank order"
      (E.decision_rank E.Allow < E.decision_rank E.Prompt
       && E.decision_rank E.Prompt < E.decision_rank E.Prompt_user
       && E.decision_rank E.Prompt_user
          < E.decision_rank E.Forbidden);
    probe "empty prefix rejected"
      (match E.add_prefix_rule E.empty_policy [] E.Allow with
       | Error _ -> true
       | Ok _ -> false);
    probe "allowed prefixes sorted deduped"
      (E.get_allowed_prefixes
         (policy
            [ rule "git" [ E.Alts [ "status"; "diff" ] ] E.Allow;
              rule "git" [ E.Alts [ "status"; "diff" ] ] E.Allow;
              rule "cargo" [ single "test" ] E.Allow;
              rule "git" [ single "push" ] E.Forbidden ])
       = [ [ "cargo"; "test" ]; [ "git"; "[status|diff]" ] ]) ]

let negative_probes_pass =
  List.length negative_probes = deepened_count
  && List.for_all (fun p -> p.probe_passed) negative_probes
