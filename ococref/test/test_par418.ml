(* par418: composer/home scan vs opencode v2.6.6
   (prompt/directory-recents.ts, component/prompt/
   autocomplete.tsx options; read as text only).

   - Directory recents are edited in place: an entry with a
     string directory but a missing or non-number usedAt still
     lists (usedAt reads as 0, ties keep stored order), and a
     touch/remove of another directory keeps entries the list
     cannot read, their extra fields, other projects, extra
     top-level fields, and key order. Touch caps the raw list
     at 10, malformed entries included.
   - An exact @alias query lists every reference row the alias
     names when references repeat a name, not just the first. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par418: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

let mkdir_p path =
  let rec go dir =
    if dir <> "" && dir <> "." && dir <> "/" && not (Sys.file_exists dir)
    then begin
      go (Filename.dirname dir);
      try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ()
    end
  in
  go path

let write_file path text =
  mkdir_p (Filename.dirname path);
  let channel = open_out_bin path in
  output_string channel text;
  close_out channel

let read_file path =
  let channel = open_in_bin path in
  let text = really_input_string channel (in_channel_length channel) in
  close_in channel;
  text

let pos_of text needle =
  let rec go i =
    if i + String.length needle > String.length text then -1
    else if String.sub text i (String.length needle) = needle then i
    else go (i + 1)
  in
  go 0

let opt ?server_path ~display value =
  Tui_input.completion_option ?server_path ~is_directory:true
    ~kind:Tui_input.OReference ~display value

let () =
  (* --- exact @alias lists every same-named reference --- *)
  let candidates =
    {
      Tui_input.no_candidates with
      references =
        [
          opt ~server_path:"/refs/one" ~display:"@docs" "docs";
          opt ~server_path:"/refs/two" ~display:"@docs" "docs";
          opt ~server_path:"/refs/other" ~display:"@other" "other";
        ];
    }
  in
  let s =
    Tui_input.refresh_autocomplete (Tui_input.of_text "@docs") candidates
  in
  check "exact alias keeps both rows"
    (match s.Tui_input.autocomplete with
     | Some ac ->
         List.map
           (fun (o : Tui_input.completion_option) -> o.server_path)
           ac.options
         = [ Some "/refs/one"; Some "/refs/two" ]
     | None -> false);

  (* --- directory recents edit the stored value in place --- *)
  let root =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par418-%d" (Unix.getpid ()))
  in
  let state_dir = Filename.concat root "state" in
  mkdir_p state_dir;
  Unix.putenv "XDG_STATE_HOME" state_dir;
  let path = Tui_wiring.directory_recents_path () in
  (* Platform.Paths may cache; only assert when the path lands
     under our temp state (par274 precedent) *)
  if contains path state_dir then begin
    write_file path
      {|{"extra":true,"projects":{"other":[{"directory":"/keep","usedAt":5}],"proj":[{"directory":"/old","usedAt":100},{"directory":"/no-time"},{"directory":"/bad-time","usedAt":"x"},{"usedAt":999},{"directory":42,"usedAt":888},{"directory":"/new","usedAt":200,"note":"hi"}]}}|};
    check "missing/non-number usedAt lists as 0, ties stable"
      (Tui_wiring.directory_recents_list "proj"
       = [ "/new"; "/old"; "/no-time"; "/bad-time" ]);
    Tui_wiring.directory_recents_touch "proj" "/fresh";
    let text = read_file path in
    check "touch keeps extra top-level field" (contains text {|"extra":true|});
    check "touch keeps other project" (contains text {|"/keep"|});
    check "touch keeps unreadable entries"
      (contains text {|{"usedAt":999}|}
       && contains text {|{"directory":42,"usedAt":888}|});
    check "touch keeps entry extra fields" (contains text {|"note":"hi"|});
    check "project order kept, touched project not moved first"
      (pos_of text {|"other"|} < pos_of text {|"proj"|});
    check "top-level order kept"
      (pos_of text {|"extra"|} < pos_of text {|"projects"|});
    check "list after touch"
      (Tui_wiring.directory_recents_list "proj"
       = [ "/fresh"; "/new"; "/old"; "/no-time"; "/bad-time" ]);
    Tui_wiring.directory_recents_remove "proj" "/old";
    let text = read_file path in
    check "remove keeps unreadable entries"
      (contains text {|{"usedAt":999}|}
       && contains text {|"extra":true|}
       && contains text {|"/keep"|});
    check "list after remove"
      (Tui_wiring.directory_recents_list "proj"
       = [ "/fresh"; "/new"; "/no-time"; "/bad-time" ]);
    (* a new project appends after the existing ones *)
    Tui_wiring.directory_recents_touch "third" "/t";
    let text = read_file path in
    check "new project appended"
      (pos_of text {|"other"|} < pos_of text {|"proj"|}
       && pos_of text {|"proj"|} < pos_of text {|"third"|});
    (* the cap counts raw entries, malformed ones included *)
    write_file path
      {|{"projects":{"proj":[{"usedAt":1},{"directory":"/a","usedAt":2},{"directory":"/b","usedAt":3},{"directory":"/c","usedAt":4},{"directory":"/d","usedAt":5},{"directory":"/e","usedAt":6},{"directory":"/f","usedAt":7},{"directory":"/g","usedAt":8},{"directory":"/h","usedAt":9},{"directory":"/i","usedAt":10},{"directory":"/j","usedAt":11},{"directory":"/k","usedAt":12}]}}|};
    Tui_wiring.directory_recents_touch "proj" "/fresh";
    (match Json.parse (read_file path) with
     | Ok json -> (
         match Json.find "projects" json with
         | Some (Json.Object projects) -> (
             match List.assoc_opt "proj" projects with
             | Some (Json.Array items) ->
                 check "touch caps raw entries at 10"
                   (List.length items = 10
                    && contains (read_file path) {|{"usedAt":1}|})
             | _ -> check "touch caps raw entries at 10" false)
         | _ -> check "touch caps raw entries at 10" false)
     | Error _ -> check "touch caps raw entries at 10" false);
    (* a non-object projects value resets, other fields stay *)
    write_file path {|{"extra":1,"projects":5}|};
    Tui_wiring.directory_recents_touch "proj" "/fresh";
    let text = read_file path in
    check "non-object projects resets, extra field stays"
      (contains text {|"extra":1|}
       && Tui_wiring.directory_recents_list "proj" = [ "/fresh" ])
  end;
  print_endline "par418 ok"
