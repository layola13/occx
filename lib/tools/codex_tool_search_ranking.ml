(* BM25/tool_search ranking precision, round 5 (tools side).
   Upstream: core/src/tools/handlers/tool_search.rs (handler
   cache, lazy index, search/search_code_mode selection
   order), handlers/tool_search_spec.rs (source listing
   rendering + 512KiB budget), core/src/mcp_tool_exposure/
   budget.rs (agent-plugin search budget), tools/src/
   responses_api.rs (coalesce, agent-plugin size gate),
   bm25 crate 2.3.2 usage (EmbedderBuilder::
   with_fit_to_corpus(Language::English), Scorer::matches).
   Tokenizer/stemmer/stop-words live in codex_tool_search.ml
   and sparse-vector arithmetic in codex_bm25_scoring.ml;
   this module transcribes the ranking/selection semantics
   around them: tie-breaking, limit placement, cache
   identity, budget charging, and spec description bytes.
   ococ reuse: none applicable (ococ has no BM25 tool
   search); existing occx modules reused as noted. *)

module Json = Codex_json
module Search = Codex_tool_search
module Bm25 = Codex_bm25_scoring
module Spec = Codex_tool_spec

let tool_search_tool_name = "tool_search"
let tool_search_default_limit = 8
let max_source_description_bytes = 512 * 1024
let max_agent_plugin_mcp_spec_bytes = 8_000
let max_agent_plugin_mcp_total_bytes = 64_000
let max_serialized_mcp_tool_bytes = 8_000

(* ---- argument validation (handle_call) ---- *)

(* Payload shape: ToolSearch payload directly, or Function
   payload only when nested in code mode; anything else is
   Fatal. Query is trimmed before the emptiness check and
   the trimmed query is what gets embedded. Limit defaults
   to 8; 0 is RespondToModel, not clamped. *)
type search_payload = Payload_tool_search | Payload_function | Payload_other

type search_args_outcome =
  | Args_ok of { query : string; limit : int }
  | Args_respond_to_model of string
  | Args_fatal of string

let trim_ascii text =
  let len = String.length text in
  let start = ref 0 in
  while
    !start < len
    && (match text.[!start] with ' ' | '\t' | '\n' | '\r' -> true | _ -> false)
  do
    incr start
  done;
  let stop = ref len in
  while
    !stop > !start
    && (match text.[!stop - 1] with ' ' | '\t' | '\n' | '\r' -> true | _ -> false)
  do
    decr stop
  done;
  String.sub text !start (!stop - !start)

let validate_search_args ~payload ~nested ~query ~limit =
  match payload with
  | Payload_other -> Args_fatal "tool_search handler received unsupported payload"
  | Payload_function when not nested ->
      Args_fatal "tool_search handler received unsupported payload"
  | Payload_tool_search | Payload_function ->
      let query = trim_ascii query in
      if query = "" then Args_respond_to_model "query must not be empty"
      else
        let limit = match limit with Some limit -> limit | None -> tool_search_default_limit in
        if limit = 0 then
          Args_respond_to_model "limit must be greater than zero"
        else Args_ok { query; limit }

(* ---- ranking core ---- *)

(* Scorer::matches returns every document sharing a query
   token index (no positive-score filter in the crate,
   despite its doc comment) in descending score order; the
   handler applies NO limit at this stage.  Limit is
   applied after selection filtering, so a rejected top
   match does not consume a result slot.  Upstream tie
   order is HashSet-iteration nondeterministic (relevant
   ids are collected into a HashSet before the stable
   sort); corpus order is kept here as the deterministic
   representative. *)
let rank_corpus corpus query =
  let corpus_tokens = List.map Search.tokenize corpus in
  let embedder = Bm25.fit corpus_tokens in
  Bm25.matches embedder corpus_tokens (Search.tokenize query) ~limit:None

(* Query embedding keeps duplicate terms (one entry per
   occurrence, and score_ sums per occurrence), so a
   repeated query term weighs repeatedly.  [query_terms]
   is the distinct-term view for callers that need the
   vocabulary only.  A query whose tokens are all stop
   words, or whose terms are absent from the corpus,
   matches nothing -- there is no fallback substring
   search. *)
let query_terms query =
  List.fold_left
    (fun acc tok -> if List.mem tok acc then acc else acc @ [ tok ])
    [] (Search.tokenize query)

(* IDF sign: the crate counts corpus OCCURRENCES, not
   document frequency, so a term repeated enough times
   crosses zero: idf = ln(1 + (N-occ+.5)/(occ+.5)) is
   negative once occ > N + 0.5, and matches() still returns
   those documents.  [idf_positive] is the exact sign
   predicate for a given occurrence count. *)
