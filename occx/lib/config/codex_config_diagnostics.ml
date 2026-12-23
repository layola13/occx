(* Config diagnostics + strict-config unknown-field checking (OCCX-006).

   Upstream correspondence (baseline 52baeae):
   - TextPosition / TextRange / ConfigError / format_config_error:
     codex-rs/config/src/diagnostics.rs (rendering transcribed verbatim:
     "path:line:column: message", gutter, caret highlight)
   - unknown-field error + ignored-config warning wording:
     codex-rs/config/src/strict_config.rs
     ("unknown configuration field `a.b`";
      "Codex is ignoring N unrecognized configuration setting(s)...")

   Depth pass: span lookup is path-aware (section headers, dotted
   keys, inline tables, quoted keys), mirroring diagnostics.rs
   span_for_toml_key_path: the last segment's key span wins, falling
   back to the table header span. *)

module T = Codex_toml
module F = Codex_config_toml_field_tables

type text_position = { line : int; column : int }
type text_range = { start : text_position; end_ : text_position }
type config_error = { path : string; range : text_range; message : string }

let default_range =
  let p = { line = 1; column = 1 } in
  { start = p; end_ = p }

let range_of_toml_error (e : T.error) =
  let p = { line = e.line; column = e.column } in
  {
    start = p;
    end_ = { line = e.line; column = e.column + max 0 (e.span_length - 1) };
  }

let config_error_of_toml ~path (e : T.error) =
  { path; range = range_of_toml_error e; message = e.message }

let format_config_error error contents =
  let start = error.range.start in
  let buf = Buffer.create 128 in
  Buffer.add_string buf
    (Printf.sprintf "%s:%d:%d: %s\n" error.path start.line start.column
       error.message);
  let lines = String.split_on_char '\n' contents in
  match List.nth_opt lines (start.line - 1) with
  | None -> String.trim (Buffer.contents buf)
  | Some line ->
      let line =
        let n = String.length line in
        if n > 0 && line.[n - 1] = '\r' then String.sub line 0 (n - 1)
        else line
      in
      let gutter = String.length (string_of_int start.line) in
      Buffer.add_string buf
        (Printf.sprintf "%*s |\n" gutter "");
      Buffer.add_string buf
        (Printf.sprintf "%*d | %s\n" gutter start.line line);
      let highlight_len =
        if error.range.end_.line = start.line
           && error.range.end_.column >= start.column
        then error.range.end_.column - start.column + 1
        else 1
      in
      Buffer.add_string buf
        (Printf.sprintf "%*s | %s%s\n" gutter ""
           (String.make (max 0 (start.column - 1)) ' ')
           (String.make (max 1 highlight_len) '^'));
      String.trim (Buffer.contents buf)

(* ---------- strict_config.rs: unknown fields ---------- *)

(* Paths of fields serde would ignore for ConfigToml: unknown top-level
   keys, unknown [features] keys (also under profiles), unknown legacy
   profile keys, and -- second pass -- unknown keys inside nested
   tables whose struct shape is in Codex_config_upstream_surface_inventory (serde_ignored
   equivalent for the deny-unknown / fixed-field structs below;
   flattened maps like [permissions.*], [hooks] events and
   [features] structured tables are intentionally not descended). *)
