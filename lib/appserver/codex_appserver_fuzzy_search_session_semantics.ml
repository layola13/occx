(* Completeness deepening round 22 (appserver line): executable
   fuzzy-file-search session/reporter semantics for
   app-server/src/fuzzy_file_search.rs (openai/codex 52baeae),
   the 9 suite census entries that stayed Blocked on live session
   streaming.

   Mirrored rules: MATCH_LIMIT=50, worker threads =
   min(available_parallelism, 12) clamped to >=1, grapheme index
   unit.  One-shot search over no roots returns no files; results
   sort by score descending then path ascending and keep their
   match indices.  A session is registered at start, so an update
   issued without waiting for the start response still finds it;
   sessions are independent per id/root set.  update_query is a
   no-op once canceled (stop/drop sets canceled).  The reporter
   drops snapshots when canceled or when the snapshot query is
   stale (not the latest query), sends a blank file list for a
   cleared (empty) query, and drops completion when canceled.
   After completion no further updates are emitted until the
   query is edited again.  Matching is case-insensitive and
   indices count grapheme clusters (a ZWJ emoji sequence is one
   index).  Live filesystem walking stays pending per
   COVERAGE.md.  ococ overlap registered only. *)

let transcribed_modules =
  [
    ("app-server/src/fuzzy_file_search.rs", 286);
    ("app-server/tests/suite/fuzzy_file_search.rs", 621);
  ]

let match_limit = 50
let max_threads = 12

let worker_threads ~cores = max 1 (min cores max_threads)

type match_type = File | Directory

type search_result = {
  root : string;
  path : string;
  match_type : match_type;
  file_name : string;
  score : int;
  indices : int list;
}

let file_name_of_path path =
  match String.rindex_opt path '/' with
  | None -> path
  | Some slash ->
      String.sub path (slash + 1) (String.length path - slash - 1)

(* cmp_by_score_desc_then_path_asc *)
let sort_results results =
  List.sort
    (fun a b ->
      if a.score <> b.score then compare b.score a.score
      else String.compare a.path b.path)
    results

let one_shot_results ~roots results =
  if roots = [] then []
  else
    let sorted = sort_results results in
    let rec take n = function
      | [] -> []
      | _ when n <= 0 -> []
      | head :: tail -> head :: take (n - 1) tail
    in
    take match_limit sorted

(* ---------- grapheme clusters + case-insensitive matching ---------- *)

let decode_utf8 text =
  let n = String.length text in
  let rec loop i acc =
    if i >= n then List.rev acc
    else
      let byte = Char.code text.[i] in
      if byte < 0x80 then loop (i + 1) (byte :: acc)
      else if byte >= 0xF0 && i + 3 < n then
        let cp =
          ((byte land 0x07) lsl 18)
          lor ((Char.code text.[i + 1] land 0x3F) lsl 12)
          lor ((Char.code text.[i + 2] land 0x3F) lsl 6)
          lor (Char.code text.[i + 3] land 0x3F)
        in
        loop (i + 4) (cp :: acc)
      else if byte >= 0xE0 && i + 2 < n then
        let cp =
          ((byte land 0x0F) lsl 12)
          lor ((Char.code text.[i + 1] land 0x3F) lsl 6)
          lor (Char.code text.[i + 2] land 0x3F)
        in
        loop (i + 3) (cp :: acc)
      else if byte >= 0xC0 && i + 1 < n then
        let cp =
          ((byte land 0x1F) lsl 6) lor (Char.code text.[i + 1] land 0x3F)
        in
        loop (i + 2) (cp :: acc)
      else loop (i + 1) (byte :: acc)
  in
  loop 0 []

let is_extend cp =
  (* combining marks, variation selectors, emoji skin tones *)
  (cp >= 0x0300 && cp <= 0x036F)
  || (cp >= 0xFE00 && cp <= 0xFE0F)
  || (cp >= 0x1F3FB && cp <= 0x1F3FF)
  || cp = 0x20E3

(* Split into grapheme clusters (as codepoint lists): extenders
   join the previous cluster, ZWJ joins both sides. *)
let grapheme_clusters text =
  let codepoints = decode_utf8 text in
  let rec loop clusters current join_next = function
    | [] ->
        List.rev
          (match current with [] -> clusters | _ -> List.rev current :: clusters)
    | cp :: rest ->
        if join_next || is_extend cp then
          loop clusters (cp :: current) (cp = 0x200D) rest
        else if cp = 0x200D then
          loop clusters (cp :: current) true rest
        else
          let clusters =
            match current with
            | [] -> clusters
            | _ -> List.rev current :: clusters
          in
          loop clusters [ cp ] false rest
  in
  loop [] [] false codepoints

let grapheme_count text = List.length (grapheme_clusters text)

let fold_case cp =
  if cp >= Char.code 'A' && cp <= Char.code 'Z' then cp + 32 else cp

(* Case-insensitive subsequence match; returns grapheme indices
   of the matched clusters, or None. *)
let match_indices ~query ~path =
  let query_clusters = grapheme_clusters query in
  let path_clusters = grapheme_clusters path in
  let cluster_matches q p =
    match (q, p) with
    | [ qc ], [ pc ] -> fold_case qc = fold_case pc
    | _ -> q = p
  in
  let rec loop qi pi indices = function
    | [] -> if qi >= List.length query_clusters then Some (List.rev indices) else None
    | cluster :: rest ->
        if qi < List.length query_clusters
           && cluster_matches (List.nth query_clusters qi) cluster
        then loop (qi + 1) (pi + 1) (pi :: indices) rest
        else loop qi (pi + 1) indices rest
  in
  if query = "" then Some [] else loop 0 0 [] path_clusters

(* ---------- session registry + reporter ---------- *)

type session = {
  session_id : string;
  roots : string list;
  mutable latest_query : string;
  mutable canceled : bool;
  mutable completed : bool;
}

type registry = { sessions : (string * session) list ref }

let registry_new () = { sessions = ref [] }

(* Registered synchronously at start: an update sent without
   waiting for the start response still resolves. *)
let start_session registry ~session_id ~roots =
  let session =
    {
      session_id;
      roots;
      latest_query = "";
      canceled = false;
      completed = false;
    }
  in
  registry.sessions :=
    (session_id, session)
    :: List.filter (fun (id, _) -> id <> session_id) !(registry.sessions);
  session

let find_session registry session_id =
  List.assoc_opt session_id !(registry.sessions)

let update_query registry ~session_id ~query =
  match find_session registry session_id with
  | None -> Error "fuzzy file search session not found"
  | Some session ->
      if not session.canceled then begin
        session.latest_query <- query;
        (* Editing the query re-arms updates after completion. *)
        session.completed <- false
      end;
      Ok ()

(* Stop removes the session and cancels its reporter. *)
let stop_session registry ~session_id =
  (match find_session registry session_id with
   | Some session -> session.canceled <- true
   | None -> ());
  registry.sessions :=
    List.filter (fun (id, _) -> id <> session_id) !(registry.sessions)

type updated_notification = {
  session_id : string;
  query : string;
  files : search_result list;
}

(* Reporter snapshot gate: canceled, stale-query, and
   post-completion snapshots are dropped; a cleared query sends
   a blank snapshot. *)
let on_snapshot session ~snapshot_query ~matches =
  if session.canceled || session.completed then None
  else if snapshot_query <> session.latest_query then None
  else
    let files =
      if session.latest_query = "" then [] else sort_results matches
    in
    Some
      {
        session_id = session.session_id;
        query = session.latest_query;
        files;
      }

let on_complete session =
  if session.canceled then None
  else begin
    session.completed <- true;
    Some session.session_id
  end
