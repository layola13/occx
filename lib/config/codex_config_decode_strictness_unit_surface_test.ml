(* Unit-test transcription round 16: config decode strictness --
   duplicate fields, unknown fields, path expansion, and
   execpolicy rules loading priority.

   Series sources (upstream 52baeae): config/src/
   requirements_exec_policy_tests.rs (7 fns) + parse_pattern_token
   arms in requirements_exec_policy.rs, requirements_layers/
   policy_tests.rs rules_are_appended_in_priority_order,
   loader/layer_selection_tests.rs ignore_rules arm,
   strict_config_tests.rs unknown-field arms, config_toml_tests.rs
   decode arms, utils/absolute-path deserialize/join semantics,
   and serde struct-decode semantics (duplicate known field is an
   error, unknown fields are ignored unless deny_unknown_fields)
   as they land on Ty.decode / decode_exec_policy, the loader
   main paths.  Independent caliber: not merged into the 640
   registry or any prior series.

   Lion four-class: pure semantic (rule conversion, decision
   severity, duplicate/unknown handling, path expansion);
   mock IO (layer folders over in-memory layer entries, guard
   state); blocked sub-arms only (real .rules file discovery /
   Starlark parsing in execpolicy crate, real dirs::home_dir,
   Windows canonical matching host arms -- verdicts pinned
   here); implementation detail (rule expansion representation,
   matched-prefix attribution among equal severity).
   Negative probes resident, fail-open first: a short forbidden
   rule beats a longer prompt rule, canonical_matching is never
   dropped, blank/both/neither pattern tokens never decode into
   a live rule, allow is never accepted from requirements,
   ill-typed rule fields error instead of dropping, duplicate
   known fields error instead of first/last-wins. *)

module T = Codex_config.Codex_toml
module Ty = Codex_config.Codex_config_toml_types
module Req = Codex_config.Codex_config_requirements
module Typed = Codex_config.Codex_config_requirements_typed_surface
module D = Codex_config.Codex_config_diagnostics
module Loader = Codex_config.Codex_config_loader
module LS = Codex_config.Codex_config_layer_source
module Abs = Codex_config.Codex_config_absolute_path
module PathEnv = Codex_config.Codex_config_path_and_shell_env

let failures = ref 0
let total = ref 0

let check name ok =
  incr total;
  if not ok then (
    incr failures;
    Printf.printf "FAIL %s\n%!" name)

let parse src =
  match T.parse src with Ok v -> v | Error e -> failwith e.message

let contains hay needle =
  let n = String.length needle and m = String.length hay in
  let rec go i = i + n <= m && (String.sub hay i n = needle || go (i + 1)) in
  go 0

(* ---------- execpolicy rules loading ---------- *)

let rules_of src = Typed.decode_exec_policy ~source:Req.Unknown (parse src)

let rules_err_contains src needle =
  match rules_of src with Error e -> contains e needle | Ok _ -> false

let decision_of src tokens =
  match rules_of src with
  | Ok rules -> (
      match Typed.exec_policy_check rules tokens with
      | Some ev -> Some ev.Typed.matched_decision
      | None -> None)
  | Error _ -> Some "<decode-error>"