let unknown_field_paths value =
  match value with
  | T.Table entries ->
      let top =
        List.filter_map
          (fun (k, _) ->
            if F.is_known_config_field k then None else Some [ k ])
          entries
      in
      let feature_paths prefix = function
        | Some (T.Table fs) ->
            List.filter_map
              (fun (k, _) ->
                if F.is_known_feature_key k then None
                else Some (prefix @ [ k ]))
              fs
        | _ -> []
      in
      let features =
        feature_paths [ "features" ] (List.assoc_opt "features" entries)
      in
      let profile_paths =
        match List.assoc_opt "profiles" entries with
        | Some (T.Table profiles) ->
            List.concat_map
              (fun (name, profile) ->
                match profile with
                | T.Table pfields ->
                    let unknown =
                      List.filter_map
                        (fun (k, _) ->
                          if
                            List.mem k
                              Codex_config_toml_types.config_profile_field_names
                          then None
                          else Some [ "profiles"; name; k ])
                        pfields
                    in
                    unknown
                    @ feature_paths
                        [ "profiles"; name; "features" ]
                        (List.assoc_opt "features" pfields)
                | _ -> [])
              profiles
        | _ -> []
      in
      let nested =
        let struct_for_field name =
          match
            List.find_opt
              (fun (f : F.field) -> f.name = name)
              F.config_toml_fields
          with
          | None -> None
          | Some field ->
              let t = field.rust_type in
              let inner =
                if
                  String.length t > 8
                  && String.sub t 0 7 = "Option<"
                  && t.[String.length t - 1] = '>'
                then String.sub t 7 (String.length t - 8)
                else t
              in
              Some inner
        in
        let check_table prefix struct_name value =
          let known =
            Codex_config_upstream_surface_inventory.struct_field_names struct_name
          in
          if known = [] then []
          else
            match value with
            | T.Table fields ->
                List.filter_map
                  (fun (k, _) ->
                    if List.mem k known then None else Some (prefix @ [ k ]))
                  fields
            | _ -> []
        in
        List.concat_map
          (fun (k, v) ->
            match struct_for_field k with
            | Some struct_name
              when List.mem struct_name
                     [
                       "AutoReviewToml";
                       "BrowserUseConfigToml";
                       "ComputerUseConfigToml";
                       "ShellEnvironmentPolicyToml";
                       "SandboxWorkspaceWrite";
                       "History";
                       "RolloutTraceToml";
                       "Tui";
                       "ToolsToml";
                       "AgentsToml";
                       "GoalsToml";
                       "MemoriesToml";
                       "SkillsConfig";
                       "AnalyticsConfigToml";
                       "FeedbackConfigToml";
                       "OtelConfigToml";
                       "WindowsToml";
                       "Notice";
                       "RealtimeToml";
                       "GhostSnapshotToml";
                     ] ->
                check_table [ k ] struct_name v
            | _ -> [])
          entries
        @ (match List.assoc_opt "mcp_servers" entries with
          | Some (T.Table servers) ->
              List.concat_map
                (fun (name, server) ->
                  check_table [ "mcp_servers"; name ] "RawMcpServerConfig"
                    server)
                servers
          | _ -> [])
        @ (match List.assoc_opt "model_providers" entries with
          | Some (T.Table providers) ->
              List.concat_map
                (fun (name, provider) ->
                  check_table [ "model_providers"; name ]
                    "ModelProviderInfo" provider)
                providers
          | _ -> [])
        @ (match List.assoc_opt "projects" entries with
          | Some (T.Table projects) ->
              List.concat_map
                (fun (name, project) ->
                  check_table [ "projects"; name ] "ProjectConfig" project)
                projects
          | _ -> [])
      in
      top @ features @ profile_paths @ nested
  | _ -> []

(* span_for_toml_key_path: locate the key span for [path] in the
   source text.  Walks section headers ([a.b]), dotted assignments
   (a.b = v) and inline tables (a = { b = v }); quoted key segments
   match their decoded form. *)
