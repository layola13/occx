(* User config default supply for the exec surface: the
   handful of $CODEX_HOME/config.toml keys the provider
   default assembly needs when root has not supplied a
   resolved value (sandbox_mode and its workspace-write
   network/roots, skills.bundled.enabled). This is a
   deliberately small TOML subset reader (top-level and
   dotted table headers, string/bool/string-array values,
   comments), not the config layer stack: project config,
   trust, profiles, CLI overrides and config errors remain
   root/protocol-track supply, and an explicit root value
   (with_sandbox_mode, assemble_exec_request_supplied)
   always wins over these defaults. Overlap registered:
   protocol/cli tracks carry full config resolution;
   nothing replaced. *)

let codex_home () =
  match Sys.getenv_opt "CODEX_HOME" with
  | Some home when home <> "" -> Some home
  | _ -> (
      match Sys.getenv_opt "HOME" with
      | Some home when home <> "" ->
          Some (Filename.concat home ".codex")
      | _ -> None)

let trim = String.trim

let strip_comment line =
  let len = String.length line in
  let rec go i in_single in_double =
    if i >= len then line
    else
      match line.[i] with
      | '\'' when not in_double -> go (i + 1) (not in_single) in_double
      | '"' when not in_single -> go (i + 1) in_single (not in_double)
      | '#' when not in_single && not in_double ->
          String.sub line 0 i
      | _ -> go (i + 1) in_single in_double
  in
  go 0 false false

(* (section, key, raw value) triples in file order; section
   is "" for top level. Array-of-tables headers ([[..]])
   open a section whose plain keys are not defaults, so
   they are recorded under a distinct name. *)
let entries () =
  match codex_home () with
  | None -> []
  | Some home -> (
      let path = Filename.concat home "config.toml" in
      match
        (try
           let ic = open_in_bin path in
           let contents =
             really_input_string ic (in_channel_length ic)
           in
           close_in ic;
           Some contents
         with _ -> None)
      with
      | None -> []
      | Some contents ->
          let section = ref "" in
          let acc = ref [] in
          List.iter
            (fun raw_line ->
              let line = trim (strip_comment raw_line) in
              let len = String.length line in
              if len >= 2 && line.[0] = '[' then
                if len >= 4 && line.[1] = '[' then
                  section :=
                    "[[" ^ trim (String.sub line 2 (len - 4)) ^ "]]"
                else section := trim (String.sub line 1 (len - 2))
              else
                match String.index_opt line '=' with
                | Some i when i > 0 ->
                    let key = trim (String.sub line 0 i) in
                    let value =
                      trim
                        (String.sub line (i + 1) (len - i - 1))
                    in
                    acc := (!section, key, value) :: !acc
                | _ -> ())
            (String.split_on_char '\n' contents);
          List.rev !acc)

let raw_value ~section ~key =
  (* Last definition wins, as in TOML table merging. *)
  List.fold_left
    (fun acc (s, k, v) -> if s = section && k = key then Some v else acc)
    None (entries ())

let unquote value =
  let value = trim value in
  let len = String.length value in
  if len >= 2 && value.[0] = '"' && value.[len - 1] = '"' then
    Some (String.sub value 1 (len - 2))
  else if len >= 2 && value.[0] = '\'' && value.[len - 1] = '\'' then
    Some (String.sub value 1 (len - 2))
  else None

let string_value ~section ~key =
  match raw_value ~section ~key with
  | Some value -> unquote value
  | None -> None

let bool_value ~section ~key =
  match raw_value ~section ~key with
  | Some "true" -> Some true
  | Some "false" -> Some false
  | _ -> None

let string_array_value ~section ~key =
  match raw_value ~section ~key with
  | Some value ->
      let value = trim value in
      let len = String.length value in
      if len >= 2 && value.[0] = '[' && value.[len - 1] = ']' then
        let inner = String.sub value 1 (len - 2) in
        let parts =
          List.filter_map
            (fun part ->
              let part = trim part in
              if part = "" then None else unquote part)
            (String.split_on_char ',' inner)
        in
        Some parts
      else None
  | None -> None

