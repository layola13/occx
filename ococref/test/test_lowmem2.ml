(* lowmem2: audit checks for the absorbed --mem tiers.
   Streamed catalog decode must equal the text path byte for byte,
   the snapshot filter must drop providers, malformed streams must
   fall back (None), and tier helpers must cohere. *)

open Ocaml_opencode_lib

let check name cond =
  if not cond then failwith ("FAIL " ^ name)
  else Printf.printf "ok %s\n%!" name

let catalog_text =
  {|{"alpha":{"id":"alpha","name":"Alpha","env":["ALPHA_KEY"],"npm":"@ai-sdk/openai-compatible","api":"https://127.0.0.1/v1","models":{"a-1":{"id":"a-1","name":"A One","release_date":"2025-03-01","tool_call":true,"cost":{"input":1,"output":2},"limit":{"context":32000,"output":4096}},"a-2":{"id":"a-2","name":"A Two","release_date":"2025-04-01","tool_call":false,"cost":{"input":3,"output":4},"limit":{"context":64000,"output":8192}}}},"beta":{"id":"beta","name":"Beta","env":["BETA_KEY"],"npm":"@ai-sdk/openai-compatible","api":"https://127.0.0.1/v1","models":{"b-1":{"id":"b-1","name":"B One","release_date":"2025-03-01","tool_call":true,"cost":{"input":1,"output":2},"limit":{"context":32000,"output":4096}}}}}|}

let with_channel text f =
  let tmp = Filename.temp_file "lowmem2" ".json" in
  let oc = open_out_bin tmp in
  output_string oc text;
  close_out oc;
  let ic = open_in_bin tmp in
  let r = f ic in
  close_in_noerr ic;
  Sys.remove tmp;
  r

let () =
  let text_catalog =
    match Models_catalog.decode_catalog_text catalog_text with
    | Ok c -> c
    | Error _ -> failwith "text decode failed"
  in
  check "text decode two providers" (List.length text_catalog = 2);
  let streamed =
    with_channel catalog_text Models_catalog.decode_catalog_channel
  in
  (match streamed with
  | Some c ->
      check "stream decode two providers" (List.length c = 2);
      check "stream decode byte-identical to text"
        (Models_catalog.catalog_to_json_string c
         = Models_catalog.catalog_to_json_string text_catalog)
  | None -> check "stream decode succeeds" false);
  (* snapshot filter (--mem 32): only usable providers survive *)
  Models_catalog.snapshot_filter :=
    Some (fun (s : Models_catalog.snapshot) -> s.provider.id = "beta");
  let filtered =
    with_channel catalog_text Models_catalog.decode_catalog_channel
  in
  Models_catalog.snapshot_filter := None;
  (match filtered with
  | Some [ s ] -> check "snapshot filter keeps beta only" (s.provider.id = "beta")
  | _ -> check "snapshot filter shape" false);
  (* malformed stream falls back *)
  check "truncated stream is None"
    (with_channel {|{"alpha":{"id":"alpha"|} Models_catalog.decode_catalog_channel
     = None);
  check "comment stream is None"
    (with_channel {|{/*x*/"alpha":{}}|} Models_catalog.decode_catalog_channel
     = None);
  check "non-object stream is None"
    (with_channel {|[]|} Models_catalog.decode_catalog_channel = None);
  (* cache-base array stream round-trips *)
  let base = Models_catalog.catalog_to_json_string text_catalog in
  (match with_channel base Models_catalog.catalog_of_json_channel with
  | Some c ->
      check "catalog_of_json_channel byte-identical"
        (Models_catalog.catalog_to_json_string c = base)
  | None -> check "catalog_of_json_channel succeeds" false);
  check "catalog_of_json_channel malformed is None"
    (with_channel {|[{"info":{}}]|} Models_catalog.catalog_of_json_channel
     = None);
  (* sharer shares across calls (per-provider decode) *)
  let share = Hashcons_obj.sharer () in
  let a = Hashcons_obj.share_with share [ "text"; "image" ] in
  let b = Hashcons_obj.share_with share [ "text"; "image" ] in
  check "sharer merges across calls" (a == b);
  (* tier helpers cohere whatever tier this machine picks *)
  let name = Gc_policy.tier_name () in
  check "tier name known"
    (List.mem name [ "full"; "128"; "64"; "32"; "16" ]);
  check "tight implies low_mem"
    (not (Gc_policy.tight ()) || Gc_policy.low_mem ());
  check "minimal implies tight"
    (not (Gc_policy.minimal_ui ()) || Gc_policy.tight ());
  check "by_tier picks the tier value"
    (Gc_policy.by_tier ~full:0 ~t128:128 ~t64:64 ~t32:32 ~t16:16 ()
     = (match name with
        | "full" -> 0
        | "128" -> 128
        | "64" -> 64
        | "32" -> 32
        | _ -> 16));
  print_endline "test_lowmem2 ok"