let range_for_key_path contents path =
  let lines = String.split_on_char '\n' contents in
  let split_dotted text =
    (* split on dots outside quotes *)
    let n = String.length text in
    let rec go i in_str start acc =
      if i >= n then List.rev (String.sub text start (n - start) :: acc)
      else
        match text.[i] with
        | '"' -> go (i + 1) (not in_str) start acc
        | '.' when not in_str ->
            go (i + 1) in_str (i + 1) (String.sub text start (i - start) :: acc)
        | _ -> go (i + 1) in_str start acc
    in
    List.map String.trim (go 0 false 0 [])
  in
  let unquote text =
    let t = String.trim text in
    let n = String.length t in
    if n >= 2 && (t.[0] = '"' || t.[0] = '\'') && t.[n - 1] = t.[0] then
      String.sub t 1 (n - 2)
    else t
  in
  let make_range line_no column length =
    {
      start = { line = line_no; column };
      end_ = { line = line_no; column = column + max 0 (length - 1) };
    }
  in
  let rec search line_no current_section = function
    | [] -> None
    | line :: rest ->
        let trimmed = String.trim line in
        let indent = String.length line - String.length trimmed in
        if trimmed = "" || trimmed.[0] = '#' then
          search (line_no + 1) current_section rest
        else if trimmed.[0] = '[' then
          let is_aot =
            String.length trimmed > 1 && trimmed.[1] = '['
          in
          let close = String.index_opt trimmed ']' in
          (match close with
          | None -> search (line_no + 1) current_section rest
          | Some close ->
              let inner =
                String.sub trimmed (if is_aot then 2 else 1)
                  (close - if is_aot then 3 else 1)
              in
              let section =
                List.map unquote (split_dotted inner)
              in
              if section = path then
                Some
                  (make_range line_no (indent + 1)
                     (String.length trimmed))
              else search (line_no + 1) section rest)
        else
          (* assignment: key.path = value *)
          let eq =
            let n = String.length line in
            let rec find i in_str =
              if i >= n then None
              else
                match line.[i] with
                | '"' -> find (i + 1) (not in_str)
                | '=' when not in_str -> Some i
                | '#' when not in_str -> None
                | _ -> find (i + 1) in_str
            in
            find 0 false
          in
          (match eq with
          | None -> search (line_no + 1) current_section rest
          | Some eq ->
              let key_text = String.sub line 0 eq in
              let key_path =
                current_section
                @ List.map unquote (split_dotted key_text)
              in
              if key_path = path then
                let column =
                  match
                    List.rev (split_dotted key_text)
                  with
                  | last :: _ -> (
                      let rec find_last i =
                        if
                          i + String.length last <= eq
                          && String.sub line i (String.length last) = last
                        then
                          match find_last (i + 1) with
                          | Some j -> Some j
                          | None -> Some i
                        else if i < eq then find_last (i + 1)
                        else None
                      in
                      match find_last 0 with
                      | Some i -> i + 1
                      | None -> indent + 1)
                  | [] -> indent + 1
                in
                Some
                  (make_range line_no column
                     (String.length
                        (match List.rev path with
                        | k :: _ -> k
                        | [] -> "")))
              else if
                (* inline table ancestor: a = { b = { c = 1 } } *)
                let rec is_prefix a b =
                  match (a, b) with
                  | [], _ -> true
                  | _ :: _, [] -> false
                  | x :: xs, y :: ys -> x = y && is_prefix xs ys
                in
                is_prefix key_path path && key_path <> path
              then
                let rel =
                  let rec drop n l =
                    if n = 0 then l
                    else
                      match l with
                      | [] -> []
                      | _ :: xs -> drop (n - 1) xs
                  in
                  drop (List.length key_path) path
                in
                let value_text =
                  String.sub line (eq + 1) (String.length line - eq - 1)
                in
                let rec find_inline text = function
                  | [] -> None
                  | [ key ] ->
                      let needle = key in
                      let rec scan i =
                        if i + String.length needle > String.length text
                        then None
                        else if
                          String.sub text i (String.length needle) = needle
                        then Some i
                        else scan (i + 1)
                      in
                      scan 0
                  | key :: rest -> (
                      let rec scan i =
                        if i + String.length key > String.length text then
                          None
                        else if String.sub text i (String.length key) = key
                        then
                          match
                            find_inline
                              (String.sub text (i + String.length key)
                                 (String.length text - i
                                - String.length key))
                              rest
                          with
                          | Some j -> Some (i + String.length key + j)
                          | None -> scan (i + 1)
                        else scan (i + 1)
                      in
                      scan 0)
                in
                (match find_inline value_text rel with
                | Some offset ->
                    Some
                      (make_range line_no (eq + 2 + offset)
                         (String.length
                            (match List.rev rel with
                            | k :: _ -> k
                            | [] -> "")))
                | None -> search (line_no + 1) current_section rest)
              else search (line_no + 1) current_section rest)
  in
  match search 1 [] lines with Some range -> range | None -> default_range

let unknown_field_error ~path ~contents value =
  match unknown_field_paths value with
  | [] -> None
  | path_segments :: _ ->
      Some
        {
          path;
          range = range_for_key_path contents path_segments;
          message =
            Printf.sprintf "unknown configuration field `%s`"
              (String.concat "." path_segments);
        }

let bounded_label value =
  if String.length value > 200 then String.sub value 0 200 ^ "…" else value

(* ignored_config_warning (strict_config.rs), core wording; per-field
   migration hints transcribed for the paths upstream special-cases. *)
let ignored_config_warning fields =
  match fields with
  | [] -> None
  | _ ->
      let count = List.length fields in
      let setting = if count = 1 then "setting" else "settings" in
      let buf = Buffer.create 256 in
      Buffer.add_string buf
        (Printf.sprintf
           "Codex is ignoring %d unrecognized configuration %s. Check for \
            typos or deprecated settings."
           count setting);
      let hint = function
        | [ "auto_review"; "experimental_denial_reconsideration_prompt" ] ->
            " Remove \
             auto_review.experimental_denial_reconsideration_prompt from \
             config.toml; Guardian retries replay the original request \
             without a reconsideration prompt."
        | [ "auto_review"; "experimental_policy_template" ] ->
            " Remove auto_review.experimental_policy_template from \
             config.toml."
        | [ "auto_review"; "extra_policy" ] ->
            " To enforce additional Guardian rules, set \
             guardian_extra_policy in managed requirements.toml."
        | [ "windows"; "sandbox_private_desktop" ] ->
            " Remove windows.sandbox_private_desktop; legacy Windows \
             sandboxes always use a private desktop."
        | [ "network_proxy" ] ->
            " Use [features.network_proxy] or \
             [permissions.<name>.network] for settings in config.toml, or \
             [network_proxy], [permissions.network], or \
             [experimental_network] for enforced policy in \
             requirements.toml."
        | [ "allowed_permissions" ] ->
            " Use [allowed_permission_profiles] and default_permissions; \
             the old allowlist is ignored even when both forms are present."
        | [ "include_view_image_tool" ]
        | [ "features"; "include_view_image_tool" ]
        | [ "profiles"; _; "include_view_image_tool" ]
        | [ "profiles"; _; "features"; "include_view_image_tool" ] ->
            " Use [features].view_image to configure the image tool."
        | _ -> ""
      in
      let shown, rest =
        let rec take n acc = function
          | [] -> (List.rev acc, [])
          | xs when n = 0 -> (List.rev acc, xs)
          | x :: xs -> take (n - 1) (x :: acc) xs
        in
        take 3 [] fields
      in
      List.iter
        (fun (source, path) ->
          Buffer.add_string buf
            (Printf.sprintf "\n  %s: `%s` is ignored.%s"
               (bounded_label source)
               (bounded_label (String.concat "." path))
               (hint path)))
        shown;
      (match rest with
       | [] -> ()
       | _ ->
           Buffer.add_string buf
             (Printf.sprintf "\n  ... and %d more ignored settings."
                (List.length rest)));
      Some (Buffer.contents buf)