(* Top-level sandbox_mode spelling (config.toml), validated
   against the SandboxMode spellings; anything else is not
   a default the provider may guess from. *)
let sandbox_mode () =
  (* Fully resolved mode bridged by the root config loader
     (config + -c + -s/--sandbox session override) wins over
     the raw config.toml spelling, same as web_search. *)
  match Sys.getenv_opt "OCCX_RESOLVED_SANDBOX_MODE" with
  | Some
      (("read-only" | "workspace-write" | "danger-full-access"
       | "external-sandbox") as mode) ->
      Some mode
  | _ -> (
      match string_value ~section:"" ~key:"sandbox_mode" with
      | Some
          (("read-only" | "workspace-write" | "danger-full-access"
           | "external-sandbox") as mode) ->
          Some mode
      | _ -> None)

let workspace_write_network_access () =
  match Sys.getenv_opt "OCCX_RESOLVED_NETWORK_ACCESS" with
  | Some "true" -> Some true
  | Some "false" -> Some false
  | _ ->
      bool_value ~section:"sandbox_workspace_write"
        ~key:"network_access"

(* Top-level approval_policy spelling; root-bridged resolved
   value (config + -c + -a) wins. *)
let approval_policy () =
  match Sys.getenv_opt "OCCX_RESOLVED_APPROVAL_POLICY" with
  | Some (("never" | "on-request" | "untrusted" | "granular") as v) ->
      Some v
  | _ -> (
      match string_value ~section:"" ~key:"approval_policy" with
      | Some
          (("never" | "on-request" | "on-failure" | "untrusted"
           | "granular") as v) ->
          Some (if v = "on-failure" then "on-request" else v)
      | _ -> None)

let workspace_write_writable_roots () =
  string_array_value ~section:"sandbox_workspace_write"
    ~key:"writable_roots"

(* [skills.bundled] enabled (config skills_config.rs
   bundled_skills_enabled_from_stack): default true, a
   malformed value also defaults true upstream. *)
let bundled_skills_enabled () =
  match bool_value ~section:"skills.bundled" ~key:"enabled" with
  | Some enabled -> enabled
  | None -> true

(* [tools.experimental_request_user_input] enabled
   (config resolve_experimental_request_user_input_enabled):
   default true, only an explicit false disables. *)
let experimental_request_user_input_enabled () =
  match
    bool_value ~section:"tools.experimental_request_user_input"
      ~key:"enabled"
  with
  | Some enabled -> enabled
  | None -> true

(* [features] default_mode_request_user_input (Feature::
   DefaultModeRequestUserInput, UnderDevelopment, default
   false). *)
let default_mode_request_user_input_enabled () =
  match
    bool_value ~section:"features"
      ~key:"default_mode_request_user_input"
  with
  | Some enabled -> enabled
  | None -> false

(* [features] <key> (features/src/lib.rs FeatureSpec
   default_enabled): only an explicit value overrides the
   caller's registered default. *)
let feature_enabled ~key ~default =
  match bool_value ~section:"features" ~key with
  | Some enabled -> enabled
  | None -> default

(* Top-level web_search (WebSearchMode, default cached):
   disabled/cached/indexed/live spellings only. *)
let web_search_mode () =
  (* Fully resolved mode bridged by the root config loader
     (config + -c + --web-search/--search) wins over the raw
     config.toml spelling. *)
  match Sys.getenv_opt "OCCX_RESOLVED_WEB_SEARCH" with
  | Some (("disabled" | "cached" | "indexed" | "live") as mode) ->
      Some mode
  | _ -> (
      match string_value ~section:"" ~key:"web_search" with
      | Some (("disabled" | "cached" | "indexed" | "live") as mode) ->
          Some mode
      | _ -> None)

(* Top-level developer_instructions: prepended as its own
   part of the second developer message (pass 14 oracle
   capture), ahead of the skills catalog part. *)
let developer_instructions () =
  string_value ~section:"" ~key:"developer_instructions"

(* Top-level instructions: base-instructions override
   (config mod.rs base_instructions = override or
   model_instructions_file or cfg.instructions; the file
   arm resolves against cwd and stays root supply). *)
let instructions () = string_value ~section:"" ~key:"instructions"

(* Top-level personality spelling (protocol config_types
   Personality): none/friendly/pragmatic only; anything else
   is a config error upstream and not a default the provider
   may guess from. *)
let personality () =
  match string_value ~section:"" ~key:"personality" with
  | Some (("none" | "friendly" | "pragmatic") as value) ->
      Some value
  | _ -> None

(* Top-level model_instructions_file raw path spelling; the
   file read (relative to cwd, trimmed, empty/missing is a
   hard error) is the caller's (config mod.rs
   try_read_non_empty_file). *)
