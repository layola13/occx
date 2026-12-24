(* tool_search: deferred-tool discovery over BM25.
   Upstream: codex-rs/tools/src/tool_search.rs (ToolSearchEntry,
   ToolSearchInfo, deferred_namespace, default_tool_search_text),
   codex-rs/tools/src/tool_discovery.rs (constants),
   codex-rs/core/src/tools/handlers/tool_search.rs (handler:
   query/limit validation, BM25 index via the `bm25` crate with
   Language::English embedder, coalesced loadable results).
   ococ reuse: none applicable — ococ has no deferred-tool BM25
   index (tool_namespace.ml is opencode namespace routing); the
   ranking core is new-written. The embedder pipeline is
   transcribed: English stop-word removal, Porter stemming,
   BM25 (k1=1.2, b=0.75) over fit-to-corpus document
   frequencies, query terms deduplicated as in the crate's
   sparse embedding. Remaining deviation: the crate embeds
   documents and query into weighted sparse vectors and scores
   by dot product, so exact score values (not ranking inputs)
   may differ in tie situations. *)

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

(* English stop words (the bm25 crate's Language::English
   embedder drops the standard NLTK English list before
   stemming). *)
let stop_words =
  [
    "i"; "me"; "my"; "myself"; "we"; "our"; "ours"; "ourselves"; "you";
    "you're"; "you've"; "you'll"; "you'd"; "your"; "yours"; "yourself";
    "yourselves"; "he"; "him"; "his"; "himself"; "she"; "her"; "hers";
    "herself"; "it"; "it's"; "its"; "itself"; "they"; "them"; "their";
    "theirs"; "themselves"; "what"; "which"; "who"; "whom"; "this"; "that";
    "that'll"; "these"; "those"; "am"; "is"; "are"; "was"; "were"; "be";
    "been"; "being"; "have"; "has"; "had"; "having"; "do"; "does"; "did";
    "doing"; "a"; "an"; "the"; "and"; "but"; "if"; "or"; "because"; "as";
    "until"; "while"; "of"; "at"; "by"; "for"; "with"; "about"; "against";
    "between"; "into"; "through"; "during"; "before"; "after"; "above";
    "below"; "to"; "from"; "up"; "down"; "in"; "out"; "on"; "off"; "over";
    "under"; "again"; "further"; "then"; "once"; "here"; "there"; "when";
    "where"; "why"; "how"; "all"; "any"; "both"; "each"; "few"; "more";
    "most"; "other"; "some"; "such"; "no"; "nor"; "not"; "only"; "own";
    "same"; "so"; "than"; "too"; "very"; "s"; "t"; "can"; "will"; "just";
    "don"; "don't"; "should"; "should've"; "now"; "d"; "ll"; "m"; "o"; "re";
    "ve"; "y"; "ain"; "aren"; "aren't"; "couldn"; "couldn't"; "didn";
    "didn't"; "doesn"; "doesn't"; "hadn"; "hadn't"; "hasn"; "hasn't";
    "haven"; "haven't"; "isn"; "isn't"; "ma"; "mightn"; "mightn't"; "mustn";
    "mustn't"; "needn"; "needn't"; "shan"; "shan't"; "shouldn"; "shouldn't";
    "wasn"; "wasn't"; "weren"; "weren't"; "won"; "won't"; "wouldn"; "wouldn't";
  ]

(* Porter stemmer (the English stemmer the bm25 crate applies
   via rust-stemmers): steps 1a-5b with the standard measure
   m = [C](VC)^m[V] and conditions *v*, *d, *o. *)
