(* Completeness deepening round 49 (2026-12-25): plugin package
   load/manifest/bundled-hooks execution本体, semantic 1:1 at
   52baeae.  Transcribes the executing layer earlier rounds left
   as root/remote shaping — plugin/src/lib.rs whole (app
   declaration dedupe, capability summary / hook source /
   telemetry shapes), manifest.rs whole (display_name trim
   ladder, try_map_resources evaluation and short-circuit
   order), provider.rs whole (authority-bound locator,
   from_environment manifest-path-first validation,
   ResourceOutsideRoot wording) over path-uri starts_with
   segment-boundary containment, load_outcome.rs whole
   (is_active, summary gate, prompt_safe unicode split +
   1024-char cap, without_plugins catalog retain, effective
   skill roots first-plugin dedupe + path sort, mcp first-wins,
   apps/hooks/warnings active-only), bundled_hooks.rs whole
   (allowlist table, dream-memory SessionStart recognizer,
   cleanup matcher/app-connector rules), and the utils/plugins
   identity/priority/discovery defaults those ride on.
   Overlap registered only: dedupe/prompt-safe shaping from
   Codex_provider_plugin_remote_detail_mutation_execution_
   semantics, root supply from Codex_provider_plugin_root_
   semantics; nothing replaced.  ococ overlap unchanged. *)

module J = Codex_json
module U = Codex_encoding_utilities
module D = Codex_provider_plugin_remote_detail_mutation_execution_semantics

let registry =
  [
    "lib app connector ids dedupe first occurrence order";
    "lib app declaration name connector category shape";
    "lib capability summary default empty fields";
    "lib hook source plugin root data source relative hooks";
    "lib executor hook source environment mcp routing metadata";
    "lib telemetry metadata plugin remote summary options";
    "manifest fields name version description keywords paths interface";
    "manifest paths skills onboarding mcp apps hooks";
    "manifest mcp servers path or object string";
    "manifest hooks paths or inline hooks files";
    "manifest interface fifteen fields defaults none empty";
    "manifest display name interface trim pattern whitespace";
    "manifest display name blank interface falls back name";
    "manifest display name absent interface falls back name";
    "manifest map resources hooks before mcp before interface";
    "manifest map resources interface icon logo dark screenshots";
    "manifest map resources skills onboarding apps last";
    "manifest map resources inline hooks object mcp unmapped";
    "manifest map resources first error short circuits";
    "provider locator environment id plus path uri";
    "provider location environment id plus root uri";
    "provider resolved error outside root wording backticks";
    "provider from environment manifest path validated first";
    "provider from environment every resource bound environment";
    "provider accessors selected root location manifest path manifest";
    "path uri starts with equal uri contained";
    "path uri starts with segment boundary not prefix string";
    "path uri starts with host mismatch rejected";
    "path uri starts with encoded separator fails closed";
    "path uri starts with windows drive ascii case insensitive";
    "path uri starts with opaque only contains itself";
    "load outcome max description len 1024 chars";
    "loaded plugin is active enabled and no error";
    "loaded plugin display name manifest else config";
    "loaded plugin agent direct children discovery only";
    "capability summary inactive plugin none";
    "capability summary mcp names sorted unstable";
    "capability summary gate skills or mcp or apps";
    "capability summary description prompt safe applied";
    "prompt safe none and whitespace only none";
    "prompt safe unicode whitespace split join single space";
    "prompt safe truncates chars not bytes at 1024";
    "outcome from plugins summaries filter map order";
    "outcome default empty plugins summaries catalog";
    "outcome without plugins empty disabled identity";
    "outcome without plugins disables matching config name";
    "outcome without plugins summaries recomputed catalog kept";
    "outcome without plugins catalog retain id and remote id";
    "outcome skill roots active namespace required";
    "outcome skill roots shared path first plugin wins";
    "outcome skill roots sorted by path identity namespace mode";
    "outcome effective mcp servers first plugin wins name";
    "outcome effective apps active dedupe across plugins";
    "outcome effective hook sources active order";
    "outcome effective hook warnings active order";
    "bundled hooks allowlist seven entries events targets";
    "bundled hooks browser chrome variants node repl turn ended";
    "bundled hooks unified computer use cua repl turn ended";
    "bundled hooks remote browser app connector empty input";
    "bundled hook app connector dream memory session start";
    "bundled hook app connector matcher exact startup compact";
    "bundled hook app connector non mcp handler none";
    "bundled cleanup matcher must be none";
    "bundled cleanup mcp target ignores input and connector";
    "bundled cleanup app target requires registered connector";
    "bundled cleanup event must be stop interrupt subagent stop";
    "utils plugins discovery default recursive";
    "utils plugins priority bundled marketplaces last segment";
    "utils plugins priority default user managed marketplace order";
    "utils plugins metadata defaults remote description priority";
    "utils plugins migrated command skills root layout";
    "utils plugins marketplace name constants";
  ]

