(* Code-mode exec/wait description composition.  Upstream:
   code-mode-protocol/src/description.rs
   (build_exec_tool_description_and_definitions,
   build_wait_tool_description, ExecDefinition(s), template
   constants verbatim), openai_models CodeModeToolMessages
   override shape.  Semantic 1:1 transcription;
   completeness round (2026-12-24). *)

module Runtime = Codex_code_mode_runtime
module Spec = Codex_tool_spec

let max_mixed_mode_declaration_bytes = 64_000

let omitted_exec_tools_guidance =
  "Check `ALL_TOOLS` for the signatures and instructions of exec-only \
   tools omitted here."

let deferred_nested_tools_guidance =
  "Some deferred nested tools may be omitted from this description. They \
   are still available on the global `tools` object and listed in \
   `ALL_TOOLS`.\n\
   To find one, filter `ALL_TOOLS` by `name` and `description`.\n\n\
   Tool availability can change between calls."

let tool_search_guidance = Runtime.tool_search_guidance

let legacy_image_helper_description =
  "`image(imageUrlOrItem: string | { image_url: string; detail?: \"auto\" \
   | \"low\" | \"high\" | \"original\" | null } | ImageContent, detail?: \
   \"auto\" | \"low\" | \"high\" | \"original\" | null)`: Appends an image \
   item. `image_url` should be a base64-encoded `data:` URL. To forward \
   an MCP tool image, pass an individual `ImageContent` block from \
   `result.content`, for example `image(result.content[0])`. MCP image \
   blocks may request detail with `_meta: { \"codex/imageDetail\": \
   \"original\" }`. When provided, the second `detail` argument overrides \
   any detail embedded in the first argument."

let unified_image_helper_description =
  "`image(imageUrlOrItem: string | { image_url: string } | \
   ImageContent)`: Appends an image item. `image_url` should be a \
   base64-encoded `data:` URL. To forward an MCP tool image, pass an \
   individual `ImageContent` block from `result.content`, for example \
   `image(result.content[0])`."

let exec_description_intro =
  "Run JavaScript code to orchestrate/compose tool calls\n\
   - Evaluates the provided JavaScript code in a fresh V8 isolate as an \
   async module.\n\
   - All nested tools are available on the global `tools` object, for \
   example `await tools.exec_command(...)`. Tool names are exposed as \
   normalized JavaScript identifiers, for example `await \
   tools.mcp__ologs__get_profile(...)`."

let legacy_nested_tool_types =
  "- Nested tool methods take either a string or an object as their input \
   argument.\n\
   - Nested tools return either an object or a string, based on the \
   description."

let signature_nested_tool_types =
  "- Nested tools take a string or an object. Each tool\226\128\153s \
   signature shows its argument and return types."

let exec_description_body_template =
  "- Runs raw JavaScript -- no Node, no file system, no network access, \
   no console.\n\
   - Accepts raw JavaScript source text, not JSON, quoted strings, or \
   markdown code fences.\n\
   - You may optionally start the tool input with a first-line pragma \
   like `// @exec: {\"yield_time_ms\": 10000, \"max_output_tokens\": \
   1000}`.\n\
   - `yield_time_ms` asks `exec` to yield early if the script is still \
   running. Defaults to {{ default_exec_yield_time_ms }} ms.\n\
   - `max_output_tokens` sets the token budget for direct `exec` results. \
   Defaults to 10000 tokens.\n\
   - When the JS code is fully evaluated, the isolate's lifetime ends \
   and unawaited promises are silently discarded."

let exec_helpers_template =
  "- Global helpers:\n\
   - `exit()`: Immediately ends the current script successfully (like an \
   early return from the top level).\n\
   - `text(value: string | number | boolean | undefined | null)`: \
   Appends a text item. Non-string values are stringified with \
   `JSON.stringify(...)` when possible.\n\
   - {{ image_helper }}\n\
   - `audio(audioUrlOrItem: string | { audio_url: string } | \
   AudioContent)`: Appends an audio item. `audio_url` should be a \
   base64-encoded `data:` URL. To forward an MCP tool audio block, pass \
   an individual `AudioContent` block from `result.content`, for example \
   `audio(result.content[0])`.\n\
   - `generatedImage(result: { image_url: string; output_hint?: string \
   })`: Appends an image-generation result and its optional output hint. \
   HTTP(S) URLs are not supported.\n\
   - `store(key: string, value: any)`: stores a serializable value under \
   a string key for later `exec` calls in the same session.\n\
   - `load(key: string)`: returns the stored value for a string key, or \
   `undefined` if it is missing.\n\
   - `notify(value: string | number | boolean | undefined | null)`: \
   immediately injects an extra `custom_tool_call_output` for the current \
   `exec` call. Values are stringified like `text(...)`.\n\
   - `setTimeout(callback: () => void, delayMs?: number)`: schedules a \
   callback to run later and returns a timeout id. Pending timeouts do \
   not keep `exec` alive by themselves; await an explicit promise if you \
   need to wait for one.\n\
   - `clearTimeout(timeoutId?: number)`: cancels a timeout created by \
   `setTimeout`."