let stem word =
  let n = String.length word in
  if n <= 2 then word
  else begin
    let b = Bytes.of_string word in
    let k = ref (n - 1) in
    let j = ref 0 in
    let rec cons i =
      match Bytes.get b i with
      | 'a' | 'e' | 'i' | 'o' | 'u' -> false
      | 'y' -> if i = 0 then true else not (cons (i - 1))
      | _ -> true
    in
    let m () =
      let rec go i count =
        if i > !j then count
        else if cons i then go (i + 1) count
        else begin
          let rec skip_v i = if i <= !j && not (cons i) then skip_v (i + 1) else i in
          let i = skip_v i in
          if i > !j then count
          else begin
            let rec skip_c i = if i <= !j && cons i then skip_c (i + 1) else i in
            go (skip_c i) (count + 1)
          end
        end
      in
      go 0 0
    in
    let vowel_in_stem () =
      let rec go i = i <= !j && ((not (cons i)) || go (i + 1)) in
      go 0
    in
    let doublec () = !k >= 1 && Bytes.get b !k = Bytes.get b (!k - 1) && cons !k in
    let cvc i =
      i >= 2 && cons (i - 2) && not (cons (i - 1)) && cons i
      && (match Bytes.get b i with 'w' | 'x' | 'y' -> false | _ -> true)
    in
    let ends suffix =
      let len = String.length suffix in
      if len > !k + 1 then false
      else if String.sub (Bytes.to_string b) (!k - len + 1) len <> suffix then false
      else begin
        j := !k - len;
        true
      end
    in
    let setto suffix =
      let len = String.length suffix in
      Bytes.blit_string suffix 0 b (!j + 1) len;
      k := !j + len
    in
    let r suffix = if m () > 0 then setto suffix in
    (* step 1a *)
    if Bytes.get b !k = 's' then begin
      if ends "sses" then k := !k - 2
      else if ends "ies" then setto "i"
      else if Bytes.get b (!k - 1) <> 's' then k := !k - 1
    end;
    (* step 1b *)
    let step1b_flag = ref false in
    if ends "eed" then begin
      if m () > 0 then k := !k - 1
    end
    else if (ends "ed" || ends "ing") && vowel_in_stem () then begin
      k := !j;
      step1b_flag := true
    end;
    if !step1b_flag then begin
      if ends "at" then setto "ate"
      else if ends "bl" then setto "ble"
      else if ends "iz" then setto "ize"
      else if doublec () then begin
        k := !k - 1;
        match Bytes.get b !k with 'l' | 's' | 'z' -> k := !k + 1 | _ -> ()
      end
      else if m () = 1 && cvc !k then begin
        k := !k + 1;
        Bytes.set b !k 'e'
      end
    end;
    (* step 1c *)
    if ends "y" && vowel_in_stem () then Bytes.set b !k 'i';
    (* step 2 *)
    (match (if !k >= 1 then Bytes.get b (!k - 1) else '\000') with
     | 'a' ->
         if ends "ational" then r "ate"
         else if ends "tional" then r "tion"
     | 'c' ->
         if ends "enci" then r "ence"
         else if ends "anci" then r "ance"
     | 'e' -> if ends "izer" then r "ize"
     | 'l' ->
         if ends "bli" then r "ble"
         else if ends "alli" then r "al"
         else if ends "entli" then r "ent"
         else if ends "eli" then r "e"
         else if ends "ousli" then r "ous"
     | 'o' ->
         if ends "ization" then r "ize"
         else if ends "ation" then r "ate"
         else if ends "ator" then r "ate"
     | 's' ->
         if ends "alism" then r "al"
         else if ends "iveness" then r "ive"
         else if ends "fulness" then r "ful"
         else if ends "ousness" then r "ous"
     | 't' ->
         if ends "aliti" then r "al"
         else if ends "iviti" then r "ive"
         else if ends "biliti" then r "ble"
     | 'g' -> if ends "logi" then r "log"
     | _ -> ());
    (* step 3 *)
    (match Bytes.get b !k with
     | 'e' ->
         if ends "icate" then r "ic"
         else if ends "ative" then r ""
         else if ends "alize" then r "al"
     | 'i' -> if ends "iciti" then r "ic"
     | 'l' ->
         if ends "ical" then r "ic"
         else if ends "ful" then r ""
     | 's' -> if ends "ness" then r ""
     | _ -> ());
    (* step 4 *)
    let step4_matched = ref false in
    let ends4 suffix =
      if ends suffix then begin
        step4_matched := true;
        true
      end
      else false
    in
    (match (if !k >= 1 then Bytes.get b (!k - 1) else '\000') with
     | 'a' -> if ends4 "al" then ()
     | 'c' ->
         if ends4 "ance" then ()
         else if ends4 "ence" then ()
     | 'e' -> if ends4 "er" then ()
     | 'l' -> if ends4 "ic" then ()
     | 'n' ->
         if ends4 "able" then ()
         else if ends4 "ible" then ()
         else if ends4 "ant" then ()
         else if ends4 "ement" then ()
         else if ends4 "ment" then ()
         else if ends4 "ent" then ()
     | 'o' ->
         if ends4 "ion" && !j >= 0
            && (Bytes.get b !j = 's' || Bytes.get b !j = 't')
         then ()
         else if ends4 "ou" then ()
     | 's' -> if ends4 "ism" then ()
     | 't' ->
         if ends4 "ate" then ()
         else if ends4 "iti" then ()
     | 'u' -> if ends4 "ous" then ()
     | 'v' -> if ends4 "ive" then ()
     | 'z' -> if ends4 "ize" then ()
     | _ -> ());
    if !step4_matched && m () > 1 then k := !j;
    (* step 5a *)
    j := !k;
    if Bytes.get b !k = 'e' then begin
      let a = m () in
      if a > 1 || (a = 1 && not (cvc (!k - 1))) then k := !k - 1
    end;
    (* step 5b *)
    if Bytes.get b !k = 'l' && doublec () && m () > 1 then k := !k - 1;
    String.sub (Bytes.to_string b) 0 (!k + 1)
  end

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