let () =
  check "exec_single_forbidden_rule_matches_prefix"
    (decision_of
       "[rules]\nprefix_rules = [{ pattern = [{ token = 'rm' }], \
        decision = 'forbidden' }]\n"
       [ "rm"; "-rf"; "/tmp" ]
     = Some "forbidden"
    && decision_of
         "[rules]\nprefix_rules = [{ pattern = [{ token = 'rm' }], \
          decision = 'forbidden' }]\n"
         [ "ls" ]
       = None);
  check "exec_multiple_rules_retain_order_and_justification"
    (match
       rules_of
         "[rules]\nprefix_rules = [{ pattern = [{ token = 'rm' }], \
          decision = 'forbidden' }, { pattern = [{ token = 'git' }], \
          decision = 'prompt', justification = 'review' }]\n"
     with
    | Ok [ r1; r2 ] ->
        r1.Typed.pattern = [ "rm" ] && r2.Typed.pattern = [ "git" ]
        && r2.Typed.justification = Some "review"
    | _ -> false);
  check "exec_head_any_of_expands_into_program_rules"
    (let src =
       "[rules]\nprefix_rules = [{ pattern = [{ any_of = ['git', 'hg'] }, \
        { token = 'status' }], decision = 'prompt' }]\n"
     in
     decision_of src [ "git"; "status" ] = Some "prompt"
     && decision_of src [ "hg"; "status" ] = Some "prompt"
     && decision_of src [ "svn"; "status" ] = None);
  check "exec_tail_any_of_alternatives_each_match"
    (let src =
       "[rules]\nprefix_rules = [{ pattern = [{ token = 'git' }, \
        { any_of = ['push', 'commit'] }], decision = 'prompt' }]\n"
     in
     decision_of src [ "git"; "push" ] = Some "prompt"
     && decision_of src [ "git"; "commit" ] = Some "prompt"
     && decision_of src [ "git"; "pull" ] = None
     && decision_of src [ "git" ] = None);
  check "exec_missing_decision_rejected_with_index"
    (rules_err_contains
       "[rules]\nprefix_rules = [{ pattern = [{ token = 'rm' }] }]\n"
       "index 0 is missing a decision"
    && rules_err_contains
         "[rules]\nprefix_rules = [{ pattern = [{ token = 'rm' }], \
          decision = 'forbidden' }, { pattern = [{ token = 'git' }] }]\n"
         "index 1 is missing a decision");
  check "exec_allow_decision_rejected_with_index"
    (rules_err_contains
       "[rules]\nprefix_rules = [{ pattern = [{ token = 'rm' }], \
        decision = 'allow' }]\n"
       "index 0 has decision 'allow'"
    && rules_err_contains
         "[rules]\nprefix_rules = [{ pattern = [{ token = 'rm' }], \
          decision = 'forbidden' }, { pattern = [{ token = 'git' }], \
          decision = 'allow' }]\n"
         "index 1 has decision 'allow'");
  check "exec_empty_prefix_rules_rejected"
    (rules_err_contains "[rules]\nprefix_rules = []\n"
       "prefix_rules cannot be empty");
  check "exec_empty_pattern_rejected"
    (rules_err_contains
       "[rules]\nprefix_rules = [{ pattern = [], decision = 'forbidden' }]\n"
       "index 0 has an empty pattern");
  check "exec_blank_token_rejected"
    (rules_err_contains
       "[rules]\nprefix_rules = [{ pattern = [{ token = '  ' }], \
        decision = 'forbidden' }]\n"
       "token cannot be empty"
    && rules_err_contains
         "[rules]\nprefix_rules = [{ pattern = [{ token = 'git' }, \
          { token = '' }], decision = 'prompt' }]\n"
         "invalid pattern token at index 1: token cannot be empty");
  check "exec_any_of_empty_or_blank_rejected"
    (rules_err_contains
       "[rules]\nprefix_rules = [{ pattern = [{ any_of = [] }], \
        decision = 'forbidden' }]\n"
       "any_of cannot be empty"
    && rules_err_contains
         "[rules]\nprefix_rules = [{ pattern = [{ any_of = ['git', ' '] }], \
          decision = 'forbidden' }]\n"
         "any_of cannot include empty tokens");
  check "exec_token_and_any_of_both_or_neither_rejected"
    (rules_err_contains
       "[rules]\nprefix_rules = [{ pattern = [{ token = 'rm', \
        any_of = ['rm'] }], decision = 'forbidden' }]\n"
       "set either token or any_of, not both"
    && rules_err_contains
         "[rules]\nprefix_rules = [{ pattern = [{}], \
          decision = 'forbidden' }]\n"
         "set either token or any_of");
  check "exec_blank_justification_rejected_before_pattern"
    (rules_err_contains
       "[rules]\nprefix_rules = [{ pattern = [{ token = 'rm' }], \
        decision = 'forbidden', justification = '  ' }]\n"
       "empty justification"
    (* upstream checks justification before pattern tokens *)
    && rules_err_contains
         "[rules]\nprefix_rules = [{ pattern = [], \
          decision = 'forbidden', justification = ' ' }]\n"
         "empty justification");
  check "exec_canonical_matching_retained_and_caseless"
    (let src =
       "[rules]\nprefix_rules = [{ canonical_matching = true, \
        pattern = [{ token = 'RM' }], decision = 'forbidden' }]\n"
     in
     decision_of src [ "rm"; "-rf" ] = Some "forbidden"
     && decision_of src [ "Rm" ] = Some "forbidden"
     (* without canonical_matching the same rule is case-sensitive *)
     && decision_of
          "[rules]\nprefix_rules = [{ pattern = [{ token = 'RM' }], \
           decision = 'forbidden' }]\n"
          [ "rm" ]
        = None);
  check "exec_prompt_user_decision_retained"
    (decision_of
       "[rules]\nprefix_rules = [{ pattern = [{ token = 'git' }], \
        decision = 'prompt-user' }]\n"
       [ "git"; "push" ]
     = Some "prompt-user");
  check "exec_most_restrictive_beats_longest_match"
    (let src =
       "[rules]\nprefix_rules = [{ pattern = [{ token = 'git' }], \
        decision = 'forbidden' }, { pattern = [{ token = 'git' }, \
        { token = 'push' }], decision = 'prompt' }]\n"
     in
     decision_of src [ "git"; "push" ] = Some "forbidden");
  check "exec_severity_order_prompt_user_over_prompt"
    (let src =
       "[rules]\nprefix_rules = [{ pattern = [{ token = 'git' }], \
        decision = 'prompt' }, { pattern = [{ token = 'git' }], \
        decision = 'prompt-user' }]\n"
     in
     decision_of src [ "git" ] = Some "prompt-user"
     && decision_of
          "[rules]\nprefix_rules = [{ pattern = [{ token = 'git' }], \
           decision = 'prompt-user' }, { pattern = [{ token = 'git' }], \
           decision = 'forbidden' }]\n"
          [ "git" ]
        = Some "forbidden");
  check "exec_unknown_rule_and_token_fields_ignored"
    (* upstream structs carry no deny_unknown_fields *)
    (decision_of
       "[rules]\nprefix_rules = [{ pattern = [{ token = 'rm', \
        note = 'x' }], decision = 'forbidden', owner = 'sec' }]\n"
       [ "rm" ]
     = Some "forbidden");
  check "exec_unknown_decision_variant_rejected"
    (rules_err_contains
       "[rules]\nprefix_rules = [{ pattern = [{ token = 'rm' }], \
        decision = 'deny' }]\n"
       "unknown variant `deny`");
  check "exec_ill_typed_fields_error_not_dropped"
    (Result.is_error
       (rules_of
          "[rules]\nprefix_rules = [{ pattern = [{ token = 'rm' }], \
           decision = 'forbidden', justification = 3 }]\n")
    && Result.is_error
         (rules_of
            "[rules]\nprefix_rules = [{ canonical_matching = 'yes', \
             pattern = [{ token = 'rm' }], decision = 'forbidden' }]\n")
    && Result.is_error
         (rules_of
            "[rules]\nprefix_rules = [{ pattern = [{ token = 3 }], \
             decision = 'forbidden' }]\n")
    && Result.is_error
         (rules_of
            "[rules]\nprefix_rules = [{ pattern = [{ any_of = ['git', 3] }], \
             decision = 'forbidden' }]\n"));
  check "exec_duplicate_known_field_rejected"
    (let dup_rule =
       T.Table
         [
           ( "rules",
             T.Table
               [
                 ( "prefix_rules",
                   T.Array
                     [
                       T.Table
                         [
                           ( "pattern",
                             T.Array
                               [ T.Table [ ("token", T.String "rm") ] ] );
                           ("decision", T.String "forbidden");
                           ("decision", T.String "prompt");
                         ];
                     ] );
               ] );
         ]
     in
     match Typed.decode_exec_policy ~source:Req.Unknown dup_rule with
     | Error e -> contains e "duplicate field `decision`"
     | Ok _ -> false);
  check "exec_rules_appended_in_priority_order"
    (let layer id contents : Req.requirements_layer_entry =
       {
         Req.source = Req.Enterprise_managed { id; name = id };
         contents;
         base_dir = None;
       }
     in
     let low =
       layer "low"
         "[[rules.prefix_rules]]\npattern = [{ token = 'npm' }]\n\
          decision = 'prompt'\n"
     in
     let high =
       layer "high"
         "[[rules.prefix_rules]]\npattern = [{ token = 'git' }]\n\
          decision = 'forbidden'\n"
     in
     match Req.compose_requirements ~hostname:None [ low; high ] with
     | Ok (Some req) -> (
         match Typed.decode_exec_policy ~source:Req.Unknown req.Req.raw with
         | Ok [ r1; r2 ] ->
             r1.Typed.pattern = [ "git" ] && r2.Typed.pattern = [ "npm" ]
         | _ -> false)
     | _ -> false);
  check "exec_ignore_rules_skips_user_project_folders_only"
    (let layer name ?disabled_reason () =
       LS.make_layer ?disabled_reason name (T.Table [])
     in
     let layers =
       [
         layer (LS.System { file = "/etc/codex/config.toml" }) ();
         layer
           (LS.User { file = "/home/u/.codex/config.toml"; profile = None })
           ();
         layer (LS.Project { dot_codex_folder = "/repo/.codex" }) ();
         layer
           (LS.Project { dot_codex_folder = "/other/.codex" })
           ~disabled_reason:"untrusted" ();
       ]
     in
     let result ignore =
       {
         Loader.layers;
         effective = T.Table [];
         config =
           (match Ty.decode (T.Table []) with
           | Ok c -> c
           | Error _ -> failwith "empty config");
         warnings = [];
         requirements = None;
         constrained = None;
         project_trust = None;
         project_trust_key = None;
         ignore_user_and_project_exec_policy_rules = ignore;
       }
     in
     Loader.exec_policy_folders (result false)
     = [ "/etc/codex"; "/home/u/.codex"; "/repo/.codex" ]
     && Loader.exec_policy_folders (result true) = [ "/etc/codex" ])