let legacy_all_tools =
  "- `ALL_TOOLS`: metadata for the enabled nested tools as `{ name, \
   description }` entries."

let signature_all_tools =
  "- `ALL_TOOLS`: metadata for the enabled nested tools as `{ name, \
   description, signature }` entries."

let exec_yield_control_guidance =
  "- `yield_control()`: yields the accumulated output to the model \
   immediately while the script keeps running."

let wait_description_template =
  "- Use `wait` only after `exec` returns `Script running with cell ID \
   ...`.\n\
   - `cell_id` identifies the running `exec` cell to resume.\n\
   - `yield_time_ms` controls how long to wait for more output before \
   yielding again. Defaults to 10000 ms.\n\
   - `max_tokens` limits how much new output this wait call returns. \
   Defaults to 10000 tokens.\n\
   - `terminate: true` stops the running cell; false or omitted waits \
   for output.\n\
   - `wait` returns only the new output since the last yield, or the \
   final completion or termination result for that cell.\n\
   - If the cell is still running, `wait` may yield again with the same \
   `cell_id`.\n\
   - If the cell has already finished, `wait` returns the completed \
   result and closes the cell."

let mcp_typescript_preamble =
  "type Role = \"user\" | \"assistant\";\n\
   type MetaObject = Record<string, unknown>;\n\
   type Annotations = {\n\
  \  audience?: Role[];\n\
  \  priority?: number;\n\
  \  lastModified?: string;\n\
   };\n\
   type Icon = {\n\
  \  src: string;\n\
  \  mimeType?: string;\n\
  \  sizes?: string[];\n\
  \  theme?: \"light\" | \"dark\";\n\
   };\n\
   type TextResourceContents = {\n\
  \  uri: string;\n\
  \  mimeType?: string;\n\
  \  _meta?: MetaObject;\n\
  \  text: string;\n\
   };\n\
   type BlobResourceContents = {\n\
  \  uri: string;\n\
  \  mimeType?: string;\n\
  \  _meta?: MetaObject;\n\
  \  blob: string;\n\
   };\n\
   type TextContent = {\n\
  \  type: \"text\";\n\
  \  text: string;\n\
  \  annotations?: Annotations;\n\
  \  _meta?: MetaObject;\n\
   };\n\
   type ImageContent = {\n\
  \  type: \"image\";\n\
  \  data: string;\n\
  \  mimeType: string;\n\
  \  annotations?: Annotations;\n\
  \  _meta?: MetaObject;\n\
   };\n\
   type AudioContent = {\n\
  \  type: \"audio\";\n\
  \  data: string;\n\
  \  mimeType: string;\n\
  \  annotations?: Annotations;\n\
  \  _meta?: MetaObject;\n\
   };\n\
   type ResourceLink = {\n\
  \  icons?: Icon[];\n\
  \  name: string;\n\
  \  title?: string;\n\
  \  uri: string;\n\
  \  description?: string;\n\
  \  mimeType?: string;\n\
  \  annotations?: Annotations;\n\
  \  size?: number;\n\
  \  _meta?: MetaObject;\n\
  \  type: \"resource_link\";\n\
   };\n\
   type EmbeddedResource = {\n\
  \  type: \"resource\";\n\
  \  resource: TextResourceContents | BlobResourceContents;\n\
  \  annotations?: Annotations;\n\
  \  _meta?: MetaObject;\n\
   };\n\
   type ContentBlock =\n\
  \  | TextContent\n\
  \  | ImageContent\n\
  \  | AudioContent\n\
  \  | ResourceLink\n\
  \  | EmbeddedResource;\n\
   type CallToolResult<TStructured = { [key: string]: unknown }> = {\n\
  \  _meta?: MetaObject;\n\
  \  content: ContentBlock[];\n\
  \  isError?: boolean;\n\
  \  structuredContent?: TStructured;\n\
  \  [key: string]: unknown;\n\
   };"

