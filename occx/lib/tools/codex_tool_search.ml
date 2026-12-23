(* tool_search: deferred-tool discovery over BM25.
   Upstream: codex-rs/tools/src/tool_search.rs (ToolSearchEntry,
   ToolSearchInfo, deferred_namespace, default_tool_search_text),
   codex-rs/tools/src/tool_discovery.rs (constants),
   codex-rs/core/src/tools/handlers/tool_search.rs (handler:
   query/limit validation, BM25 index via the `bm25` crate with
   Language::English embedder, coalesced loadable results).
   ococ reuse: none applicable — ococ has no deferred-tool BM25
   index (tool_namespace.ml is opencode namespace routing); the
   ranking core is new-written. Deviation: the bm25 crate stems
   and drops English stop words; this module tokenizes, drops a
   stop-word set and applies a light suffix stem, so exact score
   parity with the crate is not claimed (ranking order on
   tool-metadata text is the contract exercised by the selftest). *)

module Json = Codex_json
module Spec = Codex_tool_spec

let tool_search_tool_name = "tool_search"
let tool_search_default_limit = 8

(* ---- search text (tools/src/tool_search.rs) ---- *)

let push_search_part parts part =
  let part =
    let n = String.length part in
    let rec lo i =
      if i < n && (part.[i] = ' ' || part.[i] = '\t' || part.[i] = '\n')
      then lo (i + 1)
      else i
    in
    let rec hi i =
      if i > 0 && (part.[i - 1] = ' ' || part.[i - 1] = '\t' || part.[i - 1] = '\n')
      then hi (i - 1)
      else i
    in
    let a = lo 0 and b = hi n in
    if b <= a then "" else String.sub part a (b - a)
  in
  if part <> "" then parts := part :: !parts

let rec append_schema_search_text (schema : Spec.json_schema) parts =
  (match schema.Spec.description with
   | Some description -> push_search_part parts description
   | None -> ());
  (match schema.Spec.properties with
   | Some properties ->
       List.iter
         (fun (name, sub) ->
           push_search_part parts name;
           append_schema_search_text sub parts)
         properties
   | None -> ());
  (match schema.Spec.items with
   | Some items -> append_schema_search_text items parts
   | None -> ());
  match schema.Spec.any_of with
  | Some variants ->
      List.iter (fun v -> append_schema_search_text v parts) variants
  | None -> ()

let append_function_search_text (tool : Spec.responses_api_tool) parts =
  push_search_part parts tool.Spec.name;
  push_search_part parts
    (String.map (fun c -> if c = '_' then ' ' else c) tool.Spec.name);
  push_search_part parts tool.Spec.description;
  append_schema_search_text tool.Spec.parameters parts

let default_tool_search_text (spec : Spec.tool_spec) =
  let parts = ref [] in
  (match spec with
   | Spec.Function tool -> append_function_search_text tool parts
   | Spec.Namespace namespace ->
       push_search_part parts namespace.Spec.name;
       push_search_part parts namespace.Spec.description;
       List.iter
         (function
           | Spec.Namespace_function tool ->
               append_function_search_text tool parts
           | Spec.Namespace_custom tool ->
               push_search_part parts tool.Spec.name;
               push_search_part parts tool.Spec.description;
               push_search_part parts tool.Spec.format.Spec.syntax)
         namespace.Spec.tools
   | Spec.Tool_search { description; _ } -> push_search_part parts description
   | Spec.Web_search _ -> push_search_part parts "web search"
   | Spec.Freeform tool ->
       push_search_part parts tool.Spec.name;
       push_search_part parts tool.Spec.description;
       push_search_part parts tool.Spec.format.Spec.syntax);
  String.concat " " (List.rev !parts)

(* deferred_namespace: mark every tool defer_loading, drop output
   schemas, fill an empty namespace description. *)
let deferred_namespace (namespace : Spec.responses_api_namespace) =
  let description =
    if String.trim namespace.Spec.description = "" then
      Spec.default_namespace_description namespace.Spec.name
    else namespace.Spec.description
  in
  let tools =
    List.map
      (function
        | Spec.Namespace_function tool ->
            Spec.Namespace_function
              { tool with Spec.defer_loading = Some true; output_schema = None }
        | Spec.Namespace_custom tool ->
            Spec.Namespace_custom
              { tool with Spec.defer_loading = Some true })
      namespace.Spec.tools
  in
  { namespace with Spec.description; tools }

