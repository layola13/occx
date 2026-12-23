(* Config diagnostics + strict-config unknown-field checking (OCCX-006).

   Upstream correspondence (baseline 52baeae):
   - TextPosition / TextRange / ConfigError / format_config_error:
     codex-rs/config/src/diagnostics.rs (rendering transcribed verbatim:
     "path:line:column: message", gutter, caret highlight)
   - unknown-field error + ignored-config warning wording:
     codex-rs/config/src/strict_config.rs
     ("unknown configuration field `a.b`";
      "Codex is ignoring N unrecognized configuration setting(s)...")

   STUB: span lookup for a config path inside the source text
   (diagnostics.rs span_for_config_path, built on toml_edit spans) is
   approximated by a textual search for the last path segment's key;
   exact spans need the comment-preserving document model (OCCX-023). *)

module T = Codex_toml
module F = Codex_config_fields

type text_position = { line : int; column : int }
type text_range = { start : text_position; end_ : text_position }
type config_error = { path : string; range : text_range; message : string }

let default_range =
  let p = { line = 1; column = 1 } in
  { start = p; end_ = p }

let range_of_toml_error (e : T.error) =
  let p = { line = e.line; column = e.column } in
  { start = p; end_ = p }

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
   tables whose struct shape is in Codex_config_surface (serde_ignored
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
                              Codex_config_types.config_profile_field_names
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
            Codex_config_surface.struct_field_names struct_name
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

(* STUB span lookup: find "key" textually (see header). *)
let range_for_key_path contents path =
  match List.rev path with
  | [] -> default_range
  | key :: _ -> (
      let lines = String.split_on_char '\n' contents in
      let rec search line_no = function
        | [] -> default_range
        | line :: rest ->
            let trimmed = String.trim line in
            let hit =
              let n = String.length key in
              String.length trimmed >= n
              && String.sub trimmed 0 n = key
              && (String.length trimmed = n
                  || trimmed.[n] = ' ' || trimmed.[n] = '='
                  || trimmed.[n] = '.')
            in
            if hit then
              let column =
                match String.index_opt line key.[0] with
                | Some i -> i + 1
                | None -> 1
              in
              let p = { line = line_no; column } in
              { start = p; end_ = { p with column = column + String.length key - 1 } }
            else search (line_no + 1) rest
      in
      search 1 lines)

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
