(* BM25 score precision (tools side).
   Upstream: bm25 crate 2.3.2 (Cargo.toml workspace pin) as
   used by core/src/tools/handlers/tool_search.rs
   (EmbedderBuilder::with_fit_to_corpus(Language::English),
   Scorer), tools/src/tool_search.rs.
   The crate embeds documents and queries as weighted sparse
   vectors and scores by dot product:
     document weight(term) = tf*(k1+1) /
       (tf + k1*(1 - b + b*dl/avgdl)),  k1=1.2, b=0.75
     query weight(term)    = idf(term)
       = ln(1 + (N - df + 0.5)/(df + 0.5))
     score = sum over shared terms of doc_weight*query_weight
   Arithmetic in the crate is f32; this module rounds every
   intermediate to f32 so tie-level scores match, and keeps
   the sparse-vector shape (unique terms, first-occurrence
   order) that determines summation order.
   ococ reuse: tokenizer/stemmer/stop-words already
   transcribed in codex_tool_search.ml are reused; ococ has
   no BM25. *)

module Search = Codex_tool_search

(* f32 rounding via bit round-trip. *)
let f32 x = Int32.float_of_bits (Int32.bits_of_float x)

(* Crate parameters are f32 values, not f64 1.2/0.75. *)
let k1 = f32 1.2
let b = f32 0.75

type sparse_vector = (string * float) list

type embedder = {
  doc_count : int;
  avg_doc_len : float;
  doc_freq : (string * int) list;
}

let unique_in_order tokens =
  List.fold_left
    (fun acc tok -> if List.mem tok acc then acc else acc @ [ tok ])
    [] tokens

let term_freq tokens term =
  List.fold_left (fun acc tok -> if tok = term then acc + 1 else acc) 0
    tokens

(* Fit to corpus: avgdl over tokenized documents (empty corpus
   avgdl is 0 and every score is 0), df over unique terms. *)
let fit corpus_tokens =
  let doc_count = List.length corpus_tokens in
  let total_len =
    List.fold_left (fun acc toks -> acc + List.length toks) 0 corpus_tokens
  in
  let avg_doc_len =
    if doc_count = 0 then 0.
    else f32 (float_of_int total_len /. float_of_int doc_count)
  in
  let doc_freq =
    List.fold_left
      (fun acc toks ->
        List.fold_left
          (fun acc term ->
            let count =
              match List.assoc_opt term acc with
              | Some n -> n
              | None -> 0
            in
            (term, count + 1)
            :: List.filter (fun (t, _) -> t <> term) acc)
          acc (unique_in_order toks))
      [] corpus_tokens
  in
  { doc_count; avg_doc_len; doc_freq }

let idf embedder term =
  let df =
    match List.assoc_opt term embedder.doc_freq with
    | Some n -> float_of_int n
    | None -> 0.
  in
  let n = float_of_int embedder.doc_count in
  f32 (log (f32 (1. +. f32 ((n -. df +. 0.5) /. (df +. 0.5)))))

(* Document embedding: one entry per unique term, weight is
   the saturated tf factor (idf lives on the query side). *)
let embed_document embedder tokens =
  let doc_len = float_of_int (List.length tokens) in
  if embedder.avg_doc_len = 0. then []
  else
    unique_in_order tokens
    |> List.map (fun term ->
           let tf = float_of_int (term_freq tokens term) in
           let denominator =
             f32
               (tf
               +. f32
                    (k1
                    *. f32
                         (1. -. b
                         +. f32 (b *. f32 (doc_len /. embedder.avg_doc_len)))))
           in
           (term, f32 (f32 (tf *. f32 (k1 +. 1.)) /. denominator)))

(* Query embedding: duplicate terms collapse, weight is idf;
   terms unseen in the corpus still embed (df=0 idf) but match
   no document. *)
let embed_query embedder tokens =
  unique_in_order tokens
  |> List.map (fun term -> (term, idf embedder term))

(* Dot product in query-term order, f32 accumulation. *)
let score_vectors document query =
  List.fold_left
    (fun acc (term, query_weight) ->
      match List.assoc_opt term document with
      | None -> acc
      | Some doc_weight -> f32 (acc +. f32 (doc_weight *. query_weight)))
    0. query

let score embedder ~document_tokens ~query_tokens =
  score_vectors
    (embed_document embedder document_tokens)
    (embed_query embedder query_tokens)

(* Scorer::matches: score-descending, positive scores only,
   ties keep corpus (insertion) order, optional limit. *)
let matches embedder corpus_tokens query_tokens ~limit =
  let query = embed_query embedder query_tokens in
  if query = [] || corpus_tokens = [] then []
  else
    corpus_tokens
    |> List.mapi (fun index tokens ->
           (score_vectors (embed_document embedder tokens) query, index))
    |> List.filter (fun (score, _) -> score > 0.)
    |> List.sort (fun (s1, i1) (s2, i2) ->
           if s1 <> s2 then compare s2 s1 else compare i1 i2)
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
   within [0,1]; defaults above otherwise. *)
let validate_params ~k1_value ~b_value =
  if k1_value < 0. then Error "bm25 k1 must be non-negative"
  else if b_value < 0. || b_value > 1. then
    Error "bm25 b must be within [0, 1]"
  else Ok ()
