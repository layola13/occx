(* Unit-test transcription round 21: config edit persistence slice
   (core/src/config/edit_tests.rs, 46 fns incl. test_case arms)
   plus code-derived arms for the untested bodies in the same
   slice (service-tier flex/clear, subagent v2 override counting,
   empty-edit no-create, invalid-document no-overwrite, oss
   provider rejection leaving no file, selected-file fallback).
   Independent caliber: not merged into any prior series.

   Lion four-class: pure semantic (edit -> persisted document
   semantics, exact bytes where upstream asserts exact bytes,
   parsed equality where upstream parses); mock IO (real temp
   codex homes, real symlink chain/cycle, selected config file);
   blocked sub-arms only (tokio spawn_blocking apply wrapper --
   the blocking verdict it delegates to is pinned; ConfigBuilder
   effective_agent_max_threads -- CLI-over-user precedence is
   pinned at the merge layer in this partition, the core builder
   body stays with its owning track; Windows project-trust key
   spelling -- POSIX arm pinned); implementation detail (temp
   file naming of the atomic write, HashMap iteration order --
   nux counts are sorted here as upstream sorts entries).
   Negative probes resident, fail-open first: a symlink cycle
   never writes through the cycle, clearing a missing path never
   creates config.toml, custom notification filters reject a
   boolean toggle and leave the file byte-identical, an invalid
   or legacy oss provider never persists, legacy profile contents
   are never rewritten by root model edits, a structured feature
   toggle never drops its nested settings (credential broker
   included), an invalid existing document is never overwritten. *)

module T = Codex_config.Codex_toml
module Ty = Codex_config.Codex_config_toml_types
module E = Codex_config.Codex_toml_edit
module M = Codex_config.Codex_config_merge

let failures = ref 0
let total = ref 0

let check name ok =
  incr total;
  if not ok then (
    incr failures;
    Printf.printf "FAIL %s\n%!" name)

let counter = ref 0

let fresh_home () =
  incr counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-edit-persist-%d-%d" (Unix.getpid ()) !counter)
  in
  Unix.mkdir dir 0o755;
  dir

let config_path home = Filename.concat home "config.toml"

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let buf = Buffer.create 256 in
  (try
     while true do
       Buffer.add_channel buf ic 4096
     done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

let seed home contents = write_file (config_path home) contents
let contents home = read_file (config_path home)
let exists path = Sys.file_exists path

let rec canon = function
  | T.Table entries ->
      T.Table
        (List.sort
           (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (k, v) -> (k, canon v)) entries))
  | T.Array xs -> T.Array (List.map canon xs)
  | v -> v

let parsed_eq text expected =
  match (T.parse text, T.parse expected) with
  | Ok a, Ok b -> canon a = canon b
  | _ -> false

let rec get_path value = function
  | [] -> Some value
  | key :: rest -> (
      match value with
      | T.Table entries -> (
          match List.assoc_opt key entries with
          | Some v -> get_path v rest
          | None -> None)
      | _ -> None)

let get_in_text text segments =
  match T.parse text with Ok v -> get_path v segments | Error _ -> None

let contains haystack needle =
  let n = String.length needle and m = String.length haystack in
  let rec go i = i + n <= m && (String.sub haystack i n = needle || go (i + 1)) in
  go 0

let apply home edits = E.apply_blocking ~codex_home:home edits

let builder_apply builder = E.builder_apply_blocking builder

let set_model model effort =
  E.Set_model { model; effort }

