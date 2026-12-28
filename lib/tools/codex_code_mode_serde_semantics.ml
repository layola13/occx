(* Completeness deepening round 23 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export/derive layers are closed, so this round
   opens the next sibling-attribute layer -- every
   #[serde(...)] attribute, the wire-format surface
   (rename/tag/skip/default/flatten) each owning-crate
   type, variant and field declares.  Masked census
   over the 18 owning crates (upstream 52baeae;
   string/comment/char-literal masked) finds 467
   serde attributes (68 source files; 567 key slots
   over 16 distinct keys -- default 172, rename_all
   147, skip_serializing_if 133, rename 41,
   deny_unknown_fields 20, tag 12, untagged 9;
   owners 180 container / 274 field / 13 variant;
   one multiline attribute, one inline tuple-field
   attribute in ByteChunk, the rest single-line at
   line start after indent; 371 headers absent
   verbatim from prior body text, 96 already present
   in production bodies and re-bodied here so the
   layer denominator closes).  This module bodies
   the code-mode x4 (only protocol and runtime carry any) share (18 occurrences) semantic 1:1:
   each attribute is a real binding returning its
   source, header verbatim (whitespace outside string
   literals collapsed), ordered serde keys, owner
   kind and owner declaration line verbatim
   (whitespace collapsed).  Host effects stay with
   the caller via [run]'s check callback.  ococ
   overlap: ococ has no serde-attribute surface;
   registered only, no replacement.  cfg/allow/
   expect/error/instrument attributes and private
   [use] imports are later layers, not claimed. *)

type serde_attr = {
  source : string; header : string;
  keys : string list; owner_kind : string;
  owner : string; }
let bodied_occurrences = 18
let run ~check attr = check attr
let count_kind kind attrs =
  List.length (List.filter (fun a -> a.owner_kind = kind) attrs)
let has_key key attr = List.mem key attr.keys
let count_key key attrs =
  List.length (List.filter (has_key key) attrs)
let total_keys_of attrs =
  List.fold_left (fun acc a -> acc + List.length a.keys) 0 attrs
let owner_name attr =
  let o = attr.owner in
  let rec find kw i =
    let k = String.length kw in
    if i + k > String.length o then None
    else if String.sub o i k = kw then Some (i + k)
    else find kw (i + 1)
  in
  let ident_from start =
    let rec stop i =
      if i >= String.length o then i
      else
        match o.[i] with
        | ' ' | '<' | '(' | '{' | ';' | ':' | ',' -> i
        | _ -> stop (i + 1)
    in
    String.sub o start (stop start - start)
  in
  if attr.owner_kind = "container" then
    match find "struct " 0 with
    | Some i -> ident_from i
    | None ->
      (match find "enum " 0 with
       | Some i -> ident_from i | None -> ident_from 0)
  else if String.length o > 4 && String.sub o 0 4 = "pub " then
    let rest = String.sub o 4 (String.length o - 4) in
    if String.length rest > 2 && String.sub rest 0 2 = "r#" then
      ident_from 6
    else ident_from 4
  else ident_from 0
let find_owner name attrs =
  List.filter (fun a -> owner_name a = name) attrs

module CodeModeProtocolSrcDescription = struct
  let serde_code_mode_tool_kind () : serde_attr =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[serde(rename_all = \"snake_case\")]";
      keys = ["rename_all"]; owner_kind = "container";
      owner = "pub enum CodeModeToolKind {" }
  let serde_signature () : serde_attr =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub signature: Option<String>," }
  let serde_input_schema_max_bytes () : serde_attr =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[serde(skip)]";
      keys = ["skip"]; owner_kind = "field";
      owner = "pub input_schema_max_bytes: Option<usize>," }
  let serde_code_mode_exec_pragma () : serde_attr =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[serde(deny_unknown_fields)]";
      keys = ["deny_unknown_fields"]; owner_kind = "container";
      owner = "struct CodeModeExecPragma {" }
  let serde_yield_time_ms () : serde_attr =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "yield_time_ms: Option<u64>," }
  let serde_max_output_tokens () : serde_attr =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[serde(default)]";
      keys = ["default"]; owner_kind = "field";
      owner = "max_output_tokens: Option<usize>," }
  let serde_signature_2 () : serde_attr =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "pub signature: Option<String>," }
  let serde_namespace_instructions () : serde_attr =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[serde(skip)]";
      keys = ["skip"]; owner_kind = "field";
      owner = "pub namespace_instructions: Option<Arc<str>>," }
  let all = [
    serde_code_mode_tool_kind (); serde_signature ();
    serde_input_schema_max_bytes (); serde_code_mode_exec_pragma ();
    serde_yield_time_ms (); serde_max_output_tokens ();
    serde_signature_2 (); serde_namespace_instructions ();
  ]
