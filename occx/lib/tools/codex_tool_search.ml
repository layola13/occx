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

(* Porter2 (Snowball English) stemmer: the English
   stemmer the bm25 crate applies via rust-stemmers
   (Algorithm::English).  R1/R2 regions, valid
   s-/li-endings, short syllables/words, exception
   lists.  Input is a lowercase token. *)
let stem word =
  let exceptions1 =
    [
      ("skis", "ski"); ("skies", "sky"); ("dying", "die");
      ("lying", "lie"); ("tying", "tie"); ("idly", "idl");
      ("gently", "gentl"); ("ugly", "ugli"); ("early", "earli");
      ("only", "onli"); ("singly", "singl"); ("sky", "sky");
      ("news", "news"); ("howe", "howe"); ("atlas", "atlas");
      ("cosmos", "cosmos"); ("bias", "bias"); ("andes", "andes");
    ]
  in
  let exceptions2 =
    [
      "inning"; "outing"; "canning"; "herring"; "earring";
      "proceed"; "exceed"; "succeed";
    ]
  in
  match List.assoc_opt word exceptions1 with
  | Some stemmed -> stemmed
  | None ->
      if String.length word <= 2 then word
      else begin
        let b = Bytes.of_string word in
        let len = ref (String.length word) in
        (* mark y as consonant Y at start or after vowel *)
        if Bytes.get b 0 = 'y' then Bytes.set b 0 'Y';
        for i = 1 to !len - 1 do
          if
            Bytes.get b i = 'y'
            && List.mem (Bytes.get b (i - 1))
                 [ 'a'; 'e'; 'i'; 'o'; 'u' ]
          then Bytes.set b i 'Y'
        done;
        let is_vowel_at i =
          List.mem (Bytes.get b i) [ 'a'; 'e'; 'i'; 'o'; 'u' ]
        in
        let region_start from =
          (* index just after first non-vowel following a
             vowel, searching from [from]; len if none *)
          let rec go i =
            if i >= !len then !len
            else if
              (not (is_vowel_at i)) && i > 0 && is_vowel_at (i - 1)
            then i + 1
            else go (i + 1)
          in
          go (max from 1)
        in
        let r1 =
          if
            String.length word >= 5
            && String.sub word 0 5 = "gener"
          then 5
          else if
            String.length word >= 6
            && String.sub word 0 6 = "commun"
          then 6
          else if
            String.length word >= 5
            && String.sub word 0 5 = "arsen"
          then 5
          else region_start 0
        in
        let r2 = region_start r1 in
        let ends suffix =
          let sl = String.length suffix in
          !len >= sl
          && Bytes.sub_string b (!len - sl) sl = suffix
        in
        let suffix_start suffix = !len - String.length suffix in
        let in_r1 suffix = suffix_start suffix >= r1 in
        let in_r2 suffix = suffix_start suffix >= r2 in
        let replace suffix replacement =
          let start = suffix_start suffix in
          let rl = String.length replacement in
          Bytes.blit_string replacement 0 b start rl;
          len := start + rl
        in
        let delete_suffix suffix =
          len := suffix_start suffix
        in
        let short_syllable_at i =
          (* syllable ending at i (inclusive) *)
          if i >= 2 then
            (not (is_vowel_at (i - 2)))
            && is_vowel_at (i - 1)
            && (not (is_vowel_at i))
            && not (List.mem (Bytes.get b i) [ 'w'; 'x'; 'Y' ])
          else if i = 1 then
            is_vowel_at 0 && not (is_vowel_at 1)
          else false
        in
        let is_short_word () =
          r1 >= !len && short_syllable_at (!len - 1)
        in
        (* step 0 *)
        if ends "'s'" then delete_suffix "'s'"
        else if ends "'s" then delete_suffix "'s"
        else if ends "'" then delete_suffix "'";
        (* step 1a *)
        if ends "sses" then replace "sses" "ss"
        else if ends "ies" || ends "ied" then begin
          let suffix = if ends "ies" then "ies" else "ied" in
          if suffix_start suffix > 1 then replace suffix "i"
          else replace suffix "ie"
        end
        else if ends "us" || ends "ss" then ()
        else if ends "s" then begin
          (* delete if some vowel in word part before the
             letter immediately preceding s *)
          let rec has_vowel i =
            i < !len - 2 && (is_vowel_at i || has_vowel (i + 1))
          in
          if has_vowel 0 then delete_suffix "s"
        end;
        if List.mem (Bytes.sub_string b 0 !len) exceptions2 then
          Bytes.sub_string b 0 !len
        else begin
          (* step 1b *)
          let step1b_done = ref false in
          if ends "eedly" then begin
            if in_r1 "eedly" then replace "eedly" "ee";
            step1b_done := true
          end
          else if ends "eed" then begin
            if in_r1 "eed" then replace "eed" "ee";
            step1b_done := true
          end;
          if not !step1b_done then begin
            let suffix_opt =
              List.find_opt ends [ "ingly"; "edly"; "ing"; "ed" ]
            in
            match suffix_opt with
            | Some suffix ->
                let stem_end = suffix_start suffix in
                let rec has_vowel i =
                  i < stem_end
                  && (is_vowel_at i || has_vowel (i + 1))
                in
                if has_vowel 0 then begin
                  delete_suffix suffix;
                  if ends "at" || ends "bl" || ends "iz" then begin
                    Bytes.set b !len 'e';
                    incr len
                  end
                  else if
                    !len >= 2
                    && Bytes.get b (!len - 1)
                       = Bytes.get b (!len - 2)
                    && List.mem (Bytes.get b (!len - 1))
                         [ 'b'; 'd'; 'f'; 'g'; 'm'; 'n'; 'p'; 'r'; 't' ]
                  then decr len
                  else if is_short_word () then begin
                    Bytes.set b !len 'e';
                    incr len
                  end
                end
            | None -> ()
          end;
          (* step 1c *)
          if
            !len > 2
            && (Bytes.get b (!len - 1) = 'y'
                || Bytes.get b (!len - 1) = 'Y')
            && not (is_vowel_at (!len - 2))
          then Bytes.set b (!len - 1) 'i';
          (* step 2, longest match in R1 *)
          let step2 =
            [
              ("ization", "ize"); ("ational", "ate");
              ("fulness", "ful"); ("ousness", "ous");
              ("tional", "tion"); ("alness", "al");
              ("biliti", "ble"); ("lessli", "less");
              ("fulli", "ful"); ("entli", "ent");
              ("ousli", "ous"); ("iviti", "ive");
              ("enci", "ence"); ("anci", "ance");
              ("abli", "able"); ("izer", "ize");
              ("alli", "al");
            ]
          in
          let sorted2 =
            List.sort
              (fun (a, _) (c, _) ->
                compare (String.length c) (String.length a))
              step2
          in
          (match
             List.find_opt
               (fun (suffix, _) -> ends suffix)
               sorted2
           with
           | Some (suffix, replacement) ->
               if in_r1 suffix then replace suffix replacement
           | None ->
               if ends "ogi" && in_r1 "ogi" then begin
                 let start = suffix_start "ogi" in
                 if start > 0 && Bytes.get b (start - 1) = 'l' then
                   replace "ogi" "og"
               end
               else if ends "li" && in_r1 "li" then begin
                 let start = suffix_start "li" in
                 if
                   start > 0
                   && List.mem (Bytes.get b (start - 1))
                        [ 'c'; 'd'; 'e'; 'g'; 'h'; 'k'; 'm'; 'n';
                          'r'; 't' ]
                 then delete_suffix "li"
               end);
          (* step 3 *)
          let step3 =
            [
              ("ational", "ate"); ("tional", "tion");
              ("alize", "al"); ("icate", "ic");
              ("iciti", "ic"); ("ical", "ic");
              ("ness", ""); ("ful", "");
            ]
          in
          let sorted3 =
            List.sort
              (fun (a, _) (c, _) ->
                compare (String.length c) (String.length a))
              step3
          in
          (match
             List.find_opt
               (fun (suffix, _) -> ends suffix)
               sorted3
           with
           | Some (suffix, replacement) ->
               if in_r1 suffix then replace suffix replacement
           | None ->
               if ends "ative" && in_r2 "ative" then
                 delete_suffix "ative");
          (* step 4, longest match in R2 *)
          let step4 =
            [
              "ement"; "ance"; "ence"; "able"; "ible"; "ment";
              "ant"; "ent"; "ism"; "ate"; "iti"; "ous"; "ive";
              "ize"; "ion"; "al"; "er"; "ic";
            ]
          in
          let sorted4 =
            List.sort
              (fun a c -> compare (String.length c) (String.length a))
              step4
          in
          (match List.find_opt ends sorted4 with
           | Some "ion" ->
               let start = suffix_start "ion" in
               if
                 in_r2 "ion" && start > 0
                 && List.mem (Bytes.get b (start - 1)) [ 's'; 't' ]
               then delete_suffix "ion"
           | Some suffix ->
               if in_r2 suffix then delete_suffix suffix
           | None -> ());
          (* step 5 *)
          if ends "e" then begin
            if in_r2 "e" then delete_suffix "e"
            else if
              in_r1 "e"
              && not (short_syllable_at (!len - 2))
            then delete_suffix "e"
          end
          else if ends "ll" && in_r2 "l" then decr len;
          let result = Bytes.sub_string b 0 !len in
          String.map (fun c -> if c = 'Y' then 'y' else c) result
        end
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
