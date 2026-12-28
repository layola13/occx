(* Namespace description prefixes for indirect tool presentation.
   Upstream: codex-rs/tools/src/indirect_namespace_prefixes.rs
   (IndirectNamespacePrefixes, IndirectNamespacePrefixConflict,
   prepend, namespace_name),
   tools/src/functions_namespace_function_prefixes.rs
   (FunctionsNamespaceFunctionPrefixes),
   protocol/src/openai_models.rs IndirectDescriptionPrefixes /
   ToolDescriptionPrefixes (BTreeMap<String,String>),
   protocol/src/tool_name.rs is_default_namespace.
   Code-mode ToolDefinition / ToolNamespaceDescription
   (codex-code-mode) are represented by the local records below
   with the same field names; the JS runtime line owns the
   canonical type.
   ococ reuse: none — opencode has no indirect-presentation
   prefix selectors. *)

module Spec = Codex_tool_spec

type tool_description_prefixes = (string * string) list

type indirect_description_prefixes = {
  namespaces : tool_description_prefixes option;
  builtin_tool_namespaces : tool_description_prefixes option;
  mcp_servers : tool_description_prefixes option;
}

let is_default_namespace (name : Spec.tool_name) =
  match name.namespace with
  | None | Some "" -> true
  | Some ns -> ns = Spec.default_function_namespace

let namespace_name (name : Spec.tool_name) =
  match name.namespace with
  | Some ns when ns <> "" -> ns
  | _ -> Spec.default_function_namespace

(* prepend (indirect_namespace_prefixes.rs) *)
let prepend prefix description =
  if description = "" then prefix else prefix ^ "\n\n" ^ description

let trim = String.trim

(* ---- IndirectNamespacePrefixes ---- *)

type conflict = {
  namespace : string;
  first_source : string;
  second_source : string;
}

let conflict_message c =
  Printf.sprintf
    "Conflicting indirect description prefixes for namespace `%s`: `%s` and \
     `%s`"
    c.namespace c.first_source c.second_source

type indirect_namespace_prefixes_resolved = {
  prefixes : (string * string) list; (* BTreeMap: sorted *)
  builtin_headers : (string * string) list;
}

let sort_map entries =
  List.sort (fun (a, _) (b, _) -> String.compare a b) entries

(* insert_prefix: overlapping selectors must agree after
   trimming, including explicit empty values. *)
let insert_prefix resolved namespace prefix source =
  let prefix = trim prefix in
  match List.assoc_opt namespace resolved with
  | None -> Ok ((namespace, (prefix, source)) :: resolved)
  | Some (existing, _) when existing = prefix -> Ok resolved
  | Some (_, first_source) ->
      Error { namespace; first_source; second_source = source }

(* new: expand configured server names using registered tools'
   final namespaces. [namespaces] is (server, final namespace)
   pairs; [builtin_tools] the registered built-in tool names. *)
let make_indirect (prefixes : indirect_description_prefixes option)
    ~(namespaces : (string * string) list)
    ~(builtin_tools : Spec.tool_name list) =
  let resolved = ref [] in
  let result = ref (Ok ()) in
  let bind f = match !result with Ok () -> result := f () | Error _ -> () in
  (match prefixes with
   | Some { namespaces = Some configured; _ } ->
       List.iter
         (fun (namespace, prefix) ->
           resolved :=
             (namespace, (trim prefix, "namespaces." ^ namespace))
             :: List.remove_assoc namespace !resolved)
         configured
   | _ -> ());
  (match prefixes with
   | Some { mcp_servers = Some servers; _ } when servers <> [] ->
       List.iter
         (fun (server, namespace) ->
           match List.assoc_opt server servers with
           | Some prefix ->
               bind (fun () ->
                   match
                     insert_prefix !resolved namespace prefix
                       ("mcp_servers." ^ server)
                   with
                   | Ok r ->
                       resolved := r;
                       Ok ()
                   | Error e -> Error e)
           | None -> ())
         namespaces
   | _ -> ());
  let builtin_headers = ref [] in
  (match prefixes with
   | Some { builtin_tool_namespaces = Some configured; _ }
     when configured <> [] ->
       let registered =
         List.sort_uniq String.compare (List.map namespace_name builtin_tools)
       in
       List.iter
         (fun (namespace, prefix) ->
           if List.mem namespace registered then
             if List.mem_assoc namespace !resolved then
               bind (fun () ->
                   match
                     insert_prefix !resolved namespace prefix
                       ("builtin_tool_namespaces." ^ namespace)
                   with
                   | Ok r ->
                       resolved := r;
                       Ok ()
                   | Error e -> Error e)
             else if trim prefix <> "" then
               builtin_headers :=
                 (namespace, trim prefix)
                 :: List.remove_assoc namespace !builtin_headers)
         configured
   | _ -> ());
  match !result with
  | Error e -> Error e
  | Ok () ->
      Ok
        {
          prefixes =
            !resolved
            |> List.filter (fun (_, (prefix, _)) -> prefix <> "")
            |> List.map (fun (namespace, (prefix, _)) -> (namespace, prefix))
            |> sort_map;
          builtin_headers = sort_map !builtin_headers;
        }

let indirect_is_empty t = t.prefixes = [] && t.builtin_headers = []