end

module CodeModeProtocolSrcResponse = struct
  let serde_function_call_output_content_item () : serde_attr =
    { source = "code-mode-protocol/src/response.rs";
      header = "#[serde(tag = \"type\", rename_all = \"snake_case\")]";
      keys = ["tag"; "rename_all"]; owner_kind = "container";
      owner = "pub enum FunctionCallOutputContentItem {" }
  let serde_detail () : serde_attr =
    { source = "code-mode-protocol/src/response.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "detail: Option<ImageDetail>," }
  let all = [
    serde_function_call_output_content_item (); serde_detail ();
  ]
end

module CodeModeProtocolSrcRuntime = struct
  let serde_namespace_instructions () : serde_attr =
    { source = "code-mode-protocol/src/runtime.rs";
      header = "#[serde(default, skip_serializing_if = \"HashMap::is_empty\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub namespace_instructions: HashMap<String, String>," }
  let serde_max_output_tokens () : serde_attr =
    { source = "code-mode-protocol/src/runtime.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub max_output_tokens: Option<usize>," }
  let serde_max_output_tokens_2 () : serde_attr =
    { source = "code-mode-protocol/src/runtime.rs";
      header = "#[serde(default, skip_serializing_if = \"Option::is_none\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "pub max_output_tokens: Option<usize>," }
  let serde_code_mode_host_duration () : serde_attr =
    { source = "code-mode-protocol/src/runtime.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "code_mode_host_duration: Option<Duration>," }
  let serde_code_mode_host_duration_2 () : serde_attr =
    { source = "code-mode-protocol/src/runtime.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "code_mode_host_duration: Option<Duration>," }
  let serde_result_buffered_for () : serde_attr =
    { source = "code-mode-protocol/src/runtime.rs";
      header = "#[serde(default, skip_serializing_if = \"Duration::is_zero\")]";
      keys = ["default"; "skip_serializing_if"]; owner_kind = "field";
      owner = "result_buffered_for: Duration," }
  let serde_code_mode_host_duration_3 () : serde_attr =
    { source = "code-mode-protocol/src/runtime.rs";
      header = "#[serde(skip_serializing_if = \"Option::is_none\")]";
      keys = ["skip_serializing_if"]; owner_kind = "field";
      owner = "code_mode_host_duration: Option<Duration>," }
  let all = [
    serde_namespace_instructions (); serde_max_output_tokens ();
    serde_max_output_tokens_2 (); serde_code_mode_host_duration ();
    serde_code_mode_host_duration_2 (); serde_result_buffered_for ();
    serde_code_mode_host_duration_3 ();
  ]
end

module CodeModeRuntimeSrcRuntimeMcpResult = struct
  let serde_tuple_field () : serde_attr =
    { source = "code-mode-runtime/src/runtime/mcp_result.rs";
      header = "#[serde(borrow)]";
      keys = ["borrow"]; owner_kind = "field";
      owner = "Vec<(String, &'a RawValue)>," }
  let all = [
    serde_tuple_field ();
  ]
end

let all_attrs =
  CodeModeProtocolSrcDescription.all @ CodeModeProtocolSrcResponse.all @ CodeModeProtocolSrcRuntime.all @ CodeModeRuntimeSrcRuntimeMcpResult.all
let total_keys = total_keys_of all_attrs