(* ---------- duplicate fields on the decode main path ---------- *)

let decode_err_contains value needle =
  match Ty.decode value with
  | Error e -> contains e.Ty.message needle
  | Ok _ -> false

let () =
  check "toml_text_duplicate_root_key_rejected"
    (match T.parse "model = 'a'\nmodel = 'b'\n" with
    | Error e -> contains e.message "duplicate"
    | Ok _ -> false);
  check "toml_text_duplicate_section_and_inline_keys_rejected"
    (Result.is_error (T.parse "[tui]\ntheme = 'a'\ntheme = 'b'\n")
    && Result.is_error (T.parse "tui = { theme = 'a', theme = 'b' }\n")
    && Result.is_error (T.parse "a.b = 1\na.b = 2\n"));
  check "decode_duplicate_known_root_field_rejected"
    (decode_err_contains
       (T.Table [ ("model", T.String "a"); ("model", T.String "b") ])
       "duplicate field `model`");
  check "decode_duplicate_provider_field_rejected"
    (decode_err_contains
       (T.Table
          [
            ( "model_providers",
              T.Table
                [
                  ( "custom",
                    T.Table
                      [
                        ("name", T.String "A");
                        ("name", T.String "B");
                        ("base_url", T.String "https://example.com/v1");
                      ] );
                ] );
          ])
       "duplicate");
  check "decode_duplicate_mcp_field_rejected"
    (decode_err_contains
       (T.Table
          [
            ( "mcp_servers",
              T.Table
                [
                  ( "srv",
                    T.Table
                      [
                        ("command", T.String "a");
                        ("command", T.String "b");
                      ] );
                ] );
          ])
       "duplicate");
  check "decode_duplicate_unknown_field_still_ignored"
    (match
       Ty.decode
         (T.Table
            [
              ("model", T.String "m");
              ("future_knob", T.Integer 1L);
              ("future_knob", T.Integer 2L);
            ])
     with
    | Ok cfg -> cfg.Ty.model = Some "m"
    | Error _ -> false);
  check "decode_duplicate_second_value_not_decoded_first"
    (* duplicate-field fires before the second value decodes, so an
       ill-typed second sighting still reports duplicate, and an
       ill-typed first sighting reports its own type error *)
    (decode_err_contains
       (T.Table [ ("model", T.String "a"); ("model", T.Integer 3L) ])
       "duplicate field `model`")