let flat_prefix t tool_name =
  List.assoc_opt (namespace_name tool_name) t.prefixes

let prefix_for t namespace =
  match List.assoc_opt namespace t.prefixes with
  | Some _ as p -> p
  | None -> List.assoc_opt namespace t.builtin_headers

(* codex-code-mode ToolDefinition / ToolNamespaceDescription,
   fields used by the prefix application. *)
type code_mode_tool_definition = {
  mutable tool_name : Spec.tool_name;
  mutable description : string;
}

type code_mode_namespace_description = {
  name : string;
  mutable description : string;
}

(* apply_code_mode: ALL_TOOLS is flat, each entry carries its
   namespace's guidance. Shared instructions still count as a
   nonempty description for prefix spacing. *)
let apply_code_mode t tools ~namespace_instructions =
  if t.prefixes <> [] then
    List.iter
      (fun tool ->
        match flat_prefix t tool.tool_name with
        | None -> ()
        | Some prefix ->
            if
              tool.description = ""
              &&
              match tool.tool_name.namespace with
              | Some ns -> List.mem_assoc ns namespace_instructions
              | None -> false
            then tool.description <- prefix ^ "\n\n"
            else tool.description <- prepend prefix tool.description)
      tools

let apply_code_mode_description t tool_name description =
  match flat_prefix t tool_name with
  | Some prefix -> prepend prefix description
  | None -> description

(* apply_exec_prompt: guidance once per namespace embedded in
   the Code Mode prompt; a default-namespace prefix pulls plain
   tools into the explicit "functions" group (temporary prompt
   definitions only). Returns updated namespace descriptions. *)
let apply_exec_prompt t tools namespaces =
  if indirect_is_empty t then namespaces
  else begin
    let rendered =
      List.sort_uniq String.compare
        (List.map (fun tool -> namespace_name tool.tool_name) tools)
    in
    let namespaces = ref namespaces in
    let has_default_prefix = ref false in
    List.iter
      (fun name ->
        match prefix_for t name with
        | None -> ()
        | Some prefix ->
            let entry =
              match List.assoc_opt name !namespaces with
              | Some entry -> entry
              | None ->
                  let entry = { name; description = "" } in
                  namespaces := (name, entry) :: !namespaces;
                  entry
            in
            entry.description <- prepend prefix entry.description;
            if name = Spec.default_function_namespace then
              has_default_prefix := true)
      rendered;
    if !has_default_prefix then
      List.iter
        (fun tool ->
          match tool.tool_name.namespace with
          | None | Some "" ->
              tool.tool_name <-
                {
                  tool.tool_name with
                  namespace = Some Spec.default_function_namespace;
                }
          | Some _ -> ())
        tools;
    sort_map !namespaces
  end

(* apply_search: after search ranking and namespace coalescing,
   only namespace specs carry the prefix. *)
let apply_search t (tools : Spec.loadable_tool_spec list) =
  if indirect_is_empty t then tools
  else
    List.map
      (function
        | Spec.Loadable_namespace ns -> (
            match prefix_for t ns.name with
            | Some prefix ->
                Spec.Loadable_namespace
                  { ns with description = prepend prefix ns.description }
            | None -> Spec.Loadable_namespace ns)
        | Spec.Loadable_function _ as spec -> spec)
      tools

(* ---- FunctionsNamespaceFunctionPrefixes ---- *)

type functions_namespace_function_prefixes = (string * string) list

let make_functions_namespace (prefixes : tool_description_prefixes option)
    ~(available_tools : Spec.tool_name list) :
    functions_namespace_function_prefixes =
  match prefixes with
  | None | Some [] -> []
  | Some prefixes ->
      let normalized = ref [] in
      List.iter
        (fun tool ->
          if
            is_default_namespace tool
            && not (List.mem_assoc tool.name !normalized)
          then
            match List.assoc_opt tool.name prefixes with
            | Some prefix when trim prefix <> "" ->
                normalized := (tool.name, trim prefix) :: !normalized
            | _ -> ())
        available_tools;
      sort_map !normalized

(* prepare: owned replacement only for a configured function;
   unaffected tools keep their original specs (None here). *)
let prepare_functions_namespace t name spec =
  if (not (is_default_namespace name)) || not (List.mem_assoc name.name t)
  then None
  else
    let prepend_for tool_name description =
      match List.assoc_opt tool_name t with
      | Some prefix -> prepend prefix description
      | None -> description
    in
    match spec with
    | Spec.Function tool ->
        Some
          (Spec.Function
             { tool with description = prepend_for tool.name tool.description })
    | Spec.Freeform tool ->
        Some
          (Spec.Freeform
             { tool with description = prepend_for tool.name tool.description })
    | Spec.Namespace ns when ns.name = "functions" ->
        let tools =
          List.map
            (function
              | Spec.Namespace_function tool ->
                  Spec.Namespace_function
                    {
                      tool with
                      description = prepend_for tool.name tool.description;
                    }
              | Spec.Namespace_custom tool ->
                  Spec.Namespace_custom
                    {
                      tool with
                      description = prepend_for tool.name tool.description;
                    })
            ns.tools
        in
        Some (Spec.Namespace { ns with tools })
    | Spec.Namespace _ | Spec.Tool_search _ | Spec.Web_search _ -> None