let () =
  (* ---------- model / service tier / custom paths ---------- *)
  check "blocking_set_model_top_level"
    (let home = fresh_home () in
     apply home [ set_model (Some "gpt-5.4") (Some "high") ] = Ok ()
     && contents home
        = "model = \"gpt-5.4\"\nmodel_reasoning_effort = \"high\"\n");
  check "set_service_tier_default"
    (let home = fresh_home () in
     builder_apply
       (E.builder_set_service_tier (E.builder_new ~codex_home:home)
          (Some "default"))
     = Ok ()
     && contents home = "service_tier = \"default\"\n");
  check "set_service_tier_priority_as_fast"
    (let home = fresh_home () in
     builder_apply
       (E.builder_set_service_tier (E.builder_new ~codex_home:home)
          (Some "priority"))
     = Ok ()
     && contents home = "service_tier = \"fast\"\n");
  check "set_service_tier_preserves_unknown"
    (let home = fresh_home () in
     builder_apply
       (E.builder_set_service_tier (E.builder_new ~codex_home:home)
          (Some "experimental-tier-id"))
     = Ok ()
     && contents home = "service_tier = \"experimental-tier-id\"\n");
  check "set_service_tier_flex_and_clear"
    (* code-derived: Flex config spelling, None clears the key *)
    (let home = fresh_home () in
     seed home "service_tier = \"fast\"\nmodel = \"gpt-5.4\"\n";
     builder_apply
       (E.builder_set_service_tier (E.builder_new ~codex_home:home)
          (Some "flex"))
     = Ok ()
     && contains (contents home) "service_tier = \"flex\""
     && builder_apply
          (E.builder_set_service_tier (E.builder_new ~codex_home:home) None)
        = Ok ()
     && get_in_text (contents home) [ "service_tier" ] = None
     && get_in_text (contents home) [ "model" ] = Some (T.String "gpt-5.4"));
  check "builder_with_edits_applies_custom_paths"
    (let home = fresh_home () in
     builder_apply
       (E.builder_with_edits (E.builder_new ~codex_home:home)
          [ E.Set_path { segments = [ "enabled" ]; value = T.Boolean true } ])
     = Ok ()
     && contents home = "enabled = true\n");

  (* ---------- structured feature toggles ---------- *)
  check "multi_agent_v2_feature_toggle_preserves_nested_configuration"
    (let home = fresh_home () in
     seed home
       "[features.multi_agent_v2]\nenabled = true\nsubagent_usage_hint_text = \"Delegate carefully.\"\n";
     builder_apply
       (E.builder_set_feature_enabled (E.builder_new ~codex_home:home)
          ~key:"multi_agent_v2" ~enabled:false)
     = Ok ()
     && parsed_eq (contents home)
          "[features.multi_agent_v2]\nenabled = false\nsubagent_usage_hint_text = \"Delegate carefully.\"\n"
     && builder_apply
          (E.builder_set_feature_enabled (E.builder_new ~codex_home:home)
             ~key:"multi_agent_v2" ~enabled:true)
        = Ok ()
     && parsed_eq (contents home)
          "[features.multi_agent_v2]\nenabled = true\nsubagent_usage_hint_text = \"Delegate carefully.\"\n");
  check "feature_toggle_preserves_nested_setting_sleep_mode"
    (let home = fresh_home () in
     seed home "[features.sleep_tool]\nmode = \"always_on\"\n";
     List.for_all
       (fun enabled ->
         builder_apply
           (E.builder_set_feature_enabled (E.builder_new ~codex_home:home)
              ~key:"sleep_tool" ~enabled)
         = Ok ()
         && parsed_eq (contents home)
              (Printf.sprintf
                 "[features.sleep_tool]\nenabled = %b\nmode = \"always_on\"\n"
                 enabled))
       [ false; true ]);
  check "feature_toggle_preserves_nested_setting_subagent_messages"
    (let home = fresh_home () in
     seed home "[features.send_message_to_user_async]\nsubagents = true\n";
     List.for_all
       (fun enabled ->
         builder_apply
           (E.builder_set_feature_enabled (E.builder_new ~codex_home:home)
              ~key:"send_message_to_user_async" ~enabled)
         = Ok ()
         && parsed_eq (contents home)
              (Printf.sprintf
                 "[features.send_message_to_user_async]\nroot_agent = %b\nsubagents = true\n"
                 enabled))
       [ false; true ]);
  check "network_proxy_feature_toggle_preserves_credential_broker_configuration"
    (let cases =
       [
         ( "[features]\nnetwork_proxy = true\n",
           "[features]\n",
           "[features]\nnetwork_proxy = true\n" );
         ( "[features.network_proxy]\nenabled = true\ncredential_broker = true\ndomains = { \"github.com\" = \"allow\" }\n",
           "[features.network_proxy]\nenabled = false\ncredential_broker = true\ndomains = { \"github.com\" = \"allow\" }\n",
           "[features.network_proxy]\nenabled = true\ncredential_broker = true\ndomains = { \"github.com\" = \"allow\" }\n" );
         ( "[features.network_proxy]\nenabled = true\ncredentials = { vendor = { env = [\"VENDOR_TOKEN\"] } }\n",
           "[features.network_proxy]\nenabled = false\ncredentials = { vendor = { env = [\"VENDOR_TOKEN\"] } }\n",
           "[features.network_proxy]\nenabled = true\ncredentials = { vendor = { env = [\"VENDOR_TOKEN\"] } }\n" );
       ]
     in
     List.for_all
       (fun (initial, disabled, enabled_again) ->
         let home = fresh_home () in
         seed home initial;
         builder_apply
           (E.builder_set_feature_enabled (E.builder_new ~codex_home:home)
              ~key:"network_proxy" ~enabled:false)
         = Ok ()
         && parsed_eq (contents home) disabled
         && builder_apply
              (E.builder_set_feature_enabled (E.builder_new ~codex_home:home)
                 ~key:"network_proxy" ~enabled:true)
            = Ok ()
         && parsed_eq (contents home) enabled_again)
       cases);
  check "multi_agent_v2_nested_edit_preserves_legacy_boolean_toggle"
    (List.for_all
       (fun feature_path ->
         let home = fresh_home () in
         seed home (Printf.sprintf "[%s]\nmulti_agent_v2 = true\n" feature_path);
         let segments = String.split_on_char '.' feature_path in
         let feature_segments = segments @ [ "multi_agent_v2" ] in
         builder_apply
           (E.builder_with_edits (E.builder_new ~codex_home:home)
              [
                E.Set_path
                  {
                    segments = feature_segments @ [ "subagent_usage_hint_text" ];
                    value = T.String "Delegate carefully.";
                  };
              ])
         = Ok ()
         && parsed_eq (contents home)
              (Printf.sprintf
                 "[%s.multi_agent_v2]\nenabled = true\nsubagent_usage_hint_text = \"Delegate carefully.\"\n"
                 feature_path)
         && builder_apply
              (E.builder_with_edits (E.builder_new ~codex_home:home)
                 [
                   E.Set_path
                     { segments = feature_segments; value = T.Boolean false };
                 ])
            = Ok ()
         && parsed_eq (contents home)
              (Printf.sprintf
                 "[%s.multi_agent_v2]\nenabled = false\nsubagent_usage_hint_text = \"Delegate carefully.\"\n"
                 feature_path)
         && builder_apply
              (E.builder_with_edits (E.builder_new ~codex_home:home)
                 [ E.Clear_path { segments = feature_segments } ])
            = Ok ()
         && get_in_text (contents home) feature_segments = None)
       [ "features"; "profiles.work.features" ]);

  (* ---------- tui edits ---------- *)
  check "session_picker_view_edit_writes_root_tui_setting"
    (let home = fresh_home () in
     builder_apply
       (E.builder_with_edits (E.builder_new ~codex_home:home)
          [ E.session_picker_view_edit "dense" ])
     = Ok ()
     && contents home = "[tui]\nsession_picker_view = \"dense\"\n");
  check "keymap_edit_writes_single_binding_as_string"
    (List.for_all
       (fun edit ->
         let home = fresh_home () in
         builder_apply
           (E.builder_with_edits (E.builder_new ~codex_home:home) [ edit ])
         = Ok ()
         && contents home
            = "[tui.keymap.composer]\nsubmit = \"ctrl-enter\"\n")
       [
         E.keymap_binding_edit ~context:"composer" ~action:"submit"
           "ctrl-enter";
         E.keymap_bindings_edit ~context:"composer" ~action:"submit"
           [ "ctrl-enter" ];
       ]);
  check "keymap_bindings_edit_writes_multiple_bindings_as_array"
    (let home = fresh_home () in
     builder_apply
       (E.builder_with_edits (E.builder_new ~codex_home:home)
          [
            E.keymap_bindings_edit ~context:"composer" ~action:"submit"
              [ "enter"; "ctrl-enter" ];
          ])
     = Ok ()
     && parsed_eq (contents home)
          "[tui.keymap.composer]\nsubmit = [\"enter\", \"ctrl-enter\"]\n");
  check "keymap_edit_preserves_profile_binding"
    (List.for_all
       (fun (edit, expected_root) ->
         let home = fresh_home () in
         seed home
           "profile = \"team\"\n\n[tui.keymap.composer]\nsubmit = \"enter\"\n\n[profiles.team.tui.keymap.composer]\nsubmit = \"shift-enter\"\n";
         builder_apply
           (E.builder_with_edits (E.builder_new ~codex_home:home) [ edit ])
         = Ok ()
         && get_in_text (contents home)
              [ "tui"; "keymap"; "composer"; "submit" ]
            = expected_root
         && get_in_text (contents home) [ "profile" ]
            = Some (T.String "team")
         && get_in_text (contents home)
              [ "profiles"; "team"; "tui"; "keymap"; "composer"; "submit" ]
            = Some (T.String "shift-enter"))
       [
         ( E.keymap_binding_edit ~context:"composer" ~action:"submit"
             "ctrl-enter",
           Some (T.String "ctrl-enter") );
         (E.keymap_binding_clear_edit ~context:"composer" ~action:"submit", None);
       ]);
  check "set_model_availability_nux_count_writes_shown_count"
    (let home = fresh_home () in
     builder_apply
       (E.builder_set_model_availability_nux_count
          (E.builder_new ~codex_home:home)
          [ ("gpt-foo", 4) ])
     = Ok ()
     && contents home = "[tui.model_availability_nux]\ngpt-foo = 4\n");

  (* ---------- skill config ---------- *)
  check "set_skill_config_writes_disabled_entry"
    (let home = fresh_home () in
     builder_apply
       (E.builder_with_edits (E.builder_new ~codex_home:home)
          [
            E.Set_skill_config
              { path = "/tmp/skills/demo/SKILL.md"; enabled = false };
          ])
     = Ok ()
     && contents home
        = "[[skills.config]]\npath = \"/tmp/skills/demo/SKILL.md\"\nenabled = false\n");
  check "set_skill_config_removes_entry_when_enabled"
    (let home = fresh_home () in
     seed home
       "[[skills.config]]\npath = \"/tmp/skills/demo/SKILL.md\"\nenabled = false\n";
     builder_apply
       (E.builder_with_edits (E.builder_new ~codex_home:home)
          [
            E.Set_skill_config
              { path = "/tmp/skills/demo/SKILL.md"; enabled = true };
          ])
     = Ok ()
     && contents home = "");
  check "set_skill_config_writes_name_selector_entry"
    (let home = fresh_home () in
     builder_apply
       (E.builder_with_edits (E.builder_new ~codex_home:home)
          [ E.Set_skill_config_by_name { name = "github:yeet"; enabled = false } ])
     = Ok ()
     && contents home
        = "[[skills.config]]\nname = \"github:yeet\"\nenabled = false\n");

  (* ---------- legacy profile isolation ---------- *)
  check "blocking_set_model_ignores_inline_legacy_profile_contents"
    (let home = fresh_home () in
     seed home
       "profile = \"fast\"\n\nprofiles = { fast = { model = \"gpt-4o\", sandbox_mode = \"strict\" } }\n";
     apply home [ set_model (Some "o4-mini") None ] = Ok ()
     && get_in_text (contents home) [ "model" ] = Some (T.String "o4-mini")
     && get_in_text (contents home) [ "profiles"; "fast"; "sandbox_mode" ]
        = Some (T.String "strict")
     && get_in_text (contents home) [ "profiles"; "fast"; "model" ]
        = Some (T.String "gpt-4o"));
  check "blocking_clear_model_does_not_follow_legacy_active_profile"
    (let home = fresh_home () in
     seed home
       "profile = \"fast\"\n\nprofiles = { fast = { model = \"gpt-4o\", sandbox_mode = \"strict\" } }\n";
     apply home [ set_model None (Some "high") ] = Ok ()
     && contents home
        = "profile = \"fast\"\n\nprofiles = { fast = { model = \"gpt-4o\", sandbox_mode = \"strict\" } }\nmodel_reasoning_effort = \"high\"\n");
  check "blocking_set_model_does_not_follow_legacy_active_profile"
    (let home = fresh_home () in
     seed home
       "profile = \"team\"\n\n[profiles.team]\nmodel_reasoning_effort = \"low\"\n";
     apply home [ set_model (Some "o5-preview") (Some "minimal") ] = Ok ()
     && contents home
        = "profile = \"team\"\nmodel = \"o5-preview\"\nmodel_reasoning_effort = \"minimal\"\n\n[profiles.team]\nmodel_reasoning_effort = \"low\"\n");

  (* ---------- symlink persistence ---------- *)
  check "blocking_set_model_writes_through_symlink_chain"
    (let home = fresh_home () in
     let target_dir = fresh_home () in
     let target_path = config_path target_dir in
     let link_path = Filename.concat home "config-link.toml" in
     Unix.symlink target_path link_path;
     Unix.symlink "config-link.toml" (config_path home);
     apply home [ set_model (Some "gpt-5.4") (Some "high") ] = Ok ()
     && (Unix.lstat (config_path home)).Unix.st_kind = Unix.S_LNK
     && read_file target_path
        = "model = \"gpt-5.4\"\nmodel_reasoning_effort = \"high\"\n");
  check "blocking_set_model_replaces_symlink_on_cycle"
    (let home = fresh_home () in
     Unix.symlink "b.toml" (Filename.concat home "a.toml");
     Unix.symlink "a.toml" (Filename.concat home "b.toml");
     Unix.symlink "a.toml" (config_path home);
     apply home [ set_model (Some "gpt-5.4") None ] = Ok ()
     && (Unix.lstat (config_path home)).Unix.st_kind <> Unix.S_LNK
     && contents home = "model = \"gpt-5.4\"\n");
  check "batch_write_table_upsert_preserves_inline_comments"
    (let home = fresh_home () in
     seed home
       "approval_policy = \"never\"\n\n[mcp_servers.linear]\nname = \"linear\"\n# ok\nurl = \"https://linear.example\"\n\n[mcp_servers.linear.http_headers]\nfoo = \"bar\"\n\n[sandbox_workspace_write]\n# ok 3\nnetwork_access = false\n";
     apply home
       [
         E.Set_path
           {
             segments = [ "mcp_servers"; "linear"; "url" ];
             value = T.String "https://linear.example/v2";
           };
         E.Set_path
           {
             segments = [ "sandbox_workspace_write"; "network_access" ];
             value = T.Boolean true;
           };
       ]
     = Ok ()
     && contents home
        = "approval_policy = \"never\"\n\n[mcp_servers.linear]\nname = \"linear\"\n# ok\nurl = \"https://linear.example/v2\"\n\n[mcp_servers.linear.http_headers]\nfoo = \"bar\"\n\n[sandbox_workspace_write]\n# ok 3\nnetwork_access = true\n");

  (* ---------- notice edits ---------- *)
  let notice_check name initial edit appended =
    check name
      (let home = fresh_home () in
       seed home initial;
       apply home [ edit ] = Ok () && contents home = initial ^ appended)
  in
  let existing_notice = "[notice]\nexisting = \"value\"\n" in
  notice_check "blocking_set_hide_full_access_warning_preserves_table"
    "# Global comment\n\n[notice]\n# keep me\nexisting = \"value\"\n"
    (E.Set_notice_hide_full_access_warning true)
    "hide_full_access_warning = true\n";
  notice_check "blocking_set_hide_rate_limit_model_nudge_preserves_table"
    existing_notice (E.Set_notice_hide_rate_limit_model_nudge true)
    "hide_rate_limit_model_nudge = true\n";
  notice_check "blocking_set_hide_gpt5_1_migration_prompt_preserves_table"
    existing_notice
    (E.Set_notice_hide_model_migration_prompt
       ("hide_gpt5_1_migration_prompt", true))
    "hide_gpt5_1_migration_prompt = true\n";
  notice_check
    "blocking_set_hide_gpt_5_1_codex_max_migration_prompt_preserves_table"
    existing_notice
    (E.Set_notice_hide_model_migration_prompt
       ("hide_gpt-5.1-codex-max_migration_prompt", true))
    "\"hide_gpt-5.1-codex-max_migration_prompt\" = true\n";
  notice_check "blocking_record_model_migration_seen_preserves_table"
    existing_notice
    (E.Record_model_migration_seen { from = "gpt-5.2"; to_ = "gpt-5.4" })
    "\n[notice.model_migrations]\n\"gpt-5.2\" = \"gpt-5.4\"\n";
  notice_check
    "blocking_set_hide_external_config_migration_prompt_home_preserves_table"
    existing_notice
    (E.Set_notice_hide_external_config_migration_prompt_home true)
    "\n[notice.external_config_migration_prompts]\nhome = true\n";
  notice_check
    "blocking_set_hide_external_config_migration_prompt_project_preserves_table"
    existing_notice
    (E.Set_notice_hide_external_config_migration_prompt_project
       ("/Users/alexsong/code/skills", true))
    "\n[notice.external_config_migration_prompts.projects]\n\"/Users/alexsong/code/skills\" = true\n";
  notice_check
    "blocking_set_external_config_migration_prompt_home_last_prompted_at_preserves_table"
    existing_notice
    (E.Set_notice_external_config_migration_prompt_home_last_prompted_at
       1_760_000_000L)
    "\n[notice.external_config_migration_prompts]\nhome_last_prompted_at = 1760000000\n";
  notice_check
    "blocking_set_external_config_migration_prompt_project_last_prompted_at_preserves_table"
    existing_notice
    (E.Set_notice_external_config_migration_prompt_project_last_prompted_at
       ("/Users/alexsong/code/skills", 1_760_000_000L))
    "\n[notice.external_config_migration_prompts.project_last_prompted_at]\n\"/Users/alexsong/code/skills\" = 1760000000\n";

  (* ---------- noop / subagent limit / notifications ---------- *)
  check "blocking_clear_path_noop_when_missing"
    (let home = fresh_home () in
     apply home [ E.Clear_path { segments = [ "missing" ] } ] = Ok ()
     && not (exists (config_path home)));
  check "empty_edits_never_create_config"
    (* code-derived from apply_blocking empty-edits arm *)
    (let home = fresh_home () in
     apply home [] = Ok () && not (exists (config_path home)));
  check "saved_subagent_limit_new_limit"
    (let home = fresh_home () in
     let features =
       "[features]\nconfig_tools = true\n\n# Workers\nmulti_agent_v2 = true\n"
     in
     seed home features;
     apply home [ E.Set_subagent_limit 8 ] = Ok ()
     && contents home
        = features
          ^ "\n[agents]\nmax_concurrent_threads_per_session = 8\n"
     (* CLI override precedence at the merge layer: the core
        ConfigBuilder effective_agent_max_threads arm is blocked
        (owning track), the precedence verdict is pinned here. *)
     && (match T.parse (contents home) with
         | Ok user ->
             let cli =
               M.build_cli_overrides_layer
                 [ ("agents.max_concurrent_threads_per_session", T.Integer 2L) ]
             in
             get_path (M.merge_toml_values user cli)
               [ "agents"; "max_concurrent_threads_per_session" ]
             = Some (T.Integer 2L)
         | Error _ -> false));
  check "saved_subagent_limit_replace_legacy_max_threads"
    (let home = fresh_home () in
     let features =
       "[features]\nconfig_tools = true\n\n# Workers\nmulti_agent_v2 = true\n"
     in
     seed home (features ^ "\n[agents]\nmax_threads = 3\n");
     apply home [ E.Set_subagent_limit 8 ] = Ok ()
     && contents home
        = features
          ^ "\n[agents]\nmax_concurrent_threads_per_session = 8\n");
  check "subagent_limit_existing_v2_override_counts_lead"
    (* code-derived: existing v2 override slot stores limit + 1 *)
    (let home = fresh_home () in
     seed home
       "[features.multi_agent_v2]\nmax_concurrent_threads_per_session = 4\n";
     apply home [ E.Set_subagent_limit 8 ] = Ok ()
     && get_in_text (contents home)
          [ "features"; "multi_agent_v2"; "max_concurrent_threads_per_session" ]
        = Some (T.Integer 9L)
     && get_in_text (contents home) [ "agents" ] = None);
  check "blocking_notification_toggle_updates_boolean_and_preserves_custom_filters"
    (let home = fresh_home () in
     apply home [ E.Set_tui_notifications_enabled { enabled = false } ]
     = Ok ()
     && contents home = "[tui]\nnotifications = false\n"
     &&
     let custom = "[tui]\nnotifications = [\"approval-requested\"]\n" in
     seed home custom;
     apply home [ E.Set_tui_notifications_enabled { enabled = false } ]
     = Error
         "Event-specific notifications are configured. Edit those filters in the config file."
     && contents home = custom);
  check "invalid_existing_document_never_overwritten"
    (* code-derived negative probe: parse failure propagates *)
    (let home = fresh_home () in
     let broken = "model = \n[unclosed\n" in
     seed home broken;
     (match apply home [ set_model (Some "gpt-5.4") None ] with
      | Error _ -> true
      | Ok () -> false)
     && contents home = broken);

  (* ---------- builder round trips / realtime ---------- *)
  check "async_builder_set_model_persists"
    (* tokio wrapper blocked sub-arm; blocking verdict pinned *)
    (let home = fresh_home () in
     builder_apply
       (E.builder_set_model (E.builder_new ~codex_home:home)
          ~model:(Some "gpt-5.4") ~effort:(Some "high"))
     = Ok ()
     && contents home
        = "model = \"gpt-5.4\"\nmodel_reasoning_effort = \"high\"\n");
  check "blocking_builder_set_model_round_trips_back_and_forth"
    (let home = fresh_home () in
     let round model effort expected =
       builder_apply
         (E.builder_set_model (E.builder_new ~codex_home:home)
            ~model:(Some model) ~effort:(Some effort))
       = Ok ()
       && contents home = expected
     in
     round "o4-mini" "low"
       "model = \"o4-mini\"\nmodel_reasoning_effort = \"low\"\n"
     && round "gpt-5.4" "high"
          "model = \"gpt-5.4\"\nmodel_reasoning_effort = \"high\"\n"
     && round "o4-mini" "low"
          "model = \"o4-mini\"\nmodel_reasoning_effort = \"low\"\n");
  check "blocking_set_asynchronous_helpers_available"
    (let home = fresh_home () in
     builder_apply
       (E.builder_set_hide_full_access_warning (E.builder_new ~codex_home:home)
          true)
     = Ok ()
     && get_in_text (contents home) [ "notice"; "hide_full_access_warning" ]
        = Some (T.Boolean true));
  check "blocking_builder_set_realtime_audio_persists_and_clears"
    (let home = fresh_home () in
     builder_apply
       (E.builder_set_realtime_speaker
          (E.builder_set_realtime_microphone (E.builder_new ~codex_home:home)
             (Some "USB Mic"))
          (Some "Desk Speakers"))
     = Ok ()
     && get_in_text (contents home) [ "audio"; "microphone" ]
        = Some (T.String "USB Mic")
     && get_in_text (contents home) [ "audio"; "speaker" ]
        = Some (T.String "Desk Speakers")
     && builder_apply
          (E.builder_set_realtime_microphone (E.builder_new ~codex_home:home)
             None)
        = Ok ()
     && get_in_text (contents home) [ "audio"; "microphone" ] = None
     && get_in_text (contents home) [ "audio"; "speaker" ]
        = Some (T.String "Desk Speakers"));
  check "blocking_builder_set_realtime_voice_persists_and_clears"
    (let home = fresh_home () in
     builder_apply
       (E.builder_set_realtime_voice (E.builder_new ~codex_home:home)
          (Some "cedar"))
     = Ok ()
     && get_in_text (contents home) [ "realtime"; "voice" ]
        = Some (T.String "cedar")
     && builder_apply
          (E.builder_set_realtime_voice (E.builder_new ~codex_home:home) None)
        = Ok ()
     && get_in_text (contents home) [ "realtime"; "voice" ] = None);
  check "set_model_updates_defaults"
    (let home = fresh_home () in
     builder_apply
       (E.builder_set_model (E.builder_new ~codex_home:home)
          ~model:(Some "gpt-5.4") ~effort:(Some "high"))
     = Ok ()
     &&
     match T.parse (contents home) with
     | Ok v -> (
         match Ty.decode v with
         | Ok cfg ->
             cfg.Ty.model = Some "gpt-5.4"
             && cfg.Ty.model_reasoning_effort <> None
             && get_in_text (contents home) [ "model_reasoning_effort" ]
                = Some (T.String "high")
         | Error _ -> false)
     | Error _ -> false);
  check "for_config_writes_selected_user_config_file"
    (let home = fresh_home () in
     let base = config_path home in
     let selected = Filename.concat home "work.config.toml" in
     write_file base "model_provider = \"openai\"";
     write_file selected "model = \"gpt-old\"";
     builder_apply
       (E.builder_set_model
          (E.builder_for_config ~codex_home:home
             ~user_config_file:(Some selected))
          ~model:(Some "gpt-new") ~effort:(Some "high"))
     = Ok ()
     && get_in_text (read_file selected) [ "model" ]
        = Some (T.String "gpt-new")
     && get_in_text (read_file selected) [ "model_reasoning_effort" ]
        = Some (T.String "high")
     && read_file base = "model_provider = \"openai\"");
  check "for_config_falls_back_to_codex_home_config"
    (* code-derived: no user config file in the layer stack *)
    (let home = fresh_home () in
     builder_apply
       (E.builder_set_model
          (E.builder_for_config ~codex_home:home ~user_config_file:None)
          ~model:(Some "gpt-new") ~effort:None)
     = Ok ()
     && contents home = "model = \"gpt-new\"\n");
  check "set_model_overwrites_existing_model"
    (let home = fresh_home () in
     seed home
       "\nmodel = \"gpt-5.4\"\nmodel_reasoning_effort = \"medium\"\n\n[profiles.dev]\nmodel = \"gpt-4.1\"\n";
     builder_apply
       (E.builder_set_model (E.builder_new ~codex_home:home)
          ~model:(Some "o4-mini") ~effort:(Some "high"))
     = Ok ()
     &&
     match T.parse (contents home) with
     | Ok v -> (
         match Ty.decode v with
         | Ok cfg ->
             cfg.Ty.model = Some "o4-mini"
             && get_in_text (contents home)
                  [ "profiles"; "dev"; "model" ]
                = Some (T.String "gpt-4.1")
         | Error _ -> false)
     | Error _ -> false);

  (* ---------- project trust ---------- *)
  check "test_set_project_trusted_writes_explicit_tables"
    (match
       E.set_project_trust_level_text "" ~project_path:"/some/path"
         ~trust_level:"trusted"
     with
     | text, _ -> text = "[projects.\"/some/path\"]\ntrust_level = \"trusted\"\n");
  check "test_set_project_trusted_converts_inline_to_explicit"
    (match
       E.set_project_trust_level_text
         "[projects]\n\"/some/path\" = { trust_level = \"untrusted\" }\n"
         ~project_path:"/some/path" ~trust_level:"trusted"
     with
     | text, _ ->
         text
         = "[projects]\n\n[projects.\"/some/path\"]\ntrust_level = \"trusted\"\n");
  check "test_set_project_trusted_migrates_top_level_inline_projects_preserving_entries"
    (match
       E.set_project_trust_level_text
         "toplevel = \"baz\"\nprojects = { \"/Users/mbolin/code/codex4\" = { trust_level = \"trusted\", foo = \"bar\" } , \"/Users/mbolin/code/codex3\" = { trust_level = \"trusted\" } }\nmodel = \"foo\""
         ~project_path:"/Users/mbolin/code/codex2" ~trust_level:"trusted"
     with
     | text, _ ->
         text
         = "toplevel = \"baz\"\nmodel = \"foo\"\n\n[projects.\"/Users/mbolin/code/codex4\"]\ntrust_level = \"trusted\"\nfoo = \"bar\"\n\n[projects.\"/Users/mbolin/code/codex3\"]\ntrust_level = \"trusted\"\n\n[projects.\"/Users/mbolin/code/codex2\"]\ntrust_level = \"trusted\"\n");

  (* ---------- oss provider ---------- *)
  check "test_set_default_oss_provider"
    (let home = fresh_home () in
     E.set_default_oss_provider ~codex_home:home "ollama" = Ok ()
     && contains (contents home) "oss_provider = \"ollama\""
     &&
     (seed home "model = \"gpt-4\"\n";
      E.set_default_oss_provider ~codex_home:home "lmstudio" = Ok ()
      && contains (contents home) "oss_provider = \"lmstudio\""
      && contains (contents home) "model = \"gpt-4\""
      && E.set_default_oss_provider ~codex_home:home "ollama" = Ok ()
      && contains (contents home) "oss_provider = \"ollama\""
      && not (contains (contents home) "oss_provider = \"lmstudio\""))
     &&
     match E.set_default_oss_provider ~codex_home:home "invalid_provider" with
     | Error err ->
         err.E.oss_error_kind = "InvalidInput"
         && contains err.E.oss_error_message "Invalid OSS provider"
         && contains err.E.oss_error_message "invalid_provider"
     | Ok () -> false);
  check "test_set_default_oss_provider_rejects_legacy_ollama_chat_provider"
    (let home = fresh_home () in
     (match E.set_default_oss_provider ~codex_home:home "ollama-chat" with
      | Error err ->
          err.E.oss_error_kind = "InvalidInput"
          && contains err.E.oss_error_message
               "`ollama-chat` is no longer supported.\nHow to fix: replace `ollama-chat` with `ollama` in `model_provider`, `oss_provider`, or `--local-provider`.\nMore info: https://github.com/openai/codex/discussions/7782"
      | Ok () -> false)
     && not (exists (config_path home)));

  Printf.printf "edit-persistence unit surface: %d/%d checks, %d failures\n%!"
    (!total - !failures) !total !failures;
  if !failures > 0 then exit 1
