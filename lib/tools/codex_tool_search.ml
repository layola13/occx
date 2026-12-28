(* tool_search: deferred-tool discovery over BM25.
   Upstream: codex-rs/tools/src/tool_search.rs (ToolSearchEntry,
   ToolSearchInfo, deferred_namespace, default_tool_search_text),
   codex-rs/tools/src/tool_discovery.rs (constants),
   codex-rs/core/src/tools/handlers/tool_search.rs (handler:
   query/limit validation, BM25 index via the `bm25` crate with
   Language::English embedder, coalesced loadable results).
   ococ reuse: none applicable -- ococ has no deferred-tool
   BM25 index (tool_namespace.ml is opencode namespace
   routing); the ranking core is new-written.  Fix round 9:
   the embedder pipeline is transcribed from bm25 2.3.2
   default_tokenizer.rs / embedder.rs / scorer.rs:
   deunicode normalization, Unicode lowercase,
   unicode_words segmentation, English stop-word removal,
   Porter2 stemming; embeddings carry one entry per token
   occurrence keyed by fxhash32 index; Scorer idf counts
   corpus occurrences (not document frequency); query
   duplicates score repeatedly; matches returns every
   document sharing a query index (no positive filter),
   score-descending, upstream tie order HashSet-
   nondeterministic.  Residual: deunicode is the Latin/
   Greek/Cyrillic/NFD-strip subset below, not the full
   deunicode 1.6.2 table (CJK/emoji names drop). *)

module Json = Codex_json
module Spec = Codex_tool_spec
module Tables = Codex_unicode_tables_body
module Fs = Codex_file_search_watcher_body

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
  | Spec.Tool_search _ | Spec.Web_search _ ->
      (* upstream tool_search.rs tool_names: unreachable!
         ("search entries contain only loadable tools") *)
      invalid_arg "search entries contain only loadable tools"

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

(* fxhash 0.2.1 hash32 of a Rust str (the bm25 crate's
   token index): FxHasher32 write of the UTF-8 bytes (u32
   little-endian chunks, then each remaining byte), then
   write_u8(0xff) from str's Hash impl.  hash_word:
   (hash rotate_left 5) xor word, times SEED32 (low half
   of SEED64) wrapping.  Verified against the crate
   doctest indices: appl 1777144781, orang 3887370161,
   papaya 2177600299, cup 2070875659, tea 415655421. *)
let token_index token =
  let seed = 0x27220a95l in
  let hash_word hash word =
    let rotated =
      Int32.logor (Int32.shift_left hash 5)
        (Int32.shift_right_logical hash 27)
    in
    Int32.mul (Int32.logxor rotated word) seed
  in
  let len = String.length token in
  let hash = ref 0l in
  let pos = ref 0 in
  while !pos + 4 <= len do
    let word =
      Int32.logor
        (Int32.of_int (Char.code token.[!pos]))
        (Int32.logor
           (Int32.shift_left
              (Int32.of_int (Char.code token.[!pos + 1])) 8)
           (Int32.logor
              (Int32.shift_left
                 (Int32.of_int (Char.code token.[!pos + 2])) 16)
              (Int32.shift_left
                 (Int32.of_int (Char.code token.[!pos + 3])) 24)))
    in
    hash := hash_word !hash word;
    pos := !pos + 4
  done;
  while !pos < len do
    hash := hash_word !hash (Int32.of_int (Char.code token.[!pos]));
    incr pos
  done;
  hash_word !hash 0xffl

(* deunicode subset (bm25 DefaultTokenizer normalization,
   deunicode 1.6.2 with "[?]" tofu): Latin specials,
   Greek/Cyrillic transliteration, fullwidth folding, and
   NFD decomposition with combining marks stripped.
   Codepoints outside the subset become "[?]" exactly as
   deunicode_with_tofu_cow renders unknown ones -- the
   residual is that deunicode knows CJK/emoji/etc. names
   this subset drops. *)
let deunicode_special cp =
  match cp with
  | 0x00C6 -> Some "AE" | 0x00E6 -> Some "ae"
  | 0x0152 -> Some "OE" | 0x0153 -> Some "oe"
  | 0x00DF -> Some "ss" | 0x1E9E -> Some "SS"
  | 0x00D8 -> Some "O" | 0x00F8 -> Some "o"
  | 0x0110 -> Some "D" | 0x0111 -> Some "d"
  | 0x0141 -> Some "L" | 0x0142 -> Some "l"
  | 0x00DE -> Some "Th" | 0x00FE -> Some "th"
  | 0x00D0 -> Some "D" | 0x00F0 -> Some "d"
  | 0x014A -> Some "N" | 0x014B -> Some "n"
  | 0x0126 -> Some "H" | 0x0127 -> Some "h"
  | 0x0166 -> Some "T" | 0x0167 -> Some "t"
  | 0x0192 -> Some "f" | 0x0259 -> Some "e"
  | 0x0131 -> Some "i" | 0x0130 -> Some "I"
  | 0x2018 | 0x2019 -> Some "'"
  | 0x201C | 0x201D -> Some "\""
  | 0x2013 | 0x2014 -> Some "-"
  | 0x2026 -> Some "..."
  | 0x00A0 -> Some " "
  | _ -> None