let idf_positive ~doc_count ~occurrences =
  Bm25.idf
    {
      Bm25.doc_count;
      avg_doc_len = 1.;
      token_frequencies =
        [ (Search.token_index "term", occurrences) ];
    }
    "term"
  > 0.

let idf_always_positive = idf_positive

(* Empty corpus short-circuits before index construction:
   no embedder is built and matches is empty. *)
let search_entries_ranked corpus query =
  if corpus = [] then [] else rank_corpus corpus query

(* Selection pipeline: ranked entries -> select filter ->
   take(limit) -> coalesce namespaces. Coalescing happens
   after limiting, so two entries of one namespace both
   count against the limit even though they render as one
   namespace spec. *)
let select_ranked ranked ~limit select =
  let rec go acc remaining = function
    | [] -> List.rev acc
    | _ when remaining <= 0 -> List.rev acc
    | entry :: rest -> (
        match select entry with
        | Some spec -> go (spec :: acc) (remaining - 1) rest
        | None -> go acc remaining rest)
  in
  go [] limit ranked

(* ---- handler cache identity ---- *)

(* Sources are the deferred registry entries in order.
   Immutable (cached-runtime) sources compare by pointer
   identity; dynamic sources compare by value (search text +
   normalized spec + source info). A kind change at the same
   position never matches. Source-listing mode is part of
   the cache key. The cache is re-checked after building:
   a racing builder's handler wins and the loser's is
   dropped. *)
type search_source =
  | Source_immutable of int (* runtime identity *)
  | Source_dynamic of string (* value fingerprint *)

let sources_match cached current =
  List.length cached = List.length current
  && List.for_all2
       (fun a b ->
         match (a, b) with
         | Source_immutable x, Source_immutable y -> x = y
         | Source_dynamic x, Source_dynamic y -> x = y
         | _ -> false)
       cached current

type source_listing = Listing_include | Listing_omit

let cache_hit ~cached_listing ~cached_sources ~listing ~sources =
  cached_listing = listing && sources_match cached_sources sources

(* Index construction is lazy: planning a handler does not
   build the BM25 index. First search spawns a blocking
   worker that publishes through a watch channel; concurrent
   searches wait on the same receiver. Worker failure is
   Fatal with these wordings. *)
let index_task_failed_error detail =
  Printf.sprintf "tool search index task failed: %s" detail

let index_task_no_index_error = "tool search index task returned no index"

type index_state = Index_not_started | Index_building | Index_ready | Index_failed of string

let index_search_outcome = function
  | Index_ready -> Ok ()
  | Index_failed detail -> Error (index_task_failed_error detail)
  | Index_not_started | Index_building -> Error index_task_no_index_error

(* ---- model-only gate ---- *)

(* In code-mode-only sessions top-level search may be kept
   for model-only tools: when the registered tool_search is
   hidden by code-mode-only AND a ToolSearch spec is still
   model-visible, an entry is selectable only if ALL its
   tool names are registered DeferredModelOnly. An entry
   with an unregistered name is rejected. *)
type exposure = Exposure_deferred | Exposure_deferred_model_only | Exposure_other

let model_only_active ~hidden_by_code_mode_only ~tool_search_model_visible =
  hidden_by_code_mode_only && tool_search_model_visible

let model_only_allows ~active entry_exposures =
  if not active then true
  else
    List.for_all
      (function Some Exposure_deferred_model_only -> true | _ -> false)
      entry_exposures

(* ---- agent-plugin search budget (budget.rs) ---- *)

(* Budget state: bytes charged so far plus namespaces whose
   header has been supplied. Charging rules:
   - plugin entry = first tool name's registered runtime has
     agent_plugin_spec_bytes; dynamic/non-plugin entries are
     never charged but DO supply namespace headers.
   - if bytes already equals the 64_000 cap, plugin entries
     are rejected before materializing the spec.
   - first entry for a namespace: indirect prefixes are
     applied to the spec, then plugin entries charge the
     full serialized spec bytes; the namespace is recorded
     only on success (a rejected charge leaves it unrecorded,
     so a later smaller entry can still supply the header).
   - subsequent entries in a recorded namespace charge only
     serialized first-tool bytes + 1 (the coalescing comma);
     an entry with no tools is rejected (tools.first()).
   - charge succeeds iff bytes <= cap - charged. *)
type search_budget = {
  mutable charged_bytes : int;
  mutable namespaces : string list;
}

let create_search_budget () = { charged_bytes = 0; namespaces = [] }

let budget_charge budget bytes =
  if bytes > max_agent_plugin_mcp_total_bytes - budget.charged_bytes then false
  else begin
    budget.charged_bytes <- budget.charged_bytes + bytes;
    true
  end