let normalize_search_spec (spec : Spec.tool_spec) :
    Spec.loadable_tool_spec option =
  match spec with
  | Spec.Function tool ->
      Some
        (Spec.Loadable_namespace
           (deferred_namespace
              {
                Spec.name = Spec.default_function_namespace;
                description =
                  Spec.default_namespace_description
                    Spec.default_function_namespace;
                tools = [ Spec.Namespace_function tool ];
              }))
  | Spec.Freeform tool ->
      Some
        (Spec.Loadable_namespace
           (deferred_namespace
              {
                Spec.name = Spec.default_function_namespace;
                description =
                  Spec.default_namespace_description
                    Spec.default_function_namespace;
                tools = [ Spec.Namespace_custom tool ];
              }))
  | Spec.Namespace namespace ->
      Some (Spec.Loadable_namespace (deferred_namespace namespace))
  | Spec.Tool_search _ | Spec.Web_search _ -> None

type search_entry = {
  search_text : string;
  spec : Spec.tool_spec;
  source_name : string option;
  source_description : string option;
}

let entry_of_spec ?source_name ?source_description spec =
  match normalize_search_spec spec with
  | None -> None
  | Some _ ->
      Some
        {
          search_text = default_tool_search_text spec;
          spec;
          source_name;
          source_description;
        }

let entry_tool_names entry =
  match entry.spec with
  | Spec.Function tool ->
      [ Spec.namespaced Spec.default_function_namespace tool.Spec.name ]
  | Spec.Freeform tool ->
      [ Spec.namespaced Spec.default_function_namespace tool.Spec.name ]
  | Spec.Namespace namespace ->
      List.map
        (function
          | Spec.Namespace_function tool ->
              Spec.namespaced namespace.Spec.name tool.Spec.name
          | Spec.Namespace_custom tool ->
              Spec.namespaced namespace.Spec.name tool.Spec.name)
        namespace.Spec.tools
  | Spec.Tool_search _ | Spec.Web_search _ -> []

let entry_to_loadable_spec entry =
  match normalize_search_spec entry.spec with
  | Some spec -> spec
  | None -> invalid_arg "search entries contain only loadable tools"

(* ---- BM25 index (handlers/tool_search.rs ToolSearchIndex) ---- *)

let stop_words =
  [
    "a"; "an"; "the"; "and"; "or"; "of"; "to"; "in"; "for"; "on"; "with";
    "is"; "are"; "be"; "this"; "that"; "it"; "as"; "at"; "by"; "from";
    "you"; "your"; "use"; "using"; "when"; "if"; "not"; "no"; "do"; "does";
  ]

let stem word =
  let n = String.length word in
  let strip suffix =
    let m = String.length suffix in
    if n > m + 2 && String.sub word (n - m) m = suffix then
      Some (String.sub word 0 (n - m))
    else None
  in
  match strip "ing" with
  | Some w -> w
  | None -> (
      match strip "ed" with
      | Some w -> w
      | None -> (
          match strip "es" with
          | Some w -> w
          | None -> (
              match strip "s" with Some w -> w | None -> word)))

