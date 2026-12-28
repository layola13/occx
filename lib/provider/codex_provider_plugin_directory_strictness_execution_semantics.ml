(* Completeness deepening round 71 (2026-12-26):
   plugin directory serde strictness execution本体, semantic 1:1
   at 52baeae.  Upstream shape: plugin-materialization/src/
   remote.rs (RemotePluginDirectoryItem, RemotePluginRelease-
   Response with flattened archive download, release/skill
   interfaces, app templates with the unavailable_app_templates
   alias, share principals, pagination, installed item flatten),
   core-plugins/src/remote.rs (list/recommended/mutation/skill-
   detail responses), app-server-protocol plugin enums
   (install/auth policy, availability ENABLED alias, disabled
   reason other arm, scheduled-task tagged schedule), and
   npm_source.rs package metadata.  Earlier rounds executed a
   shaping copy of this surface; this module executes the
   production decoders with negative probes.
   Deviations fixed this round: the production directory decoder
   was fail-open — unknown installation/authentication policy
   spellings were kept as strings, a missing
   installation_policy_source (Option without default) was
   accepted, wrong-typed discoverability/status/defaulted
   options were dropped or defaulted to AVAILABLE, duplicated
   known fields kept the last value, and the release half
   (interface required Options, scheduled_tasks, skills, app
   templates, mcp servers, share principals) was not validated
   at all; list/installed pages accepted a missing
   next_page_token; installed items filtered non-string
   disabled_skill_names and dropped garbage installed_at;
   skill-detail/recommended/mutation decoders accepted missing
   required-Option keys, filtered non-string app ids, and kept
   duplicated fields; npm metadata kept the last duplicated
   name.  Upstream leniency is preserved where it exists:
   policy-source/disabled-reason other arms and the flattened
   archive bundle_size_bytes/release-id/signing/download-error
   absorb arbitrary JSON.
   Overlap registered only: the shaping copy in the plugin
   remote catalog execution semantics module (its list page
   still accepts items this decoder rejects); nothing replaced.
   DEMO web_search/default tool supply and the permissions
   bridge are untouched.  ococ overlap unchanged. *)

module F = Codex_plugin_fetch
module J = Codex_json

let set_on name value = function
  | J.Obj fields ->
      J.Obj ((name, value) :: List.filter (fun (k, _) -> k <> name) fields)
  | other -> other

let add_on name value = function
  | J.Obj fields -> J.Obj (fields @ [ (name, value) ])
  | other -> other

let drop_on name fields =
  J.Obj (List.filter (fun (k, _) -> k <> name) fields)

let interface_fields =
  [
    ("short_description", J.null);
    ("long_description", J.null);
    ("developer_name", J.null);
    ("category", J.null);
    ("website_url", J.null);
    ("privacy_policy_url", J.null);
    ("terms_of_service_url", J.null);
    ("brand_color", J.null);
    ("default_prompt", J.null);
    ("default_prompts", J.null);
    ("composer_icon_url", J.null);
    ("logo_url", J.null);
    ("logo_url_dark", J.null);
  ]

let interface = J.obj interface_fields
let interface_set name value = set_on name value interface
let interface_drop name = drop_on name interface_fields

let release_fields =
  [
    ("display_name", J.str "Alpha");
    ("description", J.str "desc");
    ("interface", interface);
    ("scheduled_tasks", J.null);
  ]

let release = J.obj release_fields
let release_set name value = set_on name value release
let release_drop name = drop_on name release_fields

let base_fields =
  [
    ("id", J.str "p1");
    ("name", J.str "alpha");
    ("scope", J.str "GLOBAL");
    ("installation_policy", J.str "AVAILABLE");
    ("installation_policy_source", J.null);
    ("authentication_policy", J.str "ON_INSTALL");
    ("release", release);
  ]

let base = J.obj base_fields
let set name value = set_on name value base
let add name value = add_on name value base
let drop name = drop_on name base_fields
let with_release r = set "release" r
let with_interface i = with_release (release_set "interface" i)

let principal_fields =
  [
    ("principal_type", J.str "user");
    ("principal_id", J.str "u1");
    ("role", J.str "reader");
    ("name", J.str "User One");
  ]

let principal = J.obj principal_fields

let skill_interface_fields =
  [
    ("display_name", J.null);
    ("short_description", J.null);
    ("brand_color", J.null);
    ("default_prompt", J.null);
    ("icon_small_url", J.null);
    ("icon_large_url", J.null);
  ]

let skill_fields =
  [
    ("name", J.str "s1");
    ("description", J.str "skill desc");
    ("interface", J.obj skill_interface_fields);
  ]