type image_detail_visibility = Visible | Hidden
type deferred_tool_discovery = Catalog | Ranked_search

type tool_namespace_description = { name : string; description : string }

type exec_definition = { key : string; description : string }

type exec_definitions = {
  entries : exec_definition list;
  helper_signatures : string;
}

let empty_exec_definitions = { entries = []; helper_signatures = "" }

(* CodeModeToolMessages override shape (openai_models) *)
type code_mode_tool_messages = {
  exec_description : string option;
  deferred_nested_tools_guidance : string option;
  mcp_typescript_preamble : string option;
}

let replace_all haystack needle replacement =
  let n = String.length haystack and m = String.length needle in
  if m = 0 then haystack
  else
    let buf = Buffer.create n in
    let rec go i =
      if i + m <= n && String.sub haystack i m = needle then begin
        Buffer.add_string buf replacement;
        go (i + m)
      end
      else if i < n then begin
        Buffer.add_char buf haystack.[i];
        go (i + 1)
      end
    in
    go 0;
    Buffer.contents buf

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

(* helper_signature: `signature`: description *)
let helper_signature helper =
  if String.length helper > 0 && helper.[0] = '`' then
    let rec find i =
      if i + 2 <= String.length helper && String.sub helper i 2 = "`:" then
        Some (String.sub helper 1 (i - 1))
      else if i < String.length helper then find (i + 1)
      else None
    in
    find 1
  else None

let build_wait_tool_description () = wait_description_template

let render_tool_heading global_name raw_name =
  if global_name = raw_name then Printf.sprintf "### `%s`" global_name
  else Printf.sprintf "### `%s` (`%s`)" global_name raw_name