let model_instructions_file () =
  string_value ~section:"" ~key:"model_instructions_file"

(* Top-level include_* instruction gates (config mod.rs):
   all default true, only an explicit false disables. *)
let include_permissions_instructions () =
  match
    bool_value ~section:"" ~key:"include_permissions_instructions"
  with
  | Some enabled -> enabled
  | None -> true

let include_environment_context () =
  match
    bool_value ~section:"" ~key:"include_environment_context"
  with
  | Some enabled -> enabled
  | None -> true

let include_environment_context_time () =
  match
    bool_value ~section:"" ~key:"include_environment_context_time"
  with
  | Some enabled -> enabled
  | None -> true

(* [skills] include_instructions (config skills_config.rs):
   default true, only an explicit false disables. *)
let include_skill_instructions () =
  match bool_value ~section:"skills" ~key:"include_instructions" with
  | Some enabled -> enabled
  | None -> true

(* Top-level service_tier raw spelling; request-value
   mapping and catalog filtering are the caller's
   (config mod.rs + openai_models service_tier_for_request). *)
let service_tier () = string_value ~section:"" ~key:"service_tier"

(* Top-level model_reasoning_effort / model_verbosity /
   model_reasoning_summary spellings; validation against
   the model catalog is the caller's (client.rs
   build_reasoning / verbosity gate). *)
let model_reasoning_effort () =
  string_value ~section:"" ~key:"model_reasoning_effort"

let model_verbosity () =
  string_value ~section:"" ~key:"model_verbosity"

let model_reasoning_summary () =
  string_value ~section:"" ~key:"model_reasoning_summary"

(* [agents] enabled (config agents_enabled, default true):
   false resolves the multi-agent version to Disabled. *)
let agents_enabled () =
  match bool_value ~section:"agents" ~key:"enabled" with
  | Some enabled -> enabled
  | None -> true

(* Any [agents.<role>] table: spec_plan expose_agent_type is
   !config.agent_roles.is_empty(). *)
let agent_roles_configured () =
  List.exists
    (fun (section, _, _) ->
      String.length section > 7
      && String.sub section 0 7 = "agents.")
    (entries ())

(* [agents.<role>] declarations (config agent_roles, a
   BTreeMap, so name order): (name, description, config_file)
   with last-definition-wins per key, as in TOML table
   merging. Only single-segment role names are defaults the
   provider may guess from; nested tables and array-of-tables
   stay root supply. The spawn_agent agent_type listing built
   from these is Codex_default_tool_supply. *)
type agent_role = {
  role_name : string;
  role_description : string option;
  role_config_file : string option;
}

let agent_roles () =
  let names =
    List.fold_left
      (fun acc (section, _, _) ->
        if
          String.length section > 7
          && String.sub section 0 7 = "agents."
        then
          let name =
            String.sub section 7 (String.length section - 7)
          in
          if String.contains name '.' || List.mem name acc then acc
          else name :: acc
        else acc)
      [] (entries ())
  in
  List.sort String.compare names
  |> List.map (fun name ->
         {
           role_name = name;
           role_description =
             string_value ~section:("agents." ^ name)
               ~key:"description";
           role_config_file =
             string_value ~section:("agents." ^ name)
               ~key:"config_file";
         })