let deunicode_greek cp =
  (* Greek and Coptic letters, deunicode transliteration *)
  let lower =
    [| "a"; "b"; "g"; "d"; "e"; "z"; "e"; "th"; "i"; "k";
       "l"; "m"; "n"; "x"; "o"; "p"; "r"; ""; "s"; "t";
       "y"; "ph"; "ch"; "ps"; "o" |]
  in
  if cp >= 0x03B1 && cp <= 0x03C9 then
    let v = lower.(cp - 0x03B1) in
    if v = "" then Some "s" (* final sigma *) else Some v
  else if cp >= 0x0391 && cp <= 0x03A9 then
    let v = lower.(cp - 0x0391) in
    if v = "" then None
    else
      Some
        (String.capitalize_ascii v)
  else None

let deunicode_cyrillic cp =
  let lower =
    [| "a"; "b"; "v"; "g"; "d"; "e"; "zh"; "z"; "i"; "j";
       "k"; "l"; "m"; "n"; "o"; "p"; "r"; "s"; "t"; "u";
       "f"; "kh"; "ts"; "ch"; "sh"; "shch"; "\""; "y"; "'";
       "e"; "yu"; "ya" |]
  in
  if cp >= 0x0430 && cp <= 0x044F then Some lower.(cp - 0x0430)
  else if cp >= 0x0410 && cp <= 0x042F then
    Some (String.capitalize_ascii lower.(cp - 0x0410))
  else
    match cp with
    | 0x0401 -> Some "Yo" | 0x0451 -> Some "yo"
    | 0x0404 -> Some "Ye" | 0x0454 -> Some "ye"
    | 0x0406 -> Some "I" | 0x0456 -> Some "i"
    | 0x0407 -> Some "Yi" | 0x0457 -> Some "yi"
    | 0x0490 -> Some "G" | 0x0491 -> Some "g"
    | _ -> None

let deunicode_cp cp =
  if cp < 0x80 then String.make 1 (Char.chr cp)
  else
    match deunicode_special cp with
    | Some text -> text
    | None -> (
        match deunicode_greek cp with
        | Some text -> text
        | None -> (
            match deunicode_cyrillic cp with
            | Some text -> text
            | None ->
                if cp >= 0xFF01 && cp <= 0xFF5E then
                  String.make 1 (Char.chr (cp - 0xFF01 + 0x21))
                else
                  (* NFD strip: keep ASCII base letters *)
                  let parts = Tables.nfd_codepoints [ cp ] in
                  let kept =
                    List.filter
                      (fun part ->
                        part < 0x80
                        && (let c = Char.chr part in
                            c >= 'a' && c <= 'z'
                            || c >= 'A' && c <= 'Z'
                            || c >= '0' && c <= '9'))
                      parts
                  in
                  if kept = [] then "[?]"
                  else
                    String.concat ""
                      (List.map
                         (fun part -> String.make 1 (Char.chr part))
                         kept)))

(* DefaultTokenizer::tokenize (bm25 2.3.2): deunicode,
   Unicode lowercase, unicode_words segmentation,
   stop-word removal, Porter2 stemming.  Word characters
   follow UAX #29 unicode_words: letters/marks/numbers/
   connector punctuation (underscore joins), with
   MidLetter/MidNumLet apostrophes and MidNum separators
   joining inside a word. *)
let tokenize text =
  if text = "" then []
  else
    let normalized =
      Fs.decode_utf8 text |> List.map deunicode_cp |> String.concat ""
    in
    let lowered =
      Fs.decode_utf8 normalized
      |> List.concat_map Tables.lowercase
    in
    let cps = Array.of_list lowered in
    let n = Array.length cps in
    let category cp = Tables.category_of cp in
    let is_word_cp cp =
      let cat = category cp in
      String.length cat = 2
      && (cat.[0] = 'L' || cat.[0] = 'M' || cat.[0] = 'N'
          || cat = "Pc")
      || cp = 0x200D
    in
    let is_letter cp =
      let cat = category cp in
      String.length cat = 2 && cat.[0] = 'L'
    in
    let is_digit cp = category cp = "Nd" in
    let is_mid cp =
      (* MidLetter / MidNumLetQ / MidNum, the joining set *)
      List.mem cp
        [ 0x27; 0x2019; 0xB7; 0x387; 0x5F3; 0xFE52; 0xFF07;
          0xFF0E; 0x2E; 0x3A; 0x2C; 0x3B; 0x2F ]
    in
    let tokens = ref [] in
    let current = ref [] in
    let flush () =
      if !current <> [] then begin
        let word = Fs.encode_utf8 (List.rev !current) in
        current := [];
        if not (List.mem word stop_words) then
          tokens := stem word :: !tokens
      end
    in
    for i = 0 to n - 1 do
      let cp = cps.(i) in
      if is_word_cp cp then current := cp :: !current
      else if
        is_mid cp && !current <> [] && i + 1 < n
        && is_word_cp cps.(i + 1)
        && ((is_letter (List.hd !current) && is_letter cps.(i + 1))
            || is_digit (List.hd !current) && is_digit cps.(i + 1))
      then current := cp :: !current
      else flush ()
    done;
    flush ();
    List.rev !tokens

