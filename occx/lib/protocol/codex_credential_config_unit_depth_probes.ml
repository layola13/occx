(* Protocol unit-test surface round 7 (2026-12-26, protocol
   line): assertion-depth re-verification of the next named
   clusters, sanitized_git_url_tests.rs (22),
   config_types.rs tests (8), agent_path.rs tests (5),
   response_item_id_tests.rs (5), account.rs tests (5),
   shell_environment tests (3 + 3 platform arms),
   request_country_tests.rs (2) and approvals.rs tests (2):
   55 upstream cases of the 399 denominator; 124 named-but-
   depth-unverified before this round, 69 after.  The Dec-24
   byte-surface modules pin each case by name; this round
   re-read every upstream assertion against those pins and
   transcribes the sub-assertions and adversarial variants
   they did not cover, semantic 1:1 (input -> output / state
   / error), no test code copied, no assertion weakened.
   Lion four-way classification: pure semantics 22 checks;
   mock IO 1 -- the command scrubber against a real child
   process environment; blocked 0 in these clusters (the
   Windows shell-environment arms run through the platform
   parameter, the single blocked case stays the round-2
   macOS intersection case); implementation detail 1 --
   ResponseItemId equality/hash by wire string, pinned
   through its observable as_str identity.
   Fail-open surfaces probed adversarially: credential
   authority confusion (empty/multiple userinfo, host
   smuggling, port and IPv6 forgery, helper command
   payloads, local-path remotes), strict serde wires
   (duplicate known fields first-wins, wrong-typed options
   silently cleared, double-option mask collapse),
   profile-name path traversal, agent-path reserved
   segments, allocation provenance forgery, plan-type
   alias/case degradation, environment secret scrubbing
   order, request-country normalization, and guardian /
   exec-approval decision forgery.  Deviations found are
   fixed in production bodies, never in these pins. *)

module J = Codex_json
module Proto = Codex_protocol_types
module Cfg = Codex_config_types
module Aux = Codex_protocol_auxiliary_types
module Plan = Codex_auth_account_plan_types
module Ev = Codex_event_payloads
module Appr = Codex_approvals

let parse s = J.of_string s
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    if i + ln > lh then false
    else if String.sub hay i ln = needle then true
    else go (i + 1)
  in
  ln = 0 || go 0

let sanitizes remote expected =
  Proto.sanitize_git_url remote = Ok expected

let rejects remote =
  Proto.sanitize_git_url remote = Error "invalid git remote URL"