let skill = J.obj skill_fields

let template_fields =
  [ ("template_id", J.str "t1"); ("name", J.str "Template") ]

let template = J.obj template_fields

let hourly_fields =
  [
    ("type", J.str "hourly");
    ("intervalHours", J.int 2);
    ("days", J.arr [ J.str "MO" ]);
  ]

let hourly = J.obj hourly_fields

let task_fields =
  [
    ("key", J.str "task1");
    ("name", J.str "Task");
    ("prompt", J.str "do it");
    ("schedule", hourly);
  ]

let task = J.obj task_fields
let task_set name value = set_on name value task

let with_task t =
  with_release (release_set "scheduled_tasks" (J.arr [ t ]))

let installed_fields = base_fields @ [ ("enabled", J.bool true) ]
let installed = J.obj installed_fields

let rec_fields =
  [
    ("id", J.str "p1");
    ("name", J.str "alpha");
    ("display_name", J.str "Alpha");
  ]

let rec_item = J.obj rec_fields

let page plugins token =
  J.obj
    [
      ("plugins", J.arr plugins);
      ("pagination", J.obj [ ("next_page_token", token) ]);
    ]

let ok j = Option.is_some (F.directory_item_of_json j)
let err j = Option.is_none (F.directory_item_of_json j)

let item_val pred j =
  match F.directory_item_of_json j with
  | Some item -> pred item
  | None -> false

let page_ok j = Option.is_some (F.list_page_items j)
let page_err j = Option.is_none (F.list_page_items j)

let page_token j =
  Option.map snd (F.list_page_items j)

let inst_ok j = Option.is_some (F.installed_item_of_json j)
let inst_err j = Option.is_none (F.installed_item_of_json j)

let inst_val pred j =
  match F.installed_item_of_json j with
  | Some item -> pred item
  | None -> false

let inst_page_err j = Option.is_none (F.installed_page_items j)
let skill_err j = Option.is_none (F.skill_detail_of_json j)

let skill_val pred j =
  match F.skill_detail_of_json j with
  | Some detail -> pred detail
  | None -> false

let rec_ok j = Option.is_some (F.recommended_response_of_json j)
let rec_err j = Option.is_none (F.recommended_response_of_json j)
let mut_ok j = Result.is_ok (F.mutation_of_json "url" j)
let mut_err j = Result.is_error (F.mutation_of_json "url" j)

let mut_val pred j =
  match F.mutation_of_json "url" j with
  | Ok response -> pred response
  | Error _ -> false