(* ---------- unknown fields ---------- *)

let () =
  check "unknown_root_field_ignored_by_decode_reported_by_strict"
    (let src = "model = 'm'\nfuture_knob = 1\n" in
     Result.is_ok (Ty.decode (parse src))
     && D.unknown_field_paths (parse src) = [ [ "future_knob" ] ]);
  check "unknown_feature_key_reported_by_strict"
    (D.unknown_field_paths (parse "[features]\nnot_a_feature = true\n")
     = [ [ "features"; "not_a_feature" ] ]);
  check "unknown_provider_field_ignored_not_promoted"
    (match
       Ty.decode
         (parse
            "[model_providers.custom]\nname = 'Custom'\n\
             base_url = 'https://example.com/v1'\nfuture_knob = 1\n")
     with
    | Ok cfg -> (
        match cfg.Ty.model_providers with
        | [ p ] -> p.Ty.name = "Custom"
        | _ -> false)
    | Error _ -> false);
  check "unknown_mcp_field_ignored"
    (Result.is_ok
       (Ty.decode
          (parse "[mcp_servers.srv]\ncommand = 'srv'\nfuture_knob = 1\n")));
  check "type_error_takes_precedence_over_unknown_field"
    (match Ty.decode (parse "model = 3\nfuture_knob = 1\n") with
    | Error e -> contains e.Ty.message "model" || e.Ty.path = [ "model" ]
    | Ok _ -> false)