type budget_entry = {
  namespace_name : string option; (* None = function spec, always selected *)
  is_plugin : bool;
  serialized_spec_bytes : int; (* after prefix application *)
  serialized_first_tool_bytes : int option;
}

let budget_select budget entry =
  if entry.is_plugin && budget.charged_bytes = max_agent_plugin_mcp_total_bytes
  then false
  else
    match entry.namespace_name with
    | None -> true
    | Some namespace ->
        if List.mem namespace budget.namespaces then
          if not entry.is_plugin then true
          else
            match entry.serialized_first_tool_bytes with
            | None -> false
            | Some bytes -> budget_charge budget (bytes + 1)
        else if entry.is_plugin
                && not (budget_charge budget entry.serialized_spec_bytes)
        then false
        else begin
          budget.namespaces <- budget.namespaces @ [ namespace ];
          true
        end

(* Exposure-side companion (mcp_tool_exposure.rs): a plugin
   spec over 8_000 bytes is Hidden outright; otherwise it is
   admitted while it fits the remaining 64_000 total. *)
type plugin_exposure = Plugin_hidden | Plugin_admitted | Plugin_deferred_over_budget

let plugin_exposure ~spec_bytes ~already_charged =
  if spec_bytes > max_agent_plugin_mcp_spec_bytes then Plugin_hidden
  else if spec_bytes <= max_agent_plugin_mcp_total_bytes - already_charged then
    Plugin_admitted
  else Plugin_deferred_over_budget

(* Agent-plugin declaration gate (responses_api.rs): a
   serialized declaration over 8_000 bytes has its
   parameters replaced by an open object schema, unless the
   input schema carries encrypted arguments, which is an
   error with this wording. Exactly 8_000 passes. *)
let encrypted_plugin_size_error =
  "encrypted MCP tool parameters exceed the plugin tool size limit"

type plugin_declaration_outcome =
  | Declaration_kept
  | Declaration_parameters_replaced
  | Declaration_error of string

let plugin_declaration_outcome ~serialized_bytes ~has_encrypted_arguments =
  if serialized_bytes <= max_serialized_mcp_tool_bytes then Declaration_kept
  else if has_encrypted_arguments then
    Declaration_error encrypted_plugin_size_error
  else Declaration_parameters_replaced

(* ---- code-mode nested search ---- *)

(* search_code_mode expands each ranked entry into its tool
   names in order; every name is policy-checked against the
   step's code-mode catalog BEFORE limiting, and the limit
   counts individual tools, not entries. A candidate is
   skipped (not fatal) when: its normalized code-mode name
   is absent from the catalog, the catalog name's identity
   differs from the candidate, the tool is unregistered, or
   no prepared definition matches. Namespace guidance is
   appended to the description only for namespace specs
   with non-blank description, then indirect prefixes apply. *)
type code_mode_candidate = {
  candidate_name : string;
  catalog_name_matches : bool;
  registered : bool;
  definition_matches : bool;
}

let code_mode_candidate_accepted candidate =
  candidate.catalog_name_matches && candidate.registered
  && candidate.definition_matches

let search_code_mode_ranked entries ~limit =
  let rec go acc remaining = function
    | [] -> List.rev acc
    | _ when remaining <= 0 -> List.rev acc
    | candidates :: rest ->
        let rec inner acc remaining = function
          | [] -> go acc remaining rest
          | _ when remaining <= 0 -> List.rev acc
          | candidate :: tail ->
              if code_mode_candidate_accepted candidate then
                inner (candidate.candidate_name :: acc) (remaining - 1) tail
              else inner acc remaining tail
        in
        inner acc remaining candidates
  in
  go [] limit entries

(* Nested result wire shape: {"tools":[{"name":..,
   "description":..}, ...]} as JsonToolOutput. *)
let code_mode_search_output results =
  Json.Object
    [
      ( "tools",
        Json.Array
          (List.map
             (fun (name, description) ->
               Json.Object
                 [ ("name", Json.String name); ("description", Json.String description) ])
             results) );
    ]

(* ---- tool_search_spec.rs: source listing ---- *)

let query_property_description = "Search query for deferred tools."

let limit_property_description default_limit =
  Printf.sprintf "Maximum number of tools to return. Defaults to %d."
    default_limit

(* take_bytes_at_char_boundary: longest prefix within the
   byte budget that does not split a UTF-8 sequence. *)
let take_bytes_at_char_boundary text max_bytes =
  if String.length text <= max_bytes then text
  else begin
    let rec go i =
      if i <= 0 then 0
      else if Char.code text.[i] land 0xC0 = 0x80 then go (i - 1)
      else i
    in
    let cut = go max_bytes in
    String.sub text 0 cut
  end