let probes =
  [
    ("item minimal valid", ok base);
    ("item missing id rejected", err (drop "id"));
    ("item missing name rejected", err (drop "name"));
    ("item missing scope rejected", err (drop "scope"));
    ("item missing installation policy rejected", err (drop "installation_policy"));
    ("item missing policy source rejected", err (drop "installation_policy_source"));
    ("item missing authentication policy rejected", err (drop "authentication_policy"));
    ("item missing release rejected", err (drop "release"));
    ("item id number rejected", err (set "id" (J.int 1)));
    ("item name null rejected", err (set "name" J.null));
    ("item unknown field ignored", ok (add "future" (J.int 1)));
    ("item duplicate unknown ignored", ok (add "future" (J.int 1) |> add_on "future" (J.int 2)));
    ("item duplicate id rejected", err (add "id" (J.str "p2")));
    ("item duplicate release rejected", err (add "release" release));
    ("scope global kept", item_val (fun i -> i.F.scope = F.Global_scope) (set "scope" (J.str "GLOBAL")));
    ("scope user kept", item_val (fun i -> i.F.scope = F.User_scope) (set "scope" (J.str "USER")));
    ("scope workspace kept", item_val (fun i -> i.F.scope = F.Workspace_scope) (set "scope" (J.str "WORKSPACE")));
    ("scope unknown rejected", err (set "scope" (J.str "TEAM")));
    ("scope lowercase rejected", err (set "scope" (J.str "global")));
    ("installation policy not_available kept", item_val (fun i -> i.F.installation_policy = "NOT_AVAILABLE") (set "installation_policy" (J.str "NOT_AVAILABLE")));
    ("installation policy installed_by_default kept", item_val (fun i -> i.F.installation_policy = "INSTALLED_BY_DEFAULT") (set "installation_policy" (J.str "INSTALLED_BY_DEFAULT")));
    ("installation policy unknown rejected", err (set "installation_policy" (J.str "FREE")));
    ("installation policy lowercase rejected", err (set "installation_policy" (J.str "available")));
    ("authentication policy on use kept", item_val (fun i -> i.F.authentication_policy = "ON_USE") (set "authentication_policy" (J.str "ON_USE")));
    ("authentication policy unknown rejected", err (set "authentication_policy" (J.str "NEVER")));
    ("policy source workspace setting kept", ok (set "installation_policy_source" (J.str "WORKSPACE_SETTING")));
    ("policy source implicit canonical kept", ok (set "installation_policy_source" (J.str "IMPLICIT_CANONICAL_APP")));
    ("policy source unknown arm absorbed", ok (set "installation_policy_source" (J.str "FUTURE_SOURCE")));
    ("policy source number rejected", err (set "installation_policy_source" (J.int 1)));
    ("policy source duplicate rejected", err (add "installation_policy_source" J.null));
    ("status missing defaults available", item_val (fun i -> i.F.availability = "AVAILABLE") base);
    ("status enabled alias normalized", item_val (fun i -> i.F.availability = "AVAILABLE") (set "status" (J.str "ENABLED")));
    ("status disabled by admin kept", item_val (fun i -> i.F.availability = "DISABLED_BY_ADMIN") (set "status" (J.str "DISABLED_BY_ADMIN")));
    ("status unknown rejected", err (set "status" (J.str "PAUSED")));
    ("status null rejected", err (set "status" J.null));
    ("status number rejected", err (set "status" (J.int 1)));
    ("disabled reason known kept", ok (set "disabled_reason" (J.str "plan_not_eligible")));
    ("disabled reason unknown arm absorbed", ok (set "disabled_reason" (J.str "future_reason")));
    ("disabled reason number rejected", err (set "disabled_reason" (J.int 1)));
    ("canonical app id number rejected", err (set "canonical_app_id" (J.int 1)));
    ("discoverability listed kept", item_val (fun i -> i.F.discoverability = Some "LISTED") (set "discoverability" (J.str "LISTED")));
    ("discoverability private kept", ok (set "discoverability" (J.str "PRIVATE")));
    ("discoverability unknown rejected", err (set "discoverability" (J.str "PUBLIC")));
    ("discoverability number rejected", err (set "discoverability" (J.int 1)));
    ("creator id number rejected", err (set "creator_account_user_id" (J.int 1)));
    ("can publish string rejected", err (set "can_publish_to_workspace" (J.str "yes")));
    ("must show interstitial string rejected", err (set "must_show_installation_interstitial" (J.str "yes")));
    ("eligible plans kept", ok (set "eligible_plan_types" (J.arr [ J.str "plus" ])));
    ("eligible plans non string rejected", err (set "eligible_plan_types" (J.arr [ J.str "plus"; J.int 1 ])));
    ("eligible plans string rejected", err (set "eligible_plan_types" (J.str "plus")));
    ("share principals valid", ok (set "share_principals" (J.arr [ principal ])));
    ("share principal missing role rejected", err (set "share_principals" (J.arr [ drop_on "role" principal_fields ])));
    ("share principal type unknown rejected", err (set "share_principals" (J.arr [ set_on "principal_type" (J.str "team") principal ])));
    ("share principal role unknown rejected", err (set "share_principals" (J.arr [ set_on "role" (J.str "admin") principal ])));
    ("share principal duplicate name rejected", err (set "share_principals" (J.arr [ add_on "name" (J.str "Other") principal ])));
    ("share principals non array rejected", err (set "share_principals" (J.obj [])));
    ("release missing display name rejected", err (with_release (release_drop "display_name")));
    ("release missing description rejected", err (with_release (release_drop "description")));
    ("release missing interface rejected", err (with_release (release_drop "interface")));
    ("release missing scheduled tasks rejected", err (with_release (release_drop "scheduled_tasks")));
    ("release scheduled tasks list kept", ok (with_release (release_set "scheduled_tasks" (J.arr [ task ]))));
    ("release version number rejected", err (with_release (release_set "version" (J.int 1))));
    ("release requires executor string rejected", err (with_release (release_set "requires_executor" (J.str "yes"))));
    ("release app ids non string rejected", err (with_release (release_set "app_ids" (J.arr [ J.int 1 ]))));
    ("release app ids null rejected", err (with_release (release_set "app_ids" J.null)));
    ("release app manifest any json kept", ok (with_release (release_set "app_manifest" (J.obj [ ("x", J.int 1) ]))));
    ("release keywords string rejected", err (with_release (release_set "keywords" (J.str "k"))));
    ("release onboarding number rejected", err (with_release (release_set "onboarding_skill_name" (J.int 1))));
    ("release duplicate description rejected", err (with_release (add_on "description" (J.str "other") release)));
    ("release bundle url number rejected", err (with_release (release_set "bundle_download_url" (J.int 1))));
    ("release bundle size garbage absorbed", ok (with_release (release_set "bundle_size_bytes" (J.str "big"))));
    ("release bundle size negative absorbed", ok (with_release (release_set "bundle_size_bytes" (J.int (-1)))));
    ("release id number absorbed", ok (with_release (release_set "id" (J.int 7))));
    ("release signing garbage absorbed", ok (with_release (release_set "signing" (J.str "junk"))));
    ("release download error garbage absorbed", ok (with_release (release_set "bundle_download_error" (J.int 3))));
    ("interface missing short description rejected", err (with_interface (interface_drop "short_description")));
    ("interface missing default prompts rejected", err (with_interface (interface_drop "default_prompts")));
    ("interface missing logo url rejected", err (with_interface (interface_drop "logo_url")));
    ("interface short description number rejected", err (with_interface (interface_set "short_description" (J.int 1))));
    ("interface default prompts non string rejected", err (with_interface (interface_set "default_prompts" (J.arr [ J.int 1 ]))));
    ("interface default prompts kept", ok (with_interface (interface_set "default_prompts" (J.arr [ J.str "hi" ]))));
    ("interface capabilities null rejected", err (with_interface (interface_set "capabilities" J.null)));
    ("interface screenshot urls non string rejected", err (with_interface (interface_set "screenshot_urls" (J.arr [ J.bool true ]))));
    ("interface duplicate category rejected", err (with_interface (add_on "category" J.null interface)));
    ("release skill valid", ok (with_release (release_set "skills" (J.arr [ skill ]))));
    ("release skill missing interface rejected", err (with_release (release_set "skills" (J.arr [ drop_on "interface" skill_fields ]))));
    ("release skill interface null kept", ok (with_release (release_set "skills" (J.arr [ set_on "interface" J.null skill ]))));
    ("release skill interface missing icon rejected", err (with_release (release_set "skills" (J.arr [ set_on "interface" (drop_on "icon_small_url" skill_interface_fields) skill ]))));
    ("release skills non array rejected", err (with_release (release_set "skills" (J.obj []))));
    ("app template alias kept", ok (with_release (release_set "unavailable_app_templates" (J.arr [ template ]))));
    ("app template alias plus primary rejected", err (with_release (release_set "app_templates" (J.arr []) |> add_on "unavailable_app_templates" (J.arr []))));
    ("app template missing name rejected", err (with_release (release_set "app_templates" (J.arr [ drop_on "name" template_fields ]))));
    ("app template reason unknown rejected", err (with_release (release_set "app_templates" (J.arr [ set_on "reason" (J.str "OTHER") template ]))));
    ("app template materialized non string rejected", err (with_release (release_set "app_templates" (J.arr [ set_on "materialized_app_ids" (J.arr [ J.int 1 ]) template ]))));
    ("mcp server missing key rejected", err (with_release (release_set "mcp_servers" (J.arr [ J.obj [] ]))));
    ("mcp server key number rejected", err (with_release (release_set "mcp_servers" (J.arr [ J.obj [ ("key", J.int 1) ] ]))));
    ("task hourly valid", ok (with_task (task_set "schedule" hourly)));
    ("task hourly missing days rejected", err (with_task (task_set "schedule" (drop_on "days" hourly_fields))));
    ("task hourly interval fraction rejected", err (with_task (task_set "schedule" (set_on "intervalHours" (J.Num "1.5") hourly))));
    ("task hourly interval negative rejected", err (with_task (task_set "schedule" (set_on "intervalHours" (J.int (-1)) hourly))));
    ("task hourly interval overflow rejected", err (with_task (task_set "schedule" (set_on "intervalHours" (J.Num "4294967296") hourly))));
    ("task hourly weekday unknown rejected", err (with_task (task_set "schedule" (set_on "days" (J.arr [ J.str "XX" ]) hourly))));
    ("task weekly missing days rejected", err (with_task (task_set "schedule" (J.obj [ ("type", J.str "weekly"); ("time", J.str "09:00") ]))));
    ("task schedule type unknown rejected", err (with_task (task_set "schedule" (J.obj [ ("type", J.str "monthly") ]))));
    ("task missing prompt rejected", err (with_release (release_set "scheduled_tasks" (J.arr [ drop_on "prompt" task_fields ]))));
    ("task duplicate key rejected", err (with_release (release_set "scheduled_tasks" (J.arr [ add_on "key" (J.str "t2") task ]))));
    ("list page valid", page_ok (page [ base ] J.null));
    ("list page token kept", page_token (page [ base ] (J.str "next")) = Some (Some "next"));
    ("list page missing plugins rejected", page_err (J.obj [ ("pagination", J.obj [ ("next_page_token", J.null) ]) ]));
    ("list page missing pagination rejected", page_err (J.obj [ ("plugins", J.arr []) ]));
    ("list page missing token rejected", page_err (J.obj [ ("plugins", J.arr []); ("pagination", J.obj []) ]));
    ("list page token number rejected", page_err (page [] (J.int 1)));
    ("list page malformed item rejected", page_err (page [ drop "id" ] J.null));
    ("list page duplicate plugins rejected", page_err (add_on "plugins" (J.arr []) (page [] J.null)));
    ("installed minimal valid", inst_ok installed);
    ("installed missing enabled rejected", inst_err (drop_on "enabled" installed_fields));
    ("installed enabled string rejected", inst_err (set_on "enabled" (J.str "yes") installed));
    ("installed at garbage rejected", inst_err (set_on "installed_at" (J.str "yesterday") installed));
    ("installed at valid kept", inst_val (fun i -> i.F.installed_at = Some "2026-01-01T00:00:00Z") (set_on "installed_at" (J.str "2026-01-01T00:00:00Z") installed));
    ("disabled skills kept", inst_val (fun i -> i.F.disabled_skill_names = [ "s1" ]) (set_on "disabled_skill_names" (J.arr [ J.str "s1" ]) installed));
    ("disabled skills non string rejected", inst_err (set_on "disabled_skill_names" (J.arr [ J.int 1 ]) installed));
    ("disabled skills null rejected", inst_err (set_on "disabled_skill_names" J.null installed));
    ("installed duplicate enabled rejected", inst_err (add_on "enabled" (J.bool false) installed));
    ("installed duplicate id rejected", inst_err (add_on "id" (J.str "p2") installed));
    ("installed page malformed rejected", inst_page_err (page [ installed; drop_on "enabled" installed_fields ] J.null));
    ("installed page token missing rejected", inst_page_err (J.obj [ ("plugins", J.arr []); ("pagination", J.obj []) ]));
    ("skill detail contents null kept", skill_val (fun d -> d.F.skill_md_contents = None) (J.obj [ ("plugin_id", J.str "p1"); ("name", J.str "s1"); ("skill_md_contents", J.null) ]));
    ("skill detail missing contents rejected", skill_err (J.obj [ ("plugin_id", J.str "p1"); ("name", J.str "s1") ]));
    ("skill detail contents number rejected", skill_err (J.obj [ ("plugin_id", J.str "p1"); ("name", J.str "s1"); ("skill_md_contents", J.int 1) ]));
    ("skill detail duplicate name rejected", skill_err (J.obj [ ("plugin_id", J.str "p1"); ("name", J.str "s1"); ("name", J.str "s2"); ("skill_md_contents", J.null) ]));
    ("recommended missing enabled rejected", rec_err (J.obj [ ("plugins", J.arr []) ]));
    ("recommended enabled string rejected", rec_err (J.obj [ ("enabled", J.str "yes"); ("plugins", J.arr []) ]));
    ("recommended item missing display name rejected", rec_err (J.obj [ ("enabled", J.bool true); ("plugins", J.arr [ drop_on "display_name" rec_fields ]) ]));
    ("recommended item duplicate id rejected", rec_err (J.obj [ ("enabled", J.bool true); ("plugins", J.arr [ add_on "id" (J.str "p2") rec_item ]) ]));
    ("mutation auth null kept", mut_val (fun m -> m.F.app_ids_needing_auth = None) (J.obj [ ("id", J.str "p1"); ("enabled", J.bool false); ("app_ids_needing_auth", J.null) ]));
    ("mutation missing auth rejected", mut_err (J.obj [ ("id", J.str "p1"); ("enabled", J.bool true) ]));
    ("mutation auth non string rejected", mut_err (J.obj [ ("id", J.str "p1"); ("enabled", J.bool true); ("app_ids_needing_auth", J.arr [ J.int 1 ]) ]));
    ("mutation duplicate enabled rejected", mut_err (J.obj [ ("id", J.str "p1"); ("enabled", J.bool true); ("enabled", J.bool false); ("app_ids_needing_auth", J.null) ]));
    ("npm metadata duplicate name rejected", Result.is_error (F.validate_npm_package_metadata ~package_json:"{\"name\":\"pkg\",\"name\":\"pkg\"}" ~package:"pkg"));
    ("npm metadata name number rejected", Result.is_error (F.validate_npm_package_metadata ~package_json:"{\"name\":1}" ~package:"pkg"));
  ]

let registry = List.map fst probes
let registry_count = List.length registry
let production_agrees () = List.for_all snd probes