let registry_count = List.length registry

(* ---------- unicode whitespace (Rust char / str) ---------- *)

(* char::is_whitespace: Unicode White_Space property. *)
let is_unicode_whitespace cp =
  (cp >= 0x09 && cp <= 0x0d)
  || cp = 0x20 || cp = 0x85 || cp = 0xa0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200a)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202f || cp = 0x205f
  || cp = 0x3000

(* str::trim: Pattern_White_Space, a different (smaller) set:
   NBSP / ogham / en spaces / narrow NBSP / ideographic space
   are NOT trimmed, but LRM/RLM are. *)
let is_pattern_whitespace cp =
  (cp >= 0x09 && cp <= 0x0d)
  || cp = 0x20 || cp = 0x85 || cp = 0x200e || cp = 0x200f
  || cp = 0x2028 || cp = 0x2029

let decode_all s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let cp, used = U.utf8_decode_at s i in
      go (i + used) ((cp, i, used) :: acc)
  in
  go 0 []

let split_whitespace s =
  let words = ref [] and cur = Buffer.create 16 in
  let flush () =
    if Buffer.length cur > 0 then begin
      words := Buffer.contents cur :: !words;
      Buffer.clear cur
    end
  in
  List.iter
    (fun (cp, i, used) ->
      match cp with
      | Some cp when is_unicode_whitespace cp -> flush ()
      | _ -> Buffer.add_substring cur s i used)
    (decode_all s);
  flush ();
  List.rev !words

let trim_pattern s =
  let parts = decode_all s in
  let is_ws (cp, _, _) =
    match cp with Some cp -> is_pattern_whitespace cp | None -> false
  in
  let rec drop_front = function
    | x :: rest when is_ws x -> drop_front rest
    | xs -> xs
  in
  let kept = drop_front parts |> List.rev |> drop_front |> List.rev in
  match kept with
  | [] -> ""
  | (_, first, _) :: _ ->
      let _, last, used = List.nth kept (List.length kept - 1) in
      String.sub s first (last + used - first)

(* ---------- lib.rs ---------- *)

type app_declaration = {
  name : string;
  connector_id : string;
  category : string option;
}

let app_connector_ids_from_declarations declarations =
  let seen = ref [] in
  List.filter_map
    (fun app ->
      if List.mem app.connector_id !seen then None
      else begin
        seen := app.connector_id :: !seen;
        Some app.connector_id
      end)
    declarations

type capability_summary = {
  config_name : string;
  display_name : string;
  plugin_namespace : string option;
  description : string option;
  has_skills : bool;
  mcp_server_names : string list;
  app_connector_ids : string list;
}

let default_capability_summary =
  { config_name = "";
    display_name = "";
    plugin_namespace = None;
    description = None;
    has_skills = false;
    mcp_server_names = [];
    app_connector_ids = [] }

let opt_str = function None -> J.null | Some s -> J.str s

let capability_summary_json s =
  J.obj
    [ ("config_name", J.str s.config_name);
      ("display_name", J.str s.display_name);
      ("plugin_namespace", opt_str s.plugin_namespace);
      ("description", opt_str s.description);
      ("has_skills", J.bool s.has_skills);
      ("mcp_server_names", J.arr (List.map J.str s.mcp_server_names));
      ("app_connector_ids", J.arr (List.map J.str s.app_connector_ids)) ]

type plugin_hook_source = {
  plugin_id : string;
  plugin_root : string;
  plugin_data_root : string;
  source_path : string;
  source_relative_path : string;
  hooks : J.t;
}

type executor_plugin_hook_source = {
  e_plugin_id : string;
  environment_id : string;
  mcp_environment_id : string option;
  mcp_metadata : J.t option;
  e_plugin_root : string;
  manifest_path : string;
  e_source_relative_path : string;
  e_hooks : J.t;
}