let tokenize text =
  let buf = Buffer.create 16 in
  let tokens = ref [] in
  let flush () =
    if Buffer.length buf > 0 then begin
      let word = Buffer.contents buf in
      Buffer.clear buf;
      if not (List.mem word stop_words) then tokens := stem word :: !tokens
    end
  in
  String.iter
    (fun c ->
      let c = Char.lowercase_ascii c in
      if (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') then
        Buffer.add_char buf c
      else flush ())
    text;
  flush ();
  List.rev !tokens

type index = {
  entries : search_entry array;
  doc_tokens : string list array;
  avg_doc_len : float;
  doc_freq : (string, int) Hashtbl.t;
}

let build_index entries =
  let entries = Array.of_list entries in
  let doc_tokens =
    Array.map (fun e -> tokenize e.search_text) entries
  in
  let total_len =
    Array.fold_left (fun acc toks -> acc + List.length toks) 0 doc_tokens
  in
  let avg_doc_len =
    if Array.length entries = 0 then 0.
    else float_of_int total_len /. float_of_int (Array.length entries)
  in
  let doc_freq = Hashtbl.create 256 in
  Array.iter
    (fun toks ->
      let seen = Hashtbl.create 32 in
      List.iter
        (fun tok ->
          if not (Hashtbl.mem seen tok) then begin
            Hashtbl.add seen tok ();
            let n =
              match Hashtbl.find_opt doc_freq tok with
              | Some n -> n
              | None -> 0
            in
            Hashtbl.replace doc_freq tok (n + 1)
          end)
        toks)
    doc_tokens;
  { entries; doc_tokens; avg_doc_len; doc_freq }

(* BM25 with the crate defaults k1=1.2, b=0.75. *)
let bm25_k1 = 1.2
let bm25_b = 0.75

let score index query_tokens doc_id =
  let toks = index.doc_tokens.(doc_id) in
  let doc_len = float_of_int (List.length toks) in
  let n_docs = float_of_int (Array.length index.entries) in
  List.fold_left
    (fun acc q ->
      let tf =
        float_of_int
          (List.fold_left (fun a t -> if t = q then a + 1 else a) 0 toks)
      in
      if tf = 0. then acc
      else
        let df =
          float_of_int
            (match Hashtbl.find_opt index.doc_freq q with
             | Some n -> n
             | None -> 0)
        in
        let idf = log (1. +. ((n_docs -. df +. 0.5) /. (df +. 0.5))) in
        let norm =
          tf *. (bm25_k1 +. 1.)
          /. (tf
             +. (bm25_k1
                *. (1. -. bm25_b
                   +. (bm25_b *. doc_len /. index.avg_doc_len))))
        in
        acc +. (idf *. norm))
    0. query_tokens

(* Ranked matching entries, best first; ties keep corpus order
   (the bm25 crate's matches() is score-descending). *)
let search_entries index query =
  let query_tokens = tokenize query in
  if query_tokens = [] || Array.length index.entries = 0 then []
  else
    let scored =
      Array.to_list index.entries
      |> List.mapi (fun i entry -> (score index query_tokens i, i, entry))
      |> List.filter (fun (s, _, _) -> s > 0.)
    in
    List.sort
      (fun (s1, i1, _) (s2, i2, _) ->
        if s1 <> s2 then compare s2 s1 else compare i1 i2)
      scored
    |> List.map (fun (_, _, entry) -> entry)

type tool_search_args = { query : string; limit : int option }

let parse_tool_search_args arguments =
  match Json.of_string arguments with
  | Error err ->
      Error (Printf.sprintf "failed to parse function arguments: %s" err)
  | Ok json -> (
      match Json.member "query" json with
      | Some (Json.String query) ->
          Ok
            {
              query;
              limit =
                (match Json.member "limit" json with
                 | Some v -> Json.to_int_opt v
                 | None -> None);
            }
      | _ -> Error "failed to parse function arguments: missing field `query`")

(* Handler validation + selection (handlers/tool_search.rs
   handle_call/search): empty query and zero limit are
   RespondToModel errors with upstream wording; [select] may
   reject entries without consuming the limit. *)
let run_tool_search ?(select = fun entry -> Some (entry_to_loadable_spec entry))
    index args =
  let query = String.trim args.query in
  if query = "" then Error "query must not be empty"
  else
    let limit =
      match args.limit with Some l -> l | None -> tool_search_default_limit
    in
    if limit = 0 then Error "limit must be greater than zero"
    else
      let rec take n acc = function
        | [] -> List.rev acc
        | _ when n <= 0 -> List.rev acc
        | entry :: rest -> (
            match select entry with
            | Some spec -> take (n - 1) (spec :: acc) rest
            | None -> take n acc rest)
      in
      Ok
        (Spec.coalesce_loadable_tool_specs
           (take limit [] (search_entries index query)))