(* ---------- path expansion ---------- *)

let () =
  check "path_deserialize_home_without_guard_rejected"
    (Abs.guard_drop ();
     Result.is_error
       (Abs.deserialize ~convention:PathEnv.Posix
          ~dirs_home:(fun () -> Some "/home/u")
          ~cwd:(fun () -> Ok "/work") "~/code"));
  check "path_deserialize_with_guard_expands_home_and_relative"
    (Abs.with_guard "/cfg" (fun () ->
         Abs.deserialize ~convention:PathEnv.Posix
           ~dirs_home:(fun () -> Some "/home/u")
           ~cwd:(fun () -> Ok "/work") "~/code"
         = Ok "/home/u/code"
         && Abs.deserialize ~convention:PathEnv.Posix
              ~dirs_home:(fun () -> Some "/home/u")
              ~cwd:(fun () -> Ok "/work") "rel/dir"
            = Ok "/cfg/rel/dir"
         && Abs.deserialize ~convention:PathEnv.Posix
              ~dirs_home:(fun () -> Some "/home/u")
              ~cwd:(fun () -> Ok "/work") "/abs/dir"
            = Ok "/abs/dir"));
  check "path_resolve_against_base_home_relative_absolute"
    (Abs.resolve_path_against_base ~convention:PathEnv.Posix
       ~home:(Some "/home/u") ~base:"/cfg" "~/instructions.md"
     = "/home/u/instructions.md"
    && Abs.resolve_path_against_base ~convention:PathEnv.Posix
         ~home:(Some "/home/u") ~base:"/cfg" "./instructions.md"
       = "/cfg/instructions.md"
    && Abs.resolve_path_against_base ~convention:PathEnv.Posix
         ~home:(Some "/home/u") ~base:"/cfg" "/etc/instructions.md"
       = "/etc/instructions.md");
  check "path_dollar_home_not_expanded"
    (Abs.resolve_path_against_base ~convention:PathEnv.Posix
       ~home:(Some "/home/u") ~base:"/cfg" "${HOME}/instructions.md"
     = "/cfg/${HOME}/instructions.md");
  check "path_join_expands_home_join_literal_does_not"
    (Abs.join ~convention:PathEnv.Posix ~home:(Some "/home/u") "/cfg"
       "~/code"
     = "/home/u/code"
    && Abs.join_literal ~convention:PathEnv.Posix "/cfg" "~/code"
       = "/cfg/~/code");
  check "path_parent_dir_segments_normalized"
    (Abs.resolve_path_against_base ~convention:PathEnv.Posix
       ~home:(Some "/home/u") ~base:"/cfg/sub" "../shared/./file"
     = "/cfg/shared/file")

let () =
  Printf.printf "decode-strictness series: %d/%d checks, %d failures\n%!"
    (!total - !failures) !total !failures;
  if !failures > 0 then exit 1