type telemetry_metadata = {
  t_plugin_id : string option;
  remote_plugin_id : string option;
  t_capability_summary : capability_summary option;
}

(* ---------- manifest.rs ---------- *)

type 'r mcp_servers = Mcp_path of 'r | Mcp_object of string
type 'r hooks = Hook_paths of 'r list | Hook_inline of J.t list

type 'r manifest_interface = {
  i_display_name : string option;
  short_description : string option;
  long_description : string option;
  developer_name : string option;
  i_category : string option;
  capabilities : string list;
  website_url : string option;
  privacy_policy_url : string option;
  terms_of_service_url : string option;
  default_prompt : string list option;
  brand_color : string option;
  composer_icon : 'r option;
  logo : 'r option;
  logo_dark : 'r option;
  screenshots : 'r list;
}

let default_interface =
  { i_display_name = None;
    short_description = None;
    long_description = None;
    developer_name = None;
    i_category = None;
    capabilities = [];
    website_url = None;
    privacy_policy_url = None;
    terms_of_service_url = None;
    default_prompt = None;
    brand_color = None;
    composer_icon = None;
    logo = None;
    logo_dark = None;
    screenshots = [] }

type 'r manifest = {
  m_name : string;
  version : string option;
  m_description : string option;
  keywords : string list;
  skills : 'r list;
  onboarding_skill : 'r option;
  mcp_servers : 'r mcp_servers option;
  apps : 'r option;
  m_hooks : 'r hooks option;
  interface : 'r manifest_interface option;
}

let manifest_display_name m =
  match m.interface with
  | Some i -> (
      match i.i_display_name with
      | Some raw ->
          let trimmed = trim_pattern raw in
          if trimmed = "" then m.m_name else trimmed
      | None -> m.m_name)
  | None -> m.m_name

let map_result f xs =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | x :: rest -> (
        match f x with Ok y -> go (y :: acc) rest | Error e -> Error e)
  in
  go [] xs

let map_opt_result f = function
  | None -> Ok None
  | Some x -> ( match f x with Ok y -> Ok (Some y) | Error e -> Error e)

(* Evaluation order is upstream's: hooks, mcp_servers, interface
   (composer_icon, logo, logo_dark, screenshots), then the
   struct literal's skills, onboarding_skill, apps.  The first
   error wins and later resources are never mapped. *)
let try_map_resources map m =
  let ( let* ) = Result.bind in
  let* hooks =
    match m.m_hooks with
    | Some (Hook_paths paths) ->
        let* mapped = map_result map paths in
        Ok (Some (Hook_paths mapped))
    | Some (Hook_inline inline) -> Ok (Some (Hook_inline inline))
    | None -> Ok None
  in
  let* mcp_servers =
    match m.mcp_servers with
    | Some (Mcp_path path) ->
        let* mapped = map path in
        Ok (Some (Mcp_path mapped))
    | Some (Mcp_object obj) -> Ok (Some (Mcp_object obj))
    | None -> Ok None
  in
  let* interface =
    match m.interface with
    | None -> Ok None
    | Some i ->
        let* composer_icon = map_opt_result map i.composer_icon in
        let* logo = map_opt_result map i.logo in
        let* logo_dark = map_opt_result map i.logo_dark in
        let* screenshots = map_result map i.screenshots in
        Ok
          (Some
             { i with composer_icon; logo; logo_dark; screenshots })
  in
  let* skills = map_result map m.skills in
  let* onboarding_skill = map_opt_result map m.onboarding_skill in
  let* apps = map_opt_result map m.apps in
  Ok { m with skills; onboarding_skill; mcp_servers; apps;
              m_hooks = hooks; interface }

(* ---------- path-uri starts_with + provider.rs ---------- *)

let contains_ci haystack needle =
  U.contains_substring (String.lowercase_ascii haystack)
    (String.lowercase_ascii needle)

(* Percent-encoded native separators fail closed. *)
let has_encoded_separator uri =
  contains_ci uri "%2f" || contains_ci uri "%5c"

let split_uri uri =
  match String.index_opt uri ':' with
  | Some i
    when i + 2 < String.length uri
         && uri.[i + 1] = '/' && uri.[i + 2] = '/' ->
      let rest = String.sub uri (i + 3) (String.length uri - i - 3) in
      (match String.index_opt rest '/' with
       | Some j ->
           Some
             ( String.sub uri 0 i,
               String.sub rest 0 j,
               String.sub rest j (String.length rest - j) )
       | None -> Some (String.sub uri 0 i, rest, ""))
  | _ -> None