let build_exec_tool_description_and_definitions ~enabled_tools
    ~namespace_descriptions ~default_exec_yield_time_ms ~code_mode_only
    ~image_detail_visibility ~deferred_tool_discovery
    ~incremental_exec_enabled ~catalog_format ~composition ~messages =
  let sections = ref [] in
  let push section = sections := !sections @ [ section ] in
  let image_helper =
    match image_detail_visibility with
    | Visible -> legacy_image_helper_description
    | Hidden -> unified_image_helper_description
  in
  let nested_tool_types, all_tools =
    match catalog_format with
    | Runtime.Legacy -> (legacy_nested_tool_types, legacy_all_tools)
    | Runtime.Structured -> (signature_nested_tool_types, signature_all_tools)
  in
  let render template =
    template
    |> fun text ->
    replace_all text "{{ default_exec_yield_time_ms }}"
      (string_of_int default_exec_yield_time_ms)
    |> fun text -> replace_all text "{{ image_helper }}" image_helper
  in
  let definitions = ref empty_exec_definitions in
  let description_override =
    Option.bind messages (fun messages -> messages.exec_description)
  in
  (match description_override with
   | Some template ->
       let description = render template in
       if description <> "" then push description;
       if catalog_format = Runtime.Structured then push all_tools;
       if
         incremental_exec_enabled
         && contains template "{{ image_helper }}"
       then
         definitions :=
           {
             !definitions with
             helper_signatures =
               Option.value (helper_signature image_helper) ~default:"";
           }
   | None ->
       let body = render exec_description_body_template in
       push
         (Printf.sprintf "%s\n%s\n%s" exec_description_intro
            nested_tool_types body);
       let helpers = render exec_helpers_template in
       let helpers =
         Printf.sprintf "%s\n%s\n%s" helpers all_tools
           exec_yield_control_guidance
       in
       if incremental_exec_enabled then
         definitions :=
           {
             !definitions with
             helper_signatures =
               String.split_on_char '\n' helpers
               |> List.filter_map (fun line ->
                      if
                        String.length line >= 2
                        && String.sub line 0 2 = "- "
                      then
                        helper_signature
                          (String.sub line 2 (String.length line - 2))
                      else None)
               |> String.concat "\n";
           };
       push helpers);
  if incremental_exec_enabled && catalog_format = Runtime.Structured then
    definitions :=
      {
        !definitions with
        helper_signatures =
          (if !definitions.helper_signatures = "" then ""
           else !definitions.helper_signatures ^ "\n")
          ^ "ALL_TOOLS:signature";
      };
  let default_guidance =
    match deferred_tool_discovery with
    | Ranked_search when not code_mode_only ->
        deferred_nested_tools_guidance ^ "\n\n" ^ tool_search_guidance
    | Catalog | Ranked_search -> deferred_nested_tools_guidance
  in
  let guidance =
    match
      Option.bind messages (fun messages ->
          messages.deferred_nested_tools_guidance)
    with
    | Some guidance -> guidance
    | None -> default_guidance
  in
  if guidance <> "" then push guidance;
  if (not code_mode_only) && enabled_tools = [] then
    (String.concat "\n\n" !sections, !definitions)
  else
    let preamble =
      match
        Option.bind messages (fun messages ->
            messages.mcp_typescript_preamble)
      with
      | Some preamble -> preamble
      | None -> mcp_typescript_preamble
    in
    let shared_types =
      if preamble = "" then None
      else Some (Printf.sprintf "Shared MCP Types:\n```ts\n%s\n```" preamble)
    in
    let remaining_bytes =
      ref
        (max_mixed_mode_declaration_bytes
        - (String.length omitted_exec_tools_guidance + 2)
        -
        match shared_types with
        | Some types -> String.length types + 2
        | None -> 0)
    in
    let omitted_tools = ref false in
    let nested_tool_sections = ref [] in
    let current_namespace = ref None in
    let seen_namespaces = ref [] in
    List.iter
      (fun (tool : Runtime.tool_definition) ->
        let nested_description =
          Runtime.render_code_mode_sample_for_definition tool composition
        in
        let namespace_description =
          Option.bind tool.tool_name.Spec.namespace (fun namespace ->
              List.assoc_opt namespace namespace_descriptions)
        in
        let next_namespace =
          Option.map
            (fun (entry : tool_namespace_description) -> entry.name)
            namespace_description
        in
        let header = ref None in
        (match namespace_description with
         | Some entry ->
             let text = String.trim entry.description in
             if text <> "" then
               let new_entry =
                 incremental_exec_enabled
                 && not (List.mem entry.name !seen_namespaces)
               in
               if new_entry then
                 seen_namespaces := entry.name :: !seen_namespaces;
               let new_group = next_namespace <> !current_namespace in
               if new_entry || new_group then
                 let description =
                   Printf.sprintf "## %s\n%s" entry.name text
                 in
                 if new_entry then
                   definitions :=
                     {
                       !definitions with
                       entries =
                         !definitions.entries
                         @ [
                             {
                               key =
                                 "Namespace instructions: " ^ entry.name;
                               description;
                             };
                           ];
                     };
                 if new_group then header := Some description
         | None -> ());
        let global_name =
          Runtime.normalize_code_mode_identifier tool.name
        in
        let nested_description = String.trim nested_description in
        let description =
          if nested_description = "" then
            render_tool_heading global_name tool.name
          else
            Printf.sprintf "%s\n%s"
              (render_tool_heading global_name tool.name)
              nested_description
        in
        let fits =
          if code_mode_only then true
          else
            let bytes =
              (match !header with
               | Some text -> String.length text + 2
               | None -> 0)
              + String.length description + 2
            in
            if bytes > !remaining_bytes then begin
              omitted_tools := true;
              false
            end
            else begin
              remaining_bytes := !remaining_bytes - bytes;
              true
            end
        in
        if fits then begin
          current_namespace := next_namespace;
          (match !header with
           | Some header ->
               nested_tool_sections := !nested_tool_sections @ [ header ]
           | None -> ());
          if incremental_exec_enabled then
            definitions :=
              {
                !definitions with
                entries =
                  !definitions.entries
                  @ [
                      {
                        key = "Tool: tools." ^ global_name;
                        description;
                      };
                    ];
              };
          nested_tool_sections := !nested_tool_sections @ [ description ]
        end)
      enabled_tools;
    if !omitted_tools then push omitted_exec_tools_guidance;
    if code_mode_only || !nested_tool_sections <> [] then begin
      (match shared_types with Some types -> push types | None -> ());
      List.iter push !nested_tool_sections
    end;
    (String.concat "\n\n" !sections, !definitions)
