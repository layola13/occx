(* BM25 score precision (tools side).
   Upstream: bm25 crate 2.3.2 (Cargo.toml workspace pin) as
   used by core/src/tools/handlers/tool_search.rs
   (EmbedderBuilder::with_fit_to_corpus(Language::English),
   Scorer), tools/src/tool_search.rs.
   Fix round 9: transcribed from the crate's embedder.rs /
   scorer.rs (docs.rs source; the 2.3.2 doctest scores are
   identical to 2.2.0).  The earlier sparse-dot model was
   wrong in four ways:
   - embed() emits one entry per token OCCURRENCE (duplicate
     indices preserved), each value computed from the total
     in-document frequency of that index;
   - token identity is the fxhash32 index (fxhash 0.2.1,
     SEED32 = low half of SEED64, write32 u32 chunks then
     per-byte remainder, Rust str Hash 0xff terminator), so
     distinct tokens colliding on the index merge;
   - Scorer token_frequencies counts OCCURRENCES across the
     corpus (upsert iterates embedding indices), not
     document frequency, and idf uses that count;
   - score_ iterates query indices including duplicates
     (query values are ignored), adding idf * first matching
     document value per occurrence; matches() returns every
     document sharing a query index with NO score>0 filter
     (negative/NaN idf scores are returned), sorted by
     score descending via stable sort over a HashSet of
     relevant ids -- upstream tie order is therefore
     HashSet-iteration nondeterministic, and the corpus-order
     tie-break here is a deterministic representative of
     that equivalence class, not a deviation.
   avgdl fit: total token count / corpus size in f64 cast
   to f32; empty corpus and avgdl<=0 embed fall back to
   256.0.  Arithmetic is f32 throughout; every intermediate
   is rounded to f32 here.
   ococ reuse: tokenizer/stemmer/stop-words transcribed in
   codex_tool_search.ml are reused; ococ has no BM25. *)

module Search = Codex_tool_search

(* f32 rounding via bit round-trip. *)
let f32 x = Int32.float_of_bits (Int32.bits_of_float x)

(* Crate parameters are f32 values, not f64 1.2/0.75. *)
let k1 = f32 1.2
let b = f32 0.75

let fallback_avgdl = 256.0

(* fxhash 0.2.1 hash32 token index, defined with the
   tokenizer in Codex_tool_search (verified against the
   crate doctest indices there). *)
let token_index = Search.token_index

type sparse_vector = (string * float) list

type embedder = {
  doc_count : int;
  avg_doc_len : float;
  (* fxhash token index -> total occurrences in corpus *)
  token_frequencies : (int32 * int) list;
}

(* Fit to corpus: avgdl over tokenized documents (empty
   corpus falls back to 256), token frequencies count
   every occurrence, keyed by fxhash index. *)
let fit corpus_tokens =
  let doc_count = List.length corpus_tokens in
  let total_len =
    List.fold_left (fun acc toks -> acc + List.length toks) 0 corpus_tokens
  in
  let avg_doc_len =
    if doc_count = 0 then fallback_avgdl
    else f32 (float_of_int total_len /. float_of_int doc_count)
  in
  let token_frequencies =
    List.fold_left
      (fun acc toks ->
        List.fold_left
          (fun acc token ->
            let index = token_index token in
            let count =
              match List.assoc_opt index acc with
              | Some n -> n
              | None -> 0
            in
            (index, count + 1)
            :: List.filter (fun (i, _) -> i <> index) acc)
          acc toks)
      [] corpus_tokens
  in
  { doc_count; avg_doc_len; token_frequencies }

let idf_of_index embedder index =
  let token_frequency =
    match List.assoc_opt index embedder.token_frequencies with
    | Some n -> float_of_int n
    | None -> 0.
  in
  let numerator =
    f32 (float_of_int embedder.doc_count -. token_frequency +. 0.5)
  in
  let denominator = f32 (token_frequency +. 0.5) in
  f32 (log (f32 (1. +. f32 (numerator /. denominator))))

let idf embedder term = idf_of_index embedder (token_index term)

(* Embedder::embed: one entry per token occurrence, in
   token order; the value for an index uses its total
   count within this text.  avgdl<=0 falls back to 256. *)
let embed embedder tokens =
  let avgdl =
    if embedder.avg_doc_len <= 0. then fallback_avgdl
    else embedder.avg_doc_len
  in
  let indices = List.map token_index tokens in
  let doc_len = float_of_int (List.length tokens) in
  List.map2
    (fun token index ->
      let token_frequency =
        float_of_int
          (List.fold_left
             (fun acc other -> if other = index then acc + 1 else acc)
             0 indices)
      in
      let numerator = f32 (token_frequency *. f32 (k1 +. 1.)) in
      let denominator =
        f32
          (token_frequency
          +. f32
               (k1
               *. f32
                    (f32 (1. -. b)
                    +. f32 (b *. f32 (doc_len /. avgdl)))))
      in
      (token, f32 (numerator /. denominator)))
    tokens indices

let embed_document = embed
let embed_query = embed

(* Scorer::score_: per query token occurrence (duplicates
   included, query values ignored), idf(index) times the
   first document entry with that index, f32 accumulation
   in query order. *)
let score embedder ~document_tokens ~query_tokens =
  let document = embed embedder document_tokens in
  let document_by_index =
    List.map2
      (fun token (_, value) -> (token_index token, value))
      document_tokens document
  in
  List.fold_left
    (fun acc token ->
      let index = token_index token in
      let value =
        match List.assoc_opt index document_by_index with
        | Some value -> value
        | None -> 0.
      in
      f32 (acc +. f32 (idf_of_index embedder index *. value)))
    0. query_tokens

(* Scorer::matches: documents sharing at least one query
   index (inverted index), scored as above, NO positive
   filter, score-descending stable sort; upstream feeds
   the sort from a HashSet so tie order is nondeterministic
   there -- corpus order is kept here.  [limit] is the
   handler-side take, not a crate parameter. *)
let matches embedder corpus_tokens query_tokens ~limit =
  let query_indices = List.map token_index query_tokens in
  if query_indices = [] || corpus_tokens = [] then []
  else
    corpus_tokens
    |> List.mapi (fun index tokens -> (tokens, index))
    |> List.filter (fun (tokens, _) ->
           List.exists
             (fun token -> List.mem (token_index token) query_indices)
             tokens)
    |> List.map (fun (tokens, index) ->
           ( score embedder ~document_tokens:tokens
               ~query_tokens,
             index ))
    |> List.sort (fun (s1, i1) (s2, i2) ->
           (* partial_cmp NaN -> Equal upstream *)
           if s1 = s2 || s1 <> s1 || s2 <> s2 then compare i1 i2
           else compare s2 s1)
    |> (fun scored ->
         match limit with
         | None -> scored
         | Some limit -> List.filteri (fun i _ -> i < limit) scored)

(* Text-level convenience over the transcribed tokenizer. *)
let fit_texts texts = fit (List.map Search.tokenize texts)

let matches_texts texts query ~limit =
  let corpus_tokens = List.map Search.tokenize texts in
  let embedder = fit corpus_tokens in
  matches embedder corpus_tokens (Search.tokenize query) ~limit

(* Builder parameter validation: k1 must be non-negative, b
   within [0,1]; defaults above otherwise.  (The crate
   builder itself does not validate; this is the
   transcribed guard surface.) *)
let validate_params ~k1_value ~b_value =
  if k1_value < 0. then Error "bm25 k1 must be non-negative"
  else if b_value < 0. || b_value > 1. then
    Error "bm25 b must be within [0, 1]"
  else Ok ()