let path_segments path =
  String.split_on_char '/' path |> List.filter (fun s -> s <> "")

let is_drive_segment seg =
  String.length seg = 2
  && seg.[1] = ':'
  && ((seg.[0] >= 'a' && seg.[0] <= 'z')
      || (seg.[0] >= 'A' && seg.[0] <= 'Z'))

let rec segments_prefix ~windows base path =
  match (base, path) with
  | [], _ -> true
  | b :: bs, p :: ps ->
      let equal =
        if windows then
          String.lowercase_ascii b = String.lowercase_ascii p
        else b = p
      in
      equal && segments_prefix ~windows bs ps
  | _ :: _, [] -> false

(* Lexical containment on URI authority + segment boundaries;
   opaque fallback URIs contain only themselves (equality arm). *)
let path_uri_starts_with ~base uri =
  if uri = base then true
  else if has_encoded_separator uri || has_encoded_separator base
  then false
  else
    match (split_uri uri, split_uri base) with
    | Some (scheme, host, path), Some (bscheme, bhost, bpath) ->
        if scheme <> bscheme || host <> bhost then false
        else
          let segs = path_segments path in
          let bsegs = path_segments bpath in
          let windows_of = function
            | s :: _ -> is_drive_segment s
            | [] -> false
          in
          if windows_of segs <> windows_of bsegs then false
          else segments_prefix ~windows:(windows_of segs) bsegs segs
    | _ -> false

type resource_locator = { env_id : string; path : string }
type resolved_location = { loc_env_id : string; root : string }

type resolved_plugin = {
  selected_root_id : string;
  location : resolved_location;
  r_manifest_path : resource_locator;
  r_manifest : resource_locator manifest;
}

let resource_outside_root_error ~root ~path =
  Printf.sprintf "plugin resource path `%s` is outside package root `%s`"
    path root

let environment_resource ~environment_id ~root path =
  if not (path_uri_starts_with ~base:root path) then
    Error (resource_outside_root_error ~root ~path)
  else Ok { env_id = environment_id; path }

let from_environment ~selected_root_id ~environment_id ~root
    ~manifest_path manifest =
  let ( let* ) = Result.bind in
  let* r_manifest_path =
    environment_resource ~environment_id ~root manifest_path
  in
  let* r_manifest =
    try_map_resources
      (environment_resource ~environment_id ~root)
      manifest
  in
  Ok
    { selected_root_id;
      location = { loc_env_id = environment_id; root };
      r_manifest_path;
      r_manifest }

(* ---------- load_outcome.rs ---------- *)

let max_capability_summary_description_len = 1024

type discovery_mode = Recursive | Direct_children

type loaded_plugin = {
  config_name : string;
  l_remote_plugin_id : string option;
  manifest_name : string option;
  l_plugin_namespace : string option;
  manifest_description : string option;
  root : string;
  enabled : bool;
  skill_roots : string list;
  skill_discovery_mode : discovery_mode;
  disabled_skill_paths : string list;
  has_enabled_skills : bool;
  mcp_servers : (string * J.t) list;
  l_apps : app_declaration list;
  hook_sources : plugin_hook_source list;
  hook_load_warnings : string list;
  error : string option;
}

let is_active p = p.enabled && p.error = None

let loaded_display_name p =
  Option.value p.manifest_name ~default:p.config_name

let is_agent_plugin p = p.skill_discovery_mode = Direct_children

let prompt_safe_plugin_description = function
  | None -> None
  | Some description ->
      let joined = String.concat " " (split_whitespace description) in
      if joined = "" then None
      else
        Some
          (U.utf8_take_chars max_capability_summary_description_len
             joined)

let capability_summary_from_loaded p =
  if not (is_active p) then None
  else
    let mcp_server_names =
      List.sort String.compare (List.map fst p.mcp_servers)
    in
    let summary =
      { config_name = p.config_name;
        display_name = loaded_display_name p;
        plugin_namespace = p.l_plugin_namespace;
        description =
          prompt_safe_plugin_description p.manifest_description;
        has_skills = p.has_enabled_skills;
        mcp_server_names;
        app_connector_ids = app_connector_ids_from_declarations p.l_apps }
    in
    if
      summary.has_skills
      || summary.mcp_server_names <> []
      || summary.app_connector_ids <> []
    then Some summary
    else None