(* ---------- anyhow error-chain rendering (cli contexts) ----------

   Upstream surfaces config failures through anyhow: the CLI adds a
   context ("failed to load bootstrap configuration" in
   cli/src/cloud_config.rs config_builder, "failed to load
   configuration" for the full build, "failed to resolve CODEX_HOME"
   for find_codex_home) and anyhow's Debug rendering prints
   "Error: <context>\n\nCaused by:\n" with a single cause indented
   four spaces per line, or multiple causes numbered "    N: ..."
   with continuation lines indented past the number.  The config
   loader returns these fully rendered strings so every caller
   (bin/main fatal, app-server) prints the upstream shape without
   re-wrapping; do not add another "Error:" prefix. *)

let indent_lines prefix text =
  text |> String.split_on_char '\n'
  |> List.map (fun line -> prefix ^ line)
  |> String.concat "\n"

let render_anyhow_chain ~context causes =
  let body =
    match causes with
    | [ single ] -> indent_lines "    " single
    | _ ->
        causes
        |> List.mapi (fun i cause ->
               let label = Printf.sprintf "    %d: " i in
               match String.split_on_char '\n' cause with
               | [] -> label
               | first :: rest ->
                   (label ^ first)
                   :: List.map
                        (fun line ->
                          String.make (String.length label) ' ' ^ line)
                        rest
                   |> String.concat "\n")
        |> String.concat "\n"
  in
  Printf.sprintf "Error: %s\n\nCaused by:\n%s" context body

(* toml::de::Error Display: "TOML parse error at line L, column C"
   plus the source snippet and message, ending with a newline. *)
let toml_parse_error_display contents (e : T.error) =
  let lines = String.split_on_char '\n' contents in
  let line_text =
    match List.nth_opt lines (e.line - 1) with
    | Some line ->
        let n = String.length line in
        if n > 0 && line.[n - 1] = '\r' then String.sub line 0 (n - 1)
        else line
    | None -> ""
  in
  let gutter = String.length (string_of_int e.line) in
  Printf.sprintf
    "TOML parse error at line %d, column %d\n%*s |\n%*d | %s\n%*s | %s%s\n%s\n"
    e.line e.column gutter "" gutter e.line line_text gutter ""
    (String.make (max 0 (e.column - 1)) ' ')
    (String.make (max 1 e.span_length) '^')
    e.message

(* A TOML syntax failure in a config file: ConfigLoadError Display
   ("path:line:column: message") with the toml error as its source,
   under the bootstrap context. *)
let render_bootstrap_toml_error ~path ~contents (e : T.error) =
  render_anyhow_chain ~context:"failed to load bootstrap configuration"
    [
      Printf.sprintf "%s:%d:%d: %s" path e.line e.column e.message;
      toml_parse_error_display contents e;
    ]

(* A typed decode failure: serde_path_to_error Display is
   "<message>\nin `<dotted.path>`\n" (trailing newline included),
   under the bootstrap context.  An empty path renders the message
   alone. *)
let render_bootstrap_decode_error ~path ~message =
  let cause =
    match path with
    | [] -> message ^ "\n"
    | _ ->
        Printf.sprintf "%s\nin `%s`\n" message (String.concat "." path)
  in
  render_anyhow_chain ~context:"failed to load bootstrap configuration"
    [ cause ]

(* validate_client_config failures surface from the full config
   build, not the bootstrap load. *)
let render_load_configuration_error message =
  render_anyhow_chain ~context:"failed to load configuration" [ message ]

(* find_codex_home failures: arg0 first warns that PATH aliases
   could not be created, then the CLI context wraps the error. *)
let codex_home_alias_warning message =
  Printf.sprintf
    "WARNING: proceeding, even though we could not create PATH aliases: %s"
    message

let render_codex_home_error message =
  codex_home_alias_warning message
  ^ "\n"
  ^ render_anyhow_chain ~context:"failed to resolve CODEX_HOME" [ message ]