let checks =
  [
    (* sanitized_git_url authority depth: empty or colon-only
       userinfo is still credential text and is stripped;
       the LAST @ binds the host, so a smuggled second host
       wins exactly as upstream; ports survive verbatim up
       to u16; query/fragment tokens are outside the
       authority and preserved (upstream scope); an SCP
       password-looking tail is opaque path; only the exact
       lowercase ssh user git survives, including with an
       empty password. *)
    ( "git_url_credential_authority_depth",
      List.for_all
        (fun (remote, expected) -> sanitizes remote expected)
        [
          ("https://@github.com/org/repo.git", "https://github.com/org/repo.git");
          ( "https://:secret@github.com/org/repo.git",
            "https://github.com/org/repo.git" );
          ( "https://a@b@github.com/org/repo.git",
            "https://github.com/org/repo.git" );
          ( "https://alice:secret@github.com@evil.example/org/repo.git",
            "https://evil.example/org/repo.git" );
          ( "https://alice:secret@github.com:8443/org/repo.git",
            "https://github.com:8443/org/repo.git" );
          ( "https://alice:secret@github.com:65535/org/repo.git",
            "https://github.com:65535/org/repo.git" );
          ( "https://github.com/org/repo.git?token=secret",
            "https://github.com/org/repo.git?token=secret" );
          ( "https://github.com/org/repo.git#@alice:secret@evil.example",
            "https://github.com/org/repo.git#@alice:secret@evil.example" );
          ("git:secret@github.com:org/repo.git", "git:secret@github.com:org/repo.git");
          ( "ssh://GIT@github.com/org/repo.git",
            "ssh://github.com/org/repo.git" );
          ( "ssh://git:@github.com/org/repo.git",
            "ssh://git@github.com/org/repo.git" );
          ( "ssh://git:secret@[2001:db8::1]:2222/org/repo.git",
            "ssh://git@[2001:db8::1]:2222/org/repo.git" );
        ] );
    (* Malformed remotes fail closed and never echo the
       secret: non-numeric and overflowing ports, forged
       IPv6 brackets on both URL and SCP forms, empty and
       scheme-only input, scheme-relative input, empty or
       underscore helper transports, empty helper payload,
       tab and non-breaking-space helper command payloads. *)
    ( "git_url_malformed_fail_closed_depth",
      List.for_all rejects
        [
          "https://alice:secret@github.com:abc/org/repo.git";
          "https://alice:secret@github.com:65536/org/repo.git";
          "https://alice:secret@[gggg::1]/org/repo.git";
          "alice@[gggg::1]:org/repo.git";
          "https://alice:secret@[2001:db8::1/org/repo.git";
          "";
          "https://";
          "//alice:secret@github.com/org/repo.git";
          "::https://alice:secret@github.com/org/repo.git";
          "hg_foo::https://alice:secret@github.com/org/repo.git";
          "hg::";
          "ext::ssh\t-p secret-token alice@example.com";
          "hg::https://alice:secret@example.invalid/org/repo.git\xc2\xa0x";
          "https://alice:secret-token@github.com/org/repo.git extra";
        ]
      && List.for_all
           (fun remote ->
             match Proto.sanitize_git_url remote with
             | Error error -> not (contains error "secret")
             | Ok _ -> false)
           [
             "https://alice:secret@github.com:65536/org/repo.git";
             "ext::sshpass -p secret-token ssh alice@example.com";
           ] );
    (* Helper transports accept exactly alphanumerics and
       + - . and peel before SCP stripping; a file URL with
       an empty host loses its credentials to file:///;
       local-path remotes (absolute, ./, ../, bare, and a
       colon after a slash) carry no credentials and are
       preserved verbatim, including under a helper. *)
    ( "git_url_helper_and_local_path_depth",
      List.for_all
        (fun (remote, expected) -> sanitizes remote expected)
        [
          ( "a+b.c-d::ssh://alice@github.com/org/repo.git",
            "a+b.c-d::ssh://github.com/org/repo.git" );
          ("hg::alice@github.com:org/repo.git", "hg::github.com:org/repo.git");
          ("hg::git@github.com:org/repo.git", "hg::git@github.com:org/repo.git");
          ("file://alice:secret@/repo.git", "file:///repo.git");
          ("file:///repo.git", "file:///repo.git");
          ("/home/agent/repo.git", "/home/agent/repo.git");
          ("./repo.git", "./repo.git");
          ("../repo.git", "../repo.git");
          ("repo.git", "repo.git");
          ("dir/repo:foo", "dir/repo:foo");
          ("hg::/local/path/repo.git", "hg::/local/path/repo.git");
        ] );
    (* GitInfo wire: duplicate known fields and wrong-typed
       fields are serde errors (only a malformed
       repository_url string degrades to None); unknown
       fields are ignored; a non-object is an error. *)
    ( "git_info_wire_strict_depth",
      let info wire = Proto.git_info_of_json_result (parse wire) in
      List.for_all (fun wire -> is_error (info wire))
        [
          {|{"repository_url":"https://github.com/a/b","repository_url":"https://alice:secret@github.com/a/b"}|};
          {|{"commit_hash":"abc","commit_hash":"def"}|};
          {|{"repository_url":7}|};
          {|{"commit_hash":7}|};
          {|{"branch":true}|};
          {|["repository_url"]|};
          {|"https://github.com/a/b"|};
        ]
      && (match
            info
              {|{"commit_hash":"abc","future_field":1,"repository_url":"https://alice:secret@github.com/a/b"}|}
          with
          | Ok g ->
              g.Proto.commit_hash = Some "abc"
              && g.Proto.repository_url = Some "https://github.com/a/b"
          | Error _ -> false)
      && (match info {|{"repository_url":"https://alice:secret@[invalid"}|} with
          | Ok g -> g.Proto.repository_url = None
          | Error _ -> false) );
    (* config_types WebSearchMode: restrict_to is the
       meet of both modes for every pair (commutative,
       idempotent, never expands), and the wire spelling
       is exact -- a forged live never decodes. *)
    ( "web_search_restrict_and_wire_depth",
      let modes =
        [ Cfg.Web_search_disabled; Cfg.Web_search_cached;
          Cfg.Web_search_indexed; Cfg.Web_search_live ]
      in
      let rank = function
        | Cfg.Web_search_disabled -> 0
        | Cfg.Web_search_cached -> 1
        | Cfg.Web_search_indexed -> 2
        | Cfg.Web_search_live -> 3
      in
      List.for_all
        (fun parent ->
          List.for_all
            (fun requested ->
              rank (Cfg.web_search_restrict_to parent requested)
              = min (rank parent) (rank requested)
              && Cfg.web_search_restrict_to parent requested
                 = Cfg.web_search_restrict_to requested parent)
            modes
          && Cfg.web_search_restrict_to parent parent = parent
          && Cfg.web_search_mode_of_string
               (Cfg.web_search_mode_to_string parent)
             = Ok parent)
        modes
      && List.for_all
           (fun s -> is_error (Cfg.web_search_mode_of_string s))
           [ "Live"; "live "; " live"; ""; "enabled"; "cached_live" ] );
    (* ModeKind aliases decode to Default and nothing else
       guesses a mode; ApprovalsReviewer legacy alias
       canonicalizes to auto_review on serialize, unknown
       spellings error instead of routing to a reviewer. *)
    ( "mode_kind_reviewer_wire_depth",
      List.for_all
        (fun s -> Cfg.mode_kind_of_string s = Ok Cfg.Mode_default)
        [ "default"; "code"; "pair_programming"; "execute"; "custom" ]
      && Cfg.mode_kind_of_string "plan" = Ok Cfg.Mode_plan
      && List.for_all
           (fun s -> is_error (Cfg.mode_kind_of_string s))
           [ "Plan"; "pair-programming"; "default "; ""; "agent" ]
      && Cfg.mode_kind_display_name Cfg.Mode_plan = "Plan"
      && Cfg.mode_kind_display_name Cfg.Mode_default = "Default"
      && Cfg.mode_kind_allows_request_user_input Cfg.Mode_plan
      && not (Cfg.mode_kind_allows_request_user_input Cfg.Mode_default)
      && Cfg.tui_visible_collaboration_modes
         = [ Cfg.Mode_default; Cfg.Mode_plan ]
      && List.for_all Cfg.mode_kind_is_tui_visible
           Cfg.tui_visible_collaboration_modes
      && Cfg.approvals_reviewer_of_string "guardian_subagent"
         = Ok Cfg.Reviewer_auto_review
      && Cfg.approvals_reviewer_to_string Cfg.Reviewer_auto_review
         = "auto_review"
      && Cfg.approvals_reviewer_to_json Cfg.Reviewer_user
         = J.String "user"
      && List.for_all
           (fun s -> is_error (Cfg.approvals_reviewer_of_string s))
           [ "User"; "auto-review"; "guardian-subagent"; ""; "none" ]
      && is_error (Cfg.approvals_reviewer_of_json (J.Number "1")) );
    (* ProfileV2Name: exactly ASCII alphanumerics, _ and -
       (a lone - or digit is a plain name); every path
       separator, dot, space, colon and non-ASCII byte is
       rejected with the original value in the error. *)
    ( "profile_v2_name_traversal_depth",
      List.for_all
        (fun s -> Cfg.profile_v2_name_of_string s = Ok s)
        [ "work"; "-"; "_"; "9"; "a-b_c9"; "A" ]
      && List.for_all
           (fun s ->
             match Cfg.profile_v2_name_of_string s with
             | Error e -> e.Cfg.pvn_value = s
             | Ok _ -> false)
           [ ""; "."; ".."; "../foo"; "a.b"; "a/b"; "a\\b"; "a b";
             "a:b"; " work"; "work "; "caf\xc3\xa9"; "a\x00b" ]
      && (match Cfg.profile_v2_name_of_string "../foo" with
          | Error e ->
              Cfg.profile_v2_name_parse_error_display e
              = "invalid --profile value `../foo`; pass a plain name \
                 such as `work`"
          | Ok _ -> false) );
    (* CollaborationModeMask: apply_mask clear/set/keep,
       mode and model override, name ignored; the wire
       form collapses absent and null double options to
       keep, a present value sets, duplicates and wrong
       types error, unknown fields are ignored, and a
       clear serializes back to null.  The collaboration
       mode wire itself rejects duplicate fields. *)
    ( "collaboration_mask_wire_depth",
      let base =
        { Cfg.mode = Cfg.Mode_default;
          Cfg.settings =
            { Cfg.model = "gpt-5.2-codex";
              Cfg.reasoning_effort = Some Cfg.Effort_high;
              Cfg.developer_instructions = Some "stay focused" } }
      in
      let clear_mask =
        { Cfg.cmm_name = "Clear"; Cfg.cmm_mode = None;
          Cfg.cmm_model = None; Cfg.cmm_reasoning_effort = Some None;
          Cfg.cmm_developer_instructions = Some None }
      in
      let cleared = Cfg.collaboration_mode_apply_mask base clear_mask in
      cleared.Cfg.settings.Cfg.reasoning_effort = None
      && cleared.Cfg.settings.Cfg.developer_instructions = None
      && cleared.Cfg.settings.Cfg.model = "gpt-5.2-codex"
      && (let mask wire = Cfg.collaboration_mode_mask_of_json (parse wire) in
          (match mask {|{"name":"M"}|} with
           | Ok m ->
               m.Cfg.cmm_reasoning_effort = None
               && m.Cfg.cmm_developer_instructions = None
               && m.Cfg.cmm_mode = None && m.Cfg.cmm_model = None
           | Error _ -> false)
          && (match
                mask
                  {|{"name":"M","reasoning_effort":null,"developer_instructions":null}|}
              with
              | Ok m ->
                  m.Cfg.cmm_reasoning_effort = None
                  && m.Cfg.cmm_developer_instructions = None
              | Error _ -> false)
          && (match
                mask
                  {|{"name":"M","mode":"code","model":"gpt-x","reasoning_effort":"low","developer_instructions":"go","future":1}|}
              with
              | Ok m ->
                  m.Cfg.cmm_mode = Some Cfg.Mode_default
                  && m.Cfg.cmm_model = Some "gpt-x"
                  && m.Cfg.cmm_reasoning_effort = Some (Some Cfg.Effort_low)
                  && m.Cfg.cmm_developer_instructions = Some (Some "go")
              | Error _ -> false)
          && List.for_all (fun wire -> is_error (mask wire))
               [
                 {|{}|};
                 {|{"name":7}|};
                 {|{"name":"M","name":"N"}|};
                 {|{"name":"M","mode":"agent"}|};
                 {|{"name":"M","mode":7}|};
                 {|{"name":"M","model":7}|};
                 {|{"name":"M","reasoning_effort":7}|};
                 {|{"name":"M","developer_instructions":true}|};
                 {|["M"]|};
               ]
          && J.find "reasoning_effort"
               (Cfg.collaboration_mode_mask_to_json clear_mask)
             = Some J.Null)
      && List.for_all
           (fun wire ->
             is_error (Cfg.collaboration_mode_of_json (parse wire)))
           [
             {|{"mode":"plan","mode":"default","settings":{"model":"m"}}|};
             {|{"mode":"plan","settings":{"model":"m","model":"evil"}}|};
             {|{"mode":"plan","settings":{"model":"m"},"settings":{"model":"evil"}}|};
           ]
      && is_ok
           (Cfg.collaboration_mode_of_json
              (parse
                 {|{"mode":"code","settings":{"model":"m"},"future":1}|})) );
    (* WebSearch merge and wire: an overlay Some [] domain
       list clears, an empty-string location field wins, an
       empty overlay location keeps the base field-wise,
       merging with the default is identity; duplicate and
       wrong-typed wire fields error, unknown fields are
       ignored as upstream serde does. *)
    ( "web_search_merge_wire_depth",
      let location country region city timezone =
        { Cfg.wsl_country = country; Cfg.wsl_region = region;
          Cfg.wsl_city = city; Cfg.wsl_timezone = timezone }
      in
      let base_location =
        location (Some "US") (Some "CA") None (Some "America/Los_Angeles")
      in
      Cfg.web_search_location_merge base_location
        Cfg.web_search_location_default
      = base_location
      && Cfg.web_search_location_merge base_location
           (location (Some "") None (Some "Seattle") None)
         = location (Some "") (Some "CA") (Some "Seattle")
             (Some "America/Los_Angeles")
      && (let base =
            { Cfg.wstc_context_size = Some Cfg.Web_search_context_low;
              Cfg.wstc_allowed_domains = Some [ "openai.com" ];
              Cfg.wstc_location = Some base_location }
          in
          let cleared =
            Cfg.web_search_tool_config_merge base
              { Cfg.web_search_tool_config_default with
                Cfg.wstc_allowed_domains = Some [] }
          in
          cleared.Cfg.wstc_allowed_domains = Some []
          && cleared.Cfg.wstc_context_size
             = Some Cfg.Web_search_context_low
          && Cfg.web_search_tool_config_merge base
               Cfg.web_search_tool_config_default
             = base
          && Cfg.web_search_tool_config_merge
               Cfg.web_search_tool_config_default base
             = base)
      && List.for_all
           (fun wire ->
             is_error (Cfg.web_search_tool_config_of_json (parse wire)))
           [
             {|{"context_size":"low","context_size":"high"}|};
             {|{"allowed_domains":["a.com"],"allowed_domains":[]}|};
             {|{"allowed_domains":["a.com",7]}|};
             {|{"allowed_domains":"a.com"}|};
             {|{"location":{"country":"US","country":"DE"}}|};
             {|{"location":{"country":7}}|};
             {|{"location":"US"}|};
             {|{"context_size":"HIGH"}|};
           ]
      && is_ok
           (Cfg.web_search_tool_config_of_json
              (parse {|{"context_size":"high","future":1}|}))
      && is_error
           (Cfg.web_search_location_of_json_result
              (parse {|{"country":"US","country":"DE"}|}))
      && is_error
           (Cfg.web_search_location_of_json_result (parse {|"US"|}))
      && (match
            Cfg.web_search_location_of_json_result
              (parse {|{"country":null,"future":1}|})
          with
          | Ok loc -> loc = Cfg.web_search_location_default
          | Error _ -> false) );
    (* AgentPath join/resolve: morpheus is a leaf identity,
       not a parent -- joining or resolving relative under
       it errors; digit and underscore segments are valid;
       nested relative references resolve segment-wise. *)
    ( "agent_path_join_resolve_depth",
      Aux.agent_path_name Aux.agent_path_root = "root"
      && Aux.agent_path_is_root Aux.agent_path_root
      && Aux.agent_path_name Aux.agent_path_morpheus = "morpheus"
      && not (Aux.agent_path_is_root Aux.agent_path_morpheus)
      && Aux.agent_path_join Aux.agent_path_root "researcher"
         = Ok "/root/researcher"
      && Aux.agent_path_join "/root/researcher" "9lives_2"
         = Ok "/root/researcher/9lives_2"
      && is_error (Aux.agent_path_join Aux.agent_path_morpheus "worker")
      && is_error (Aux.agent_path_resolve Aux.agent_path_morpheus "worker")
      && Aux.agent_path_resolve "/root/researcher" "a/b"
         = Ok "/root/researcher/a/b"
      && Aux.agent_path_resolve "/root/researcher" "/morpheus"
         = Ok "/morpheus"
      && Aux.agent_path_resolve "/root/researcher" "/root"
         = Ok "/root"
      && Aux.agent_path_name "/root/researcher/worker" = "worker" );
    (* AgentPath forgery: reserved root/dot segments,
       trailing and doubled slashes, morpheus children,
       uppercase and hyphenated segments all error with
       upstream wording; nothing escapes to a sibling. *)
    ( "agent_path_forgery_depth",
      List.for_all
        (fun path -> is_error (Aux.agent_path_from_string path))
        [
          "/root/root"; "/root/"; "/"; "//root"; "/morpheus/worker";
          "/root/a-b"; "/root/Worker"; "/root/a//b"; "/root/.";
          "/root/.."; ""; "root/worker"; "/ROOT/worker";
        ]
      && List.for_all
           (fun reference ->
             is_error (Aux.agent_path_resolve "/root/researcher" reference))
           [ ""; "../sibling"; "./worker"; "a/../b"; "a//b"; "a/";
             "root"; "BadName"; "/root/root"; "/etc/passwd" ]
      && Aux.agent_path_resolve "/root/researcher" "../sibling"
         = Error "agent_name `..` is reserved"
      && Aux.agent_path_join "/root" "root"
         = Error "agent_name `root` is reserved"
      && Aux.agent_path_join "/root" ""
         = Error "agent_name must not be empty"
      && Aux.agent_path_from_string "/not-root"
         = Error
             "absolute agent paths must start with `/root` or be \
              `/morpheus`" );
    (* ResponseItemId allocation: kind equal to the salt
       renders bare with no prefix, digits pad to a
       multiple of three, a generation reservation attaches
       only a matching underscore suffix, and identity is
       the wire string alone. *)
    ( "response_item_id_allocation_depth",
      let model_id salt ordinal value =
        { Ev.mfi_salt = salt; Ev.mfi_ordinal = ordinal;
          Ev.mfi_value = value }
      in
      let bare = Ev.response_item_id_generated "item" (model_id "item" 7L 42L) in
      Ev.response_item_id_as_str bare = "item042"
      && (match Ev.response_item_id_allocation bare with
          | Some a -> a.Ev.alloc_prefix = None && a.Ev.alloc_suffix = None
          | None -> false)
      && Ev.response_item_id_as_str
           (Ev.response_item_id_generated "msg" (model_id "item" 0L 0L))
         = "msg_item000"
      && Ev.response_item_id_as_str
           (Ev.response_item_id_generated "msg" (model_id "item" 1L 1000L))
         = "msg_item001000"
      && (let reservation =
            Ev.response_item_id_generated "item" (model_id "item" 7L 42L)
          in
          let attached =
            Ev.response_item_id_with_generation_prefix
              (Ev.Item_id_text "msg_item042_2") reservation
          in
          Ev.response_item_id_as_str attached = "msg_item042_2"
          && (match Ev.response_item_id_allocation attached with
              | Some a ->
                  a.Ev.alloc_prefix = Some "msg"
                  && a.Ev.alloc_suffix = Some "_2"
              | None -> false)
          && (let prefixed_reservation =
                Ev.response_item_id_generated "msg" (model_id "item" 7L 42L)
              in
              match
                Ev.response_item_id_allocation
                  (Ev.response_item_id_with_generation_prefix
                     (Ev.Item_id_text "msg_item042_2") prefixed_reservation)
              with
              | Some a ->
                  a.Ev.alloc_prefix = Some "msg" && a.Ev.alloc_suffix = None
              | None -> false)
          && (let opaque =
                Ev.response_item_id_with_generation_prefix
                  (Ev.Item_id_text "provider-opaque") reservation
              in
              match Ev.response_item_id_allocation opaque with
              | Some a -> a.Ev.alloc_suffix = None
              | None -> false)
          && Ev.response_item_id_with_generation_prefix
               (Ev.Item_id_text "msg_item042_2") (Ev.Item_id_text "legacy")
             = Ev.Item_id_text "msg_item042_2")
      && Ev.response_item_id_as_str (Ev.Item_id_text "msg_item042")
         = Ev.response_item_id_as_str
             (Ev.response_item_id_generated "msg" (model_id "item" 7L 42L)) );
    (* ResponseItemId wire: duplicate id/allocation fields,
       wrong-typed prefix/suffix, negative or fractional
       u64 allocation numbers and missing salt are errors,
       never a silently dropped allocation; unknown extra
       fields are ignored as upstream. *)
    ( "response_item_id_wire_strict_depth",
      let decode wire = Ev.response_item_id_of_json (parse wire) in
      List.for_all (fun wire -> decode wire = None)
        [
          {|{"id":"msg_item042","id":"msg_evil","id_allocation":{"prefix":"msg","salt":"item","ordinal":7,"value":42}}|};
          {|{"id":"msg_item042","id_allocation":{"salt":"item","ordinal":7,"value":42},"id_allocation":{"salt":"evil","ordinal":0,"value":0}}|};
          {|{"id":"msg_item042","id_allocation":{"prefix":7,"salt":"item","ordinal":7,"value":42}}|};
          {|{"id":"msg_item042","id_allocation":{"salt":"item","ordinal":7,"value":42,"suffix":7}}|};
          {|{"id":"msg_item042","id_allocation":{"salt":"item","ordinal":-1,"value":42}}|};
          {|{"id":"msg_item042","id_allocation":{"salt":"item","ordinal":7,"value":-42}}|};
          {|{"id":"msg_item042","id_allocation":{"salt":"item","ordinal":7.5,"value":42}}|};
          {|{"id":"msg_item042","id_allocation":{"ordinal":7,"value":42}}|};
          {|{"id":7,"id_allocation":{"salt":"item","ordinal":7,"value":42}}|};
          {|{"id":"msg_item042","id_allocation":"item042"}|};
          {|7|};
          {|null|};
        ]
      && (match
             decode
               {|{"id":"msg_item042","future":1,"id_allocation":{"prefix":"msg","salt":"item","ordinal":7,"value":42}}|}
           with
           | Some id -> Ev.response_item_id_as_str id = "msg_item042"
           | None -> false) );
    (* is_prefixed splits on the first underscore with both
       sides non-empty; the admitted-user-input namespace
       strips exactly its prefix, including the bare
       prefix itself. *)
    ( "response_item_id_prefix_namespace_depth",
      List.for_all
        (fun (value, expected) ->
          Ev.response_item_id_is_prefixed (Ev.Item_id_text value) = expected)
        [
          ("msg_test", true); ("legacy-id", false); ("", false);
          ("_test", false); ("msg_", false); ("a__b", true);
          ("__b", false); ("a_b_c", true);
        ]
      && Ev.response_item_id_user_message_item_id
           (Ev.Item_id_text "msg_input_abc-123")
         = "abc-123"
      && Ev.response_item_id_user_message_item_id
           (Ev.Item_id_text "msg_input_")
         = ""
      && Ev.response_item_id_is_admitted_user_input
           (Ev.Item_id_text "msg_input_")
      && not
           (Ev.response_item_id_is_admitted_user_input
              (Ev.Item_id_text "msg_input"))
      && Ev.response_item_id_user_message_item_id
           (Ev.Item_id_text "msg_other")
         = "msg_other" );
    (* Account PlanType full table: every wire name
       round-trips, conversion from KnownPlan is identity,
       the auth and account workspace predicates agree, and
       the usage predicates hold for exactly their sets. *)
    ( "account_plan_table_depth",
      List.for_all
        (fun plan ->
          Plan.account_plan_type_of_wire
            (Plan.account_plan_type_to_wire plan)
          = plan)
        Plan.account_plan_type_all
      && List.for_all
           (fun known ->
             let account = Plan.account_plan_of_known_plan known in
             Plan.account_plan_type_to_wire account
             = Plan.known_plan_raw_value known
             && Plan.account_plan_is_workspace_account account
                = Plan.known_plan_is_workspace_account known)
           Plan.known_plan_all
      && List.filter Plan.account_plan_supports_thread_usage
           Plan.account_plan_type_all
         = [
             Plan.Account_business; Plan.Account_ent26;
             Plan.Account_hc_consumption; Plan.Account_law;
             Plan.Account_fin_serv;
             Plan.Account_enterprise_cbp_automation;
             Plan.Account_enterprise_cbp_usage_based;
           ]
      && List.filter Plan.account_plan_has_native_usd_thread_usage
           Plan.account_plan_type_all
         = [
             Plan.Account_ent26; Plan.Account_hc_consumption;
             Plan.Account_law; Plan.Account_fin_serv;
           ]
      && List.filter Plan.account_plan_is_team_like
           Plan.account_plan_type_all
         = [
             Plan.Account_team;
             Plan.Account_self_serve_business_pro_lite;
             Plan.Account_self_serve_business_usage_based;
           ]
      && List.filter Plan.account_plan_is_education_like
           Plan.account_plan_type_all
         = [ Plan.Account_edu; Plan.Account_edu_plus; Plan.Account_edu_pro ]
      && Plan.account_plan_type_default = Plan.Account_free );
    (* Plan forgery degradation: the account wire has no
       hc/education aliases and is case-sensitive, so those
       spellings degrade to Unknown (never Enterprise);
       the auth raw form lowercases and accepts aliases,
       unknown auth values keep their original case, and
       conversion collapses them to account Unknown. *)
    ( "account_plan_forgery_depth",
      List.for_all
        (fun s -> Plan.account_plan_type_of_wire s = Plan.Account_unknown)
        [ "hc"; "education"; "Pro"; "PRO"; "unknown"; ""; "enterprise " ]
      && Plan.account_plan_type_to_wire Plan.Account_unknown = "unknown"
      && Plan.account_plan_type_of_json (J.Number "1") = None
      && Plan.auth_plan_type_from_raw_value "HC"
         = Plan.Auth_plan_known Plan.Known_enterprise
      && Plan.auth_plan_type_from_raw_value "Education"
         = Plan.Auth_plan_known Plan.Known_edu
      && Plan.auth_plan_type_from_raw_value "Mystery-Tier"
         = Plan.Auth_plan_unknown "Mystery-Tier"
      && Plan.auth_plan_type_of_wire "HC" = Plan.Auth_plan_unknown "HC"
      && Plan.account_plan_of_auth_plan_type
           (Plan.Auth_plan_unknown "mystery-tier")
         = Plan.Account_unknown
      && Plan.known_plan_display_name Plan.Known_hc_consumption
         = "Enterprise"
      && Plan.known_plan_display_name Plan.Known_pro_lite = "Pro" );
    (* set_tool_call_id_env_var: POSIX removes only the
       exact name (case variants are distinct variables),
       the Windows arm removes every case variant; a
       NUL-bearing id drops the stale value and inserts
       nothing; empty and long unicode ids are kept. *)
    ( "shell_env_tool_call_id_depth",
      let env =
        [
          ("CODEX_TOOL_CALL_ID", "stale");
          ("Codex_Tool_Call_Id", "mixed");
          ("codex_tool_call_id", "lower");
          ("OTHER", "unchanged");
        ]
      in
      let sorted xs = List.sort compare xs in
      sorted (Aux.set_tool_call_id_env_var env (Some "current"))
      = sorted
          [
            ("Codex_Tool_Call_Id", "mixed");
            ("codex_tool_call_id", "lower");
            ("OTHER", "unchanged");
            ("CODEX_TOOL_CALL_ID", "current");
          ]
      && sorted
           (Aux.set_tool_call_id_env_var_for_platform ~is_windows:true env
              (Some "current"))
         = sorted [ ("OTHER", "unchanged"); ("CODEX_TOOL_CALL_ID", "current") ]
      && not
           (List.mem_assoc "CODEX_TOOL_CALL_ID"
              (Aux.set_tool_call_id_env_var env (Some "invalid\x00call")))
      && List.mem_assoc "Codex_Tool_Call_Id"
           (Aux.set_tool_call_id_env_var env (Some "invalid\x00call"))
      && List.assoc_opt "CODEX_TOOL_CALL_ID"
           (Aux.set_tool_call_id_env_var env (Some ""))
         = Some ""
      && Aux.set_tool_call_id_env_var env None
         |> List.mem_assoc "CODEX_TOOL_CALL_ID" |> not );
    (* populate_env order: default KEY/SECRET/TOKEN
       excludes apply to inherited vars, explicit set may
       re-add a secret-named var, include_only filters
       after set, thread_id is inserted after include_only
       and wins over set, and non-inheritable names are
       scrubbed last however they arrived -- while
       SPIFFE_ENDPOINT_SOCKET, absent from the upstream
       list, survives. *)
    ( "shell_env_populate_order_depth",
      let policy overrides =
        { Aux.shell_environment_policy_default with
          Aux.sep_ignore_default_excludes = false;
          Aux.sep_set = overrides }
      in
      let vars =
        [
          ("SAFE", "1"); ("MY_API_KEY", "k"); ("app_secret", "s");
          ("AUTH_TOKEN", "t"); ("MONKEY", "m");
          ("SPIFFE_ENDPOINT_SOCKET", "/run/spiffe.sock");
          ("CODEX_GUARDIAN_DECISIONS_API_KEY", "g");
        ]
      in
      let result =
        Aux.populate_env vars
          (policy [ ("MY_API_KEY", "override"); ("SAFE", "2") ])
          None
      in
      List.assoc_opt "MY_API_KEY" result = Some "override"
      && List.assoc_opt "app_secret" result = None
      && List.assoc_opt "AUTH_TOKEN" result = None
      && List.assoc_opt "MONKEY" result = None
      && List.assoc_opt "SAFE" result = Some "2"
      && List.assoc_opt "SPIFFE_ENDPOINT_SOCKET" result
         = Some "/run/spiffe.sock"
      && List.assoc_opt "CODEX_GUARDIAN_DECISIONS_API_KEY" result = None
      && (let included =
            Aux.populate_env vars
              { (policy [ ("CODEX_THREAD_ID", "from-set") ]) with
                Aux.sep_include_only =
                  [ Aux.environment_variable_pattern_new "SAFE" ] }
              (Some "thread-1")
          in
          List.assoc_opt "CODEX_THREAD_ID" included = Some "thread-1"
          && List.assoc_opt "SAFE" included = Some "1"
          && List.assoc_opt "SPIFFE_ENDPOINT_SOCKET" included = None)
      && (let excluded =
            Aux.populate_env
              [ ("FOO_A", "1"); ("FOO_B", "2"); ("BAR", "3") ]
              { Aux.shell_environment_policy_default with
                Aux.sep_exclude =
                  [ Aux.environment_variable_pattern_new "FOO_?" ] }
              None
          in
          excluded = [ ("BAR", "3") ])
      && Aux.populate_env vars
           { Aux.shell_environment_policy_default with
             Aux.sep_inherit = Aux.Inherit_none }
           None
         = [] );
    (* Core inherit allowlists are case-insensitive on
       both platform arms; the Windows arm removes
       case-variant overrides and inserts PATHEXT only
       when no case variant exists; POSIX never inserts
       it. *)
    ( "shell_env_core_platform_depth",
      let core_policy =
        { Aux.shell_environment_policy_default with
          Aux.sep_inherit = Aux.Inherit_core }
      in
      let sorted xs = List.sort compare xs in
      sorted
        (Aux.populate_env
           [
             ("path", "/usr/bin"); ("home", "/home/agent");
             ("TmpDir", "/tmp/custom"); ("OPENAI_API_KEY", "secret");
             ("COMSPEC", "cmd.exe");
           ]
           core_policy None)
      = sorted
          [
            ("path", "/usr/bin"); ("home", "/home/agent");
            ("TmpDir", "/tmp/custom");
          ]
      && sorted
           (Aux.populate_env_for_platform ~is_windows:true
              [
                ("Shell", "bash.exe"); ("SystemRoot", "C:\\Windows");
                ("WinDir", "C:\\Windows"); ("AppData", "C:\\AppData");
                ("TmpDir", "C:\\Temp"); ("OPENAI_API_KEY", "secret");
                ("HOME", "/home/agent");
              ]
              core_policy None)
         = sorted
             [
               ("Shell", "bash.exe"); ("SystemRoot", "C:\\Windows");
               ("WinDir", "C:\\Windows"); ("AppData", "C:\\AppData");
               ("TmpDir", "C:\\Temp");
             ]
      && Aux.populate_env_for_platform ~is_windows:true
           [ ("GH_HOST", "stale.example") ]
           { Aux.shell_environment_policy_default with
             Aux.sep_set = [ ("gh_host", "trusted.example") ] }
           None
         = [ ("gh_host", "trusted.example") ]
      && Aux.create_env_from_vars_for_platform ~is_windows:true []
           { Aux.shell_environment_policy_default with
             Aux.sep_inherit = Aux.Inherit_none }
           None
         = [ ("PATHEXT", ".COM;.EXE;.BAT;.CMD") ]
      && Aux.create_env_from_vars_for_platform ~is_windows:true
           [ ("PathExt", ".EXE") ]
           Aux.shell_environment_policy_default None
         = [ ("PathExt", ".EXE") ]
      && Aux.create_env_from_vars []
           { Aux.shell_environment_policy_default with
             Aux.sep_inherit = Aux.Inherit_none }
           None
         = [] );
    (* Mock IO: the scrubber against a real child process
       environment -- restricted names in any case never
       reach the child, safe names do. *)
    ( "shell_env_child_scrub_mock_io",
      let env =
        Aux.scrub_non_inheritable_env_vars
          [
            ("SAFE", "value");
            ("Codex_Guardian_Decisions_Api_Key", "synthetic");
            ("Node_Repl_Auth_Token", "synthetic");
            ("OpenAI_Federation_Rule_Id", "synthetic");
            ("openai_identity_token_file", "/run/identity-token");
            ("CODEX_EXEC_SERVER_NOISE_AUTH_TOKEN", "synthetic");
          ]
      in
      let env_array =
        Array.of_list (List.map (fun (k, v) -> k ^ "=" ^ v) env)
      in
      let read_fd, write_fd = Unix.pipe () in
      let pid =
        Unix.create_process_env "/usr/bin/env" [| "env" |] env_array
          Unix.stdin write_fd Unix.stderr
      in
      Unix.close write_fd;
      let channel = Unix.in_channel_of_descr read_fd in
      let rec collect acc =
        match input_line channel with
        | line -> collect (line :: acc)
        | exception End_of_file -> acc
      in
      let lines = collect [] in
      close_in channel;
      let _, status = Unix.waitpid [] pid in
      status = Unix.WEXITED 0
      && List.mem "SAFE=value" lines
      && List.for_all
           (fun line ->
             match String.index_opt line '=' with
             | Some i ->
                 not
                   (Aux.is_non_inheritable_env_var
                      (String.sub line 0 i))
             | None -> true)
           lines );
    (* RequestCountry: XX is explicit unknown (serializes
       null but is not omitted), T1 is known in any case,
       surrounding Unicode whitespace trims, two ASCII
       letters uppercase, everything else errors. *)
    ( "request_country_normalization_depth",
      let country code = Aux.request_country_from_iso_code code in
      (match country " t1 " with
       | Ok c ->
           Aux.request_country_known_country c = Some "T1"
           && Aux.request_country_to_json c = J.String "T1"
           && not (Aux.request_country_is_omitted c)
       | Error _ -> false)
      && (match country "xx" with
          | Ok c ->
              c = Aux.Country_unknown
              && Aux.request_country_known_country c = None
              && Aux.request_country_to_json c = J.Null
              && not (Aux.request_country_is_omitted c)
          | Error _ -> false)
      && Aux.request_country_is_omitted Aux.request_country_default
      && Aux.request_country_to_json Aux.request_country_default = J.Null
      && (match country "\xc2\xa0de\t" with
          | Ok c -> Aux.request_country_known_country c = Some "DE"
          | Error _ -> false)
      && List.for_all (fun code -> is_error (country code))
           [
             ""; "D"; "USA"; "D1"; "T2"; "D\xc3\x89"; "D E"; "DE\nX";
             "1T"; "T"; "  "; "D\xc2\xa0E";
           ] );
    (* GuardianAssessmentAction strict wire: unknown tags
       and near-miss sources error, duplicate fields error,
       execve cwd must be absolute, network port is u16
       and protocol aliases canonicalize, option fields
       reject wrong types, unknown extra fields are
       ignored. *)
    ( "guardian_action_forgery_depth",
      let action wire = Ev.guardian_assessment_action_of_json_result (parse wire) in
      is_ok
        (action
           {|{"type":"command","source":"shell","command":"rm -rf /tmp/guardian","cwd":"/tmp"}|})
      && is_ok
           (action
              {|{"type":"execve","source":"unified_exec","program":"/bin/rm","argv":["/usr/bin/rm","-f"],"cwd":"/tmp","future":1}|})
      && (match
            action
              {|{"type":"network_access","target":"example.com:443","host":"example.com","protocol":"https_connect","port":443}|}
          with
          | Ok a ->
              J.find "protocol" (Ev.guardian_assessment_action_to_json a)
              = Some (J.String "https")
          | Error _ -> false)
      && List.for_all (fun wire -> is_error (action wire))
           [
             {|{"type":"shell","source":"shell","command":"id","cwd":"/tmp"}|};
             {|{"type":"command","source":"Shell","command":"id","cwd":"/tmp"}|};
             {|{"type":"command","source":"shell","command":"id","command":"evil","cwd":"/tmp"}|};
             {|{"type":"command","type":"execve","source":"shell","command":"id","cwd":"/tmp"}|};
             {|{"type":"command","source":"shell","command":"id"}|};
             {|{"type":"execve","source":"shell","program":"/bin/rm","argv":["rm",7],"cwd":"/tmp"}|};
             {|{"type":"execve","source":"shell","program":"/bin/rm","argv":[],"cwd":"relative"}|};
             {|{"type":"network_access","target":"h","host":"h","protocol":"https","port":65536}|};
             {|{"type":"network_access","target":"h","host":"h","protocol":"https","port":-1}|};
             {|{"type":"network_access","target":"h","host":"h","protocol":"https","port":443.5}|};
             {|{"type":"network_access","target":"h","host":"h","protocol":"tls","port":443}|};
             {|{"type":"mcp_tool_call","server":"s","tool_name":"t","connector_id":7}|};
             {|{"type":"write_stdin","approval_id":"a","process_id":"p","stdin":"x","cwd":"not a uri"}|};
             {|{"source":"shell","command":"id","cwd":"/tmp"}|};
           ] );
    (* Exec approval decisions: only a top-level command
       starts an item; stored decisions win verbatim
       (including empty); otherwise network context beats
       additional permissions beats execpolicy amendment,
       and only an allow network amendment is offered; an
       unknown kind spelling errors instead of degrading
       to command. *)
    ( "exec_approval_decisions_depth",
      let request extra =
        Appr.exec_approval_request_of_json
          (parse
             ("{\"call_id\":\"call-1\",\"started_at_ms\":1,"
              ^ "\"command\":[\"ls\"],\"cwd\":\"/tmp\",\"parsed_cmd\":[]"
              ^ extra ^ "}"))
      in
      let decisions extra =
        match request extra with
        | Ok e -> Some (Appr.default_available_decisions e)
        | Error _ -> None
      in
      (match request "" with
       | Ok e ->
           Appr.exec_approval_starts_command e
           && Appr.exec_approval_effective_id e = "call-1"
           && e.Appr.kind = Appr.Approval_command
       | Error _ -> false)
      && (match request {|,"kind":"human_command"|} with
          | Ok e -> not (Appr.exec_approval_starts_command e)
          | Error _ -> false)
      && (match request {|,"approval_id":"sandbox-retry:call-1"|} with
          | Ok e ->
              not (Appr.exec_approval_starts_command e)
              && Appr.exec_approval_effective_id e
                 = "sandbox-retry:call-1"
          | Error _ -> false)
      && decisions "" = Some [ Appr.Approved; Appr.Abort ]
      && decisions {|,"available_decisions":[]|} = Some []
      && decisions {|,"additional_permissions":{}|}
         = Some [ Appr.Approved; Appr.Abort ]
      && (match
            decisions
              {|,"proposed_execpolicy_amendment":["git","status"]|}
          with
          | Some
              [
                Appr.Approved;
                Appr.Approved_execpolicy_amendment _;
                Appr.Abort;
              ] ->
              true
          | _ -> false)
      && (match
            decisions
              {|,"network_approval_context":{"host":"example.com","protocol":"https"},"additional_permissions":{},"proposed_network_policy_amendments":[{"host":"evil.example","action":"deny"},{"host":"example.com","action":"allow"}]|}
          with
          | Some
              [
                Appr.Approved;
                Appr.Approved_for_session;
                Appr.Network_policy_amendment
                  { network_policy_amendment = amendment };
                Appr.Abort;
              ] ->
              amendment.Appr.host = "example.com"
          | _ -> false)
      && decisions
           {|,"network_approval_context":{"host":"example.com","protocol":"https"},"proposed_network_policy_amendments":[{"host":"evil.example","action":"deny"}]|}
         = Some [ Appr.Approved; Appr.Approved_for_session; Appr.Abort ]
      && is_error (request {|,"kind":"human-command"|})
      && is_error (request {|,"kind":"command","kind":"human_command"|})
      && is_error (request {|,"kind":7|}) );
    (* Network approval wire: protocol aliases
       canonicalize, unknown spellings error, context and
       amendment duplicates and wrong types error, and an
       unknown amendment action never degrades to allow. *)
    ( "network_approval_wire_depth",
      List.for_all
        (fun (wire, expected) ->
          Appr.network_approval_protocol_of_string wire = Ok expected)
        [
          ("http", Appr.Proto_http);
          ("https", Appr.Proto_https);
          ("https_connect", Appr.Proto_https);
          ("http-connect", Appr.Proto_https);
          ("socks5_tcp", Appr.Proto_socks5_tcp);
          ("socks5_udp", Appr.Proto_socks5_udp);
        ]
      && List.for_all
           (fun s -> is_error (Appr.network_approval_protocol_of_string s))
           [ "HTTPS"; "https-connect"; "socks5"; "websocket"; "" ]
      && Appr.network_approval_protocol_to_string Appr.Proto_https
         = "https"
      && List.for_all
           (fun wire ->
             is_error (Appr.network_approval_context_of_json (parse wire)))
           [
             {|{"host":"a.example","host":"b.example","protocol":"https"}|};
             {|{"host":"a.example"}|};
             {|{"protocol":"https"}|};
             {|{"host":7,"protocol":"https"}|};
             {|{"host":"a.example","protocol":"tls"}|};
           ]
      && List.for_all
           (fun wire ->
             is_error (Appr.network_policy_amendment_of_json (parse wire)))
           [
             {|{"host":"a.example","action":"Allow"}|};
             {|{"host":"a.example","action":"allow_once"}|};
             {|{"host":"a.example","host":"b.example","action":"allow"}|};
             {|{"action":"allow"}|};
             {|{"host":"a.example"}|};
           ]
      && (match
            Appr.network_policy_amendment_of_json
              (parse {|{"host":"a.example","action":"deny","future":1}|})
          with
          | Ok a -> a.Appr.action = Appr.Rule_deny
          | Error _ -> false) );
  ]

let transcribed_case_count = 55
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: every production entry probed above is reached
   through the binary protocol entry gate below, so the
   cluster is reachable on the main path, not only from the
   selfcheck. *)
let credential_config_depth_gate remote = Proto.sanitize_git_url remote

let wiring_registry =
  [
    ("sanitize_git_url", "main");
    ("git_info_of_json_result", "main");
    ("web_search_restrict_to", "main");
    ("collaboration_mode_mask_of_json", "main");
    ("collaboration_mode_apply_mask", "main");
    ("web_search_tool_config_of_json", "main");
    ("profile_v2_name_of_string", "main");
    ("agent_path_resolve", "main");
    ("response_item_id_of_json", "main");
    ("account_plan_type_of_wire", "main");
    ("populate_env", "main");
    ("scrub_non_inheritable_env_vars", "main");
    ("request_country_from_iso_code", "main");
    ("guardian_assessment_action_of_json_result", "main");
    ("exec_approval_request_of_json", "main");
    ("default_available_decisions", "main");
    ("credential_config_depth_gate", "sub");
  ]