type index = {
  entries : search_entry array;
  doc_tokens : string list array;
  avg_doc_len : float;
  (* fxhash token index -> corpus occurrence count *)
  token_frequencies : (int32, int) Hashtbl.t;
}

let build_index entries =
  let entries = Array.of_list entries in
  let doc_tokens =
    Array.map (fun e -> tokenize e.search_text) entries
  in
  let total_len =
    Array.fold_left (fun acc toks -> acc + List.length toks) 0 doc_tokens
  in
  (* EmbedderBuilder::with_fit_to_corpus: empty corpus
     avgdl falls back to 256; otherwise f64 mean cast f32 *)
  let avg_doc_len =
    if Array.length entries = 0 then 256.
    else
      Int32.float_of_bits
        (Int32.bits_of_float
           (float_of_int total_len /. float_of_int (Array.length entries)))
  in
  let token_frequencies = Hashtbl.create 256 in
  Array.iter
    (List.iter (fun tok ->
         let index = token_index tok in
         let n =
           match Hashtbl.find_opt token_frequencies index with
           | Some n -> n
           | None -> 0
         in
         Hashtbl.replace token_frequencies index (n + 1)))
    doc_tokens;
  { entries; doc_tokens; avg_doc_len; token_frequencies }

(* BM25 crate arithmetic (k1=1.2, b=0.75, f32): document
   embedding value per token index from its in-document
   count; idf from the corpus OCCURRENCE count of the
   index; score sums idf*value per query token occurrence
   (duplicates included).  See codex_bm25_scoring.ml for
   the sparse-vector form of the same transcription. *)
let f32 x = Int32.float_of_bits (Int32.bits_of_float x)
let bm25_k1 = f32 1.2
let bm25_b = f32 0.75

let score index query_tokens doc_id =
  let toks = index.doc_tokens.(doc_id) in
  let doc_len = float_of_int (List.length toks) in
  let n_docs = float_of_int (Array.length index.entries) in
  let avg_doc_len =
    if index.avg_doc_len <= 0. then 256. else index.avg_doc_len
  in
  let doc_indices = List.map token_index toks in
  List.fold_left
    (fun acc q ->
      let q_index = token_index q in
      let tf =
        float_of_int
          (List.fold_left
             (fun a t -> if t = q_index then a + 1 else a)
             0 doc_indices)
      in
      if tf = 0. then acc
      else
        let token_frequency =
          float_of_int
            (match Hashtbl.find_opt index.token_frequencies q_index with
             | Some n -> n
             | None -> 0)
        in
        let idf =
          f32
            (log
               (f32
                  (1.
                  +. f32
                       (f32 (n_docs -. token_frequency +. 0.5)
                       /. f32 (token_frequency +. 0.5)))))
        in
        let denominator =
          f32
            (tf
            +. f32
                 (bm25_k1
                 *. f32
                      (f32 (1. -. bm25_b)
                      +. f32 (bm25_b *. f32 (doc_len /. avg_doc_len)))))
        in
        let value =
          f32 (f32 (tf *. f32 (bm25_k1 +. 1.)) /. denominator)
        in
        f32 (acc +. f32 (idf *. value)))
    0. query_tokens

(* Scorer::matches: every document sharing a query index,
   no positive-score filter, score-descending; upstream
   tie order is HashSet-nondeterministic, corpus order is
   the deterministic representative kept here. *)
let search_entries index query =
  let query_tokens = tokenize query in
  if query_tokens = [] || Array.length index.entries = 0 then []
  else
    let query_indices = List.map token_index query_tokens in
    let scored =
      Array.to_list index.entries
      |> List.mapi (fun i entry -> (i, entry))
      |> List.filter (fun (i, _) ->
             List.exists
               (fun tok -> List.mem (token_index tok) query_indices)
               index.doc_tokens.(i))
      |> List.map (fun (i, entry) ->
             (score index query_tokens i, i, entry))
    in
    List.sort
      (fun (s1, i1, _) (s2, i2, _) ->
        if s1 = s2 || s1 <> s1 || s2 <> s2 then compare i1 i2
        else compare s2 s1)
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