(* Source descriptions deduplicate by name into a BTreeMap
   (sorted by name); the first description wins unless it is
   None, in which case a later Some fills it. *)
let dedupe_sources sources =
  let sorted =
    List.sort (fun (a, _) (b, _) -> compare a b) sources
  in
  List.fold_left
    (fun acc (name, description) ->
      match List.assoc_opt name acc with
      | None -> acc @ [ (name, description) ]
      | Some None ->
          List.map
            (fun (n, d) -> if n = name then (n, description) else (n, d))
            acc
      | Some (Some _) -> acc)
    [] sorted

(* Rendering budget: names are reserved first
   (sum of 2 + name_len, plus one separator byte between
   entries), descriptions share the remainder. Each entry
   renders "- name" and, while description budget >= 2,
   ": " + boundary-truncated description. An entry whose
   "- name" alone would exceed the total cap is skipped
   entirely (later shorter names may still render). *)
let render_source_descriptions sources =
  let sources = dedupe_sources sources in
  if sources = [] then "None currently enabled."
  else begin
    let reserved_name_bytes =
      List.fold_left
        (fun reserved (name, _) -> reserved + 2 + String.length name)
        (max 0 (List.length sources - 1))
        sources
    in
    let description_budget =
      ref (max 0 (max_source_description_bytes - reserved_name_bytes))
    in
    let rendered = Buffer.create 1024 in
    List.iter
      (fun (name, description) ->
        let separator_bytes = if Buffer.length rendered = 0 then 0 else 1 in
        let required = separator_bytes + 2 + String.length name in
        if required <= max_source_description_bytes - Buffer.length rendered
        then begin
          if Buffer.length rendered > 0 then Buffer.add_char rendered '\n';
          Buffer.add_string rendered "- ";
          Buffer.add_string rendered name;
          match description with
          | Some description when !description_budget >= 2 ->
              Buffer.add_string rendered ": ";
              description_budget := !description_budget - 2;
              let bounded =
                take_bytes_at_char_boundary description !description_budget
              in
              Buffer.add_string rendered bounded;
              description_budget := !description_budget - String.length bounded
          | _ -> ()
        end)
      sources;
    Buffer.contents rendered
  end

let tool_search_description ~listing sources =
  let source_section =
    match listing with
    | Listing_include ->
        Printf.sprintf
          "\n\nYou have access to tools from the following sources:\n%s\n"
          (render_source_descriptions sources)
    | Listing_omit -> "\n\n"
  in
  Printf.sprintf
    "# Tool discovery\n\nSearches over deferred tool metadata with BM25 and \
     exposes matching tools for the next model call.%sSome of the tools may \
     not have been provided to you upfront, and you should use this tool \
     (`tool_search`) to search for the required tools. For MCP tool \
     discovery, always use `tool_search` instead of `list_mcp_resources` or \
     `list_mcp_resource_templates`."
    source_section

(* Spec shape: execution "client", parameters object with
   query (required) + limit, additionalProperties false.
   Properties serialize in BTreeMap order: limit, query. *)
let tool_search_spec_json ~listing ~default_limit sources =
  Json.Object
    [
      ("type", Json.String "tool_search");
      ("execution", Json.String "client");
      ("description", Json.String (tool_search_description ~listing sources));
      ( "parameters",
        Json.Object
          [
            ("type", Json.String "object");
            ( "properties",
              Json.Object
                [
                  ( "limit",
                    Json.Object
                      [
                        ("type", Json.String "number");
                        ( "description",
                          Json.String (limit_property_description default_limit) );
                      ] );
                  ( "query",
                    Json.Object
                      [
                        ("type", Json.String "string");
                        ("description", Json.String query_property_description);
                      ] );
                ] );
            ("required", Json.Array [ Json.String "query" ]);
            ("additionalProperties", Json.Bool false);
          ] );
    ]

(* ---- search text construction edges ---- *)

(* default_tool_search_text part order per spec kind is in
   codex_tool_search.ml; the ranking-relevant edges: function
   names appear twice (raw with underscores tokenizing as
   one token, and space-split), schema property names and
   descriptions recurse through properties/items/anyOf only
   (not allOf/oneOf/$defs), and blank parts are dropped
   after trim. Namespace description is indexed once at
   entry level, not per tool. *)
let function_name_search_parts name = [ name; String.map (fun c -> if c = '_' then ' ' else c) name ]

let push_search_part parts part =
  let part = trim_ascii part in
  if part = "" then parts else parts @ [ part ]