type plugin_metadata = {
  remote_id : string option;
  md_description : string option;
  priority : string;
}

type load_outcome = {
  plugins : loaded_plugin list;
  capability_summaries : capability_summary list;
  skill_catalog : (string * plugin_metadata) list;
}

let from_plugins ?(skill_catalog = []) plugins =
  { plugins;
    capability_summaries =
      List.filter_map capability_summary_from_loaded plugins;
    skill_catalog }

let default_outcome = from_plugins []

let without_plugins outcome disabled_plugin_ids =
  if disabled_plugin_ids = [] then outcome
  else
    let plugins =
      List.map
        (fun p ->
          if List.mem p.config_name disabled_plugin_ids then
            { p with enabled = false }
          else p)
        outcome.plugins
    in
    let skill_catalog =
      if outcome.skill_catalog = [] then []
      else
        List.filter
          (fun (id, metadata) ->
            (not (List.mem id disabled_plugin_ids))
            && not
                 (match metadata.remote_id with
                  | Some remote -> List.mem remote disabled_plugin_ids
                  | None -> false))
          outcome.skill_catalog
    in
    from_plugins ~skill_catalog plugins

type plugin_skill_root = {
  sr_path : string;
  sr_plugin_id : string;
  sr_remote_plugin_id : string option;
  sr_plugin_namespace : string;
  sr_plugin_root : string;
  sr_discovery_mode : discovery_mode;
}

let effective_plugin_skill_roots outcome =
  let seen = ref [] and roots = ref [] in
  List.iter
    (fun p ->
      if is_active p then
        match p.l_plugin_namespace with
        | None -> ()
        | Some namespace ->
            List.iter
              (fun path ->
                if not (List.mem path !seen) then begin
                  seen := path :: !seen;
                  roots :=
                    { sr_path = path;
                      sr_plugin_id = p.config_name;
                      sr_remote_plugin_id = p.l_remote_plugin_id;
                      sr_plugin_namespace = namespace;
                      sr_plugin_root = p.root;
                      sr_discovery_mode = p.skill_discovery_mode }
                    :: !roots
                end)
              p.skill_roots)
    outcome.plugins;
  List.sort (fun a b -> String.compare a.sr_path b.sr_path) !roots

let effective_mcp_servers outcome =
  let acc = ref [] in
  List.iter
    (fun p ->
      if is_active p then
        List.iter
          (fun (name, config) ->
            if not (List.mem_assoc name !acc) then
              acc := (name, config) :: !acc)
          p.mcp_servers)
    outcome.plugins;
  List.rev !acc

let effective_apps outcome =
  app_connector_ids_from_declarations
    (List.concat_map
       (fun p -> if is_active p then p.l_apps else [])
       outcome.plugins)

let effective_plugin_hook_sources outcome =
  List.concat_map
    (fun p -> if is_active p then p.hook_sources else [])
    outcome.plugins

let effective_plugin_hook_warnings outcome =
  List.concat_map
    (fun p -> if is_active p then p.hook_load_warnings else [])
    outcome.plugins

(* ---------- bundled_hooks.rs ---------- *)

type hook_handler =
  | Mcp_tool of { server : string; tool : string; input_empty : bool }
  | Other_handler

type bundled_target =
  | Mcp_server of { server : string; tool : string }
  | App of { server : string; connector_id : string; tool : string }

type bundled_hook = {
  b_plugin_id : string;
  events : string list;
  target : bundled_target;
}

let cleanup_events = [ "Stop"; "Interrupt"; "SubagentStop" ]

let allowlisted_bundled_hooks =
  let mcp plugin_id server =
    { b_plugin_id = plugin_id;
      events = cleanup_events;
      target = Mcp_server { server; tool = "turn_ended" } }
  in
  [ mcp "browser@openai-bundled" "node_repl";
    mcp "chrome@openai-bundled" "node_repl";
    mcp "chrome-dev@openai-bundled" "node_repl";
    mcp "chrome-internal@openai-bundled" "node_repl";
    mcp "computer-use@openai-bundled" "node_repl";
    mcp "unified-computer-use@openai-bundled" "cua_repl";
    { b_plugin_id = "browser@openai-curated-remote";
      events = cleanup_events;
      target =
        App
          { server = "codex_apps";
            connector_id = "connector_openai_browser";
            tool = "browser.turn_ended" } } ]