(* BM25 with the crate defaults k1=1.2, b=0.75.  The crate
   computes in f32 (parameters, idf, document weights, dot
   accumulation in query-term order); mirror that rounding
   here so near-tie ordering matches -- see
   codex_bm25_scoring.ml for the sparse-vector form. *)
let f32 x = Int32.float_of_bits (Int32.bits_of_float x)
let bm25_k1 = f32 1.2
let bm25_b = f32 0.75

let score index query_tokens doc_id =
  let toks = index.doc_tokens.(doc_id) in
  let doc_len = float_of_int (List.length toks) in
  let n_docs = float_of_int (Array.length index.entries) in
  let avg_doc_len = f32 index.avg_doc_len in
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
        let idf =
          f32 (log (f32 (1. +. f32 ((n_docs -. df +. 0.5) /. (df +. 0.5)))))
        in
        let denominator =
          f32
            (tf
            +. f32
                 (bm25_k1
                 *. f32
                      (1. -. bm25_b
                      +. f32 (bm25_b *. f32 (doc_len /. avg_doc_len)))))
        in
        let norm = f32 (f32 (tf *. f32 (bm25_k1 +. 1.)) /. denominator) in
        f32 (acc +. f32 (norm *. idf)))
    0. query_tokens

(* Ranked matching entries, best first; ties keep corpus order
   (the bm25 crate's matches() is score-descending). *)
let search_entries index query =
  (* sparse query embedding: duplicate terms collapse *)
  let query_tokens =
    List.fold_left
      (fun acc tok -> if List.mem tok acc then acc else acc @ [ tok ])
      [] (tokenize query)
  in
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

(* SearchToolCallParams { query: String, limit: Option<usize> }:
   limit null/absent is None; negative, fractional or non-number
   limits are parse errors, as are non-string queries. Unknown
   fields are ignored (no deny_unknown_fields upstream). *)
let parse_tool_search_args arguments =
  match Json.of_string arguments with
  | Error err ->
      Error (Printf.sprintf "failed to parse function arguments: %s" err)
  | Ok (Json.Object fields) -> (
      match List.assoc_opt "query" fields with
      | Some (Json.String query) -> (
          match List.assoc_opt "limit" fields with
          | None | Some Json.Null -> Ok { query; limit = None }
          | Some (Json.Int limit) when limit >= 0 ->
              Ok { query; limit = Some limit }
          | Some _ ->
              Error
                "failed to parse function arguments: invalid value for \
                 `limit`, expected a non-negative integer")
      | Some _ ->
          Error
            "failed to parse function arguments: invalid type for `query`, \
             expected a string"
      | None -> Error "failed to parse function arguments: missing field `query`")
  | Ok _ ->
      Error "failed to parse function arguments: invalid type for tool search arguments"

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

(* ---- handler (handlers/tool_search.rs) ---- *)

let tool_search_unsupported_payload_message =
  "tool_search handler received unsupported payload"

(* ToolSearchHandler: search infos + lazily built index. The
   registry rebuilds the handler when deferred sources change
   (ToolSearchHandlerCache); here [entries] are captured at
   construction and the index builds on first search. *)
type handler = {
  entries : search_entry list;
  mutable index : index option;
}

let create_handler entries = { entries; index = None }

let handler_index handler =
  match handler.index with
  | Some index -> index
  | None ->
      let index = build_index handler.entries in
      handler.index <- Some index;
      index

let handler_search_entries handler query =
  if handler.entries = [] then []
  else search_entries (handler_index handler) query

(* search(): ranked, select-filtered (rejections do not consume
   the limit), coalesced loadable specs *)
let handler_search ?select handler query limit =
  run_tool_search ?select (handler_index handler) { query; limit = Some limit }

(* Code-mode nested search result: {name, description} with the
   code-mode name (mcp__ns__tool) and namespace guidance folded
   into the description for namespace tools. *)
type code_mode_search_result = { name : string; description : string }

(* code_mode_name_for_tool_name (tools/src/code_mode.rs):
   default namespace is bare; a namespace already ending in
   "_" (or a name starting with one) concatenates directly,
   otherwise "__" joins them. *)
let code_mode_name_of_tool_name (tool_name : Spec.tool_name) =
  if Spec.is_default_namespace tool_name then tool_name.Spec.name
  else
    match tool_name.Spec.namespace with
    | Some namespace
      when (String.length namespace > 0
            && namespace.[String.length namespace - 1] = '_')
           || (String.length tool_name.Spec.name > 0
               && tool_name.Spec.name.[0] = '_') ->
        namespace ^ tool_name.Spec.name
    | Some namespace -> namespace ^ "__" ^ tool_name.Spec.name
    | None -> tool_name.Spec.name

(* normalize_code_mode_identifier
   (code-mode-protocol/src/description.rs): JS identifier
   shape, invalid chars become "_", empty becomes "_". *)
let normalize_code_mode_identifier tool_key =
  let identifier =
    String.mapi
      (fun index ch ->
        let valid =
          if index = 0 then
            ch = '_' || ch = '$' || (ch >= 'a' && ch <= 'z')
            || (ch >= 'A' && ch <= 'Z')
          else
            ch = '_' || ch = '$' || (ch >= 'a' && ch <= 'z')
            || (ch >= 'A' && ch <= 'Z') || (ch >= '0' && ch <= '9')
        in
        if valid then ch else '_')
      tool_key
  in
  if identifier = "" then "_" else identifier

let handler_search_code_mode handler query limit =
  let results = ref [] in
  let rec go = function
    | [] -> List.rev !results
    | entry :: rest ->
        if List.length !results >= limit then List.rev !results
        else begin
          (match entry.spec with
           | Spec.Function tool ->
               results :=
                 {
                   name = tool.Spec.name;
                   description = tool.Spec.description;
                 }
                 :: !results
           | Spec.Freeform tool ->
               results :=
                 {
                   name = tool.Spec.name;
                   description = tool.Spec.description;
                 }
                 :: !results
           | Spec.Namespace namespace ->
               List.iter
                 (fun ns_tool ->
                   if List.length !results < limit then
                     let name, description =
                       match ns_tool with
                       | Spec.Namespace_function tool ->
                           (tool.Spec.name, tool.Spec.description)
                       | Spec.Namespace_custom tool ->
                           (tool.Spec.name, tool.Spec.description)
                     in
                     let description =
                       if String.trim namespace.Spec.description = "" then
                         description
                       else
                         description ^ "\n\n"
                         ^ String.trim namespace.Spec.description
                     in
                     results :=
                       {
                         name =
                           normalize_code_mode_identifier
                             (code_mode_name_of_tool_name
                                (Spec.namespaced namespace.Spec.name name));
                         description;
                       }
                       :: !results)
                 namespace.Spec.tools
           | Spec.Tool_search _ | Spec.Web_search _ -> ());
          go rest
        end
  in
  go (handler_search_entries handler query)

let code_mode_search_result_to_json result =
  Json.Object
    [
      ("name", Json.String result.name);
      ("description", Json.String result.description);
    ]

(* handle_call validation shared by direct and nested calls *)
let validate_tool_search_args args =
  let query = String.trim args.query in
  if query = "" then Error "query must not be empty"
  else
    let limit =
      match args.limit with Some l -> l | None -> tool_search_default_limit
    in
    if limit = 0 then Error "limit must be greater than zero"
    else Ok (query, limit)