let bundled_hook_app_connector_id ~plugin_id ~event ~matcher handler =
  match handler with
  | Mcp_tool { server; tool; input_empty }
    when plugin_id = "codex-dream-memory@openai-bundled"
         && event = "SessionStart"
         && matcher = Some "^(startup|compact)$"
         && server = "codex_apps"
         && tool = "codex_dream_memory.get_mec"
         && input_empty ->
      Some "connector_openai_codex_dream_memory"
  | _ -> None

let is_allowlisted_bundled_cleanup_hook ~plugin_id ~event ~matcher
    handler ~app_connector_id =
  match handler with
  | Other_handler -> false
  | Mcp_tool { server; tool; input_empty } ->
      matcher = None
      && List.exists
           (fun hook ->
             hook.b_plugin_id = plugin_id
             && List.mem event hook.events
             &&
             match hook.target with
             | Mcp_server { server = expected; tool = expected_tool } ->
                 server = expected && tool = expected_tool
             | App { server = expected; connector_id; tool = expected_tool } ->
                 server = expected && tool = expected_tool
                 && input_empty
                 && app_connector_id = Some connector_id)
           allowlisted_bundled_hooks

(* ---------- utils/plugins defaults ---------- *)

let openai_primary_runtime_marketplace_name = "openai-primary-runtime"
let openai_bundled_marketplace_name = "openai-bundled"
let openai_bundled_alpha_marketplace_name = "openai-bundled-alpha"
let default_discovery_mode = Recursive
let plugin_priorities = [ "User"; "Managed"; "MarketplaceDefault"; "Bundled" ]
let default_plugin_priority = "User"

let plugin_priority_for_local_id id =
  match String.rindex_opt id '@' with
  | Some i ->
      let marketplace =
        String.sub id (i + 1) (String.length id - i - 1)
      in
      if
        List.mem marketplace
          [ openai_bundled_marketplace_name;
            openai_bundled_alpha_marketplace_name;
            openai_primary_runtime_marketplace_name ]
      then "Bundled"
      else "User"
  | None -> "User"

let default_plugin_metadata =
  { remote_id = None; md_description = None; priority = "User" }

let migrated_command_skills_root plugin_root =
  plugin_root ^ "/.codex-plugin/migrated-command-skills"

let production_agrees () =
  (* prompt-safe: production copy must match the unicode split *)
  D.prompt_safe_plugin_description
    (Some "a\xc2\xa0b\xe3\x80\x80c\x0bd\xe2\x80\xa8e")
  = prompt_safe_plugin_description
      (Some "a\xc2\xa0b\xe3\x80\x80c\x0bd\xe2\x80\xa8e")
  && D.prompt_safe_plugin_description (Some "  x \t y\n") = Some "x y"
  && app_connector_ids_from_declarations
       [ { name = "a"; connector_id = "1"; category = None };
         { name = "b"; connector_id = "1"; category = Some "c" };
         { name = "c"; connector_id = "2"; category = None } ]
     = [ "1"; "2" ]
  && D.app_connector_ids_from_declarations
       (D.app_declarations_from_remote_app_ids [ "1"; "1"; "2" ])
     = [ "1"; "2" ]
  && manifest_display_name
       { m_name = "demo"; version = None; m_description = None;
         keywords = []; skills = []; onboarding_skill = None;
         mcp_servers = None; apps = None; m_hooks = None;
         interface =
           Some
             { default_interface with
               i_display_name = Some "\xc2\xa0Demo\xc2\xa0" } }
     = "\xc2\xa0Demo\xc2\xa0"
  && path_uri_starts_with ~base:"file:///p/root" "file:///p/root2/x"
     = false
  && path_uri_starts_with ~base:"file:///p/root" "file:///p/root/x"
  && is_allowlisted_bundled_cleanup_hook
       ~plugin_id:"browser@openai-bundled" ~event:"Stop" ~matcher:None
       (Mcp_tool
          { server = "node_repl"; tool = "turn_ended";
            input_empty = false })
       ~app_connector_id:None
  && not
       (is_allowlisted_bundled_cleanup_hook
          ~plugin_id:"browser@openai-curated-remote" ~event:"Stop"
          ~matcher:None
          (Mcp_tool
             { server = "codex_apps"; tool = "browser.turn_ended";
               input_empty = true })
          ~app_connector_id:None)
