open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("check failed: " ^ name)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  go 0

let strip_ansi text =
  let buf = Buffer.create (String.length text) in
  let i = ref 0 in
  while !i < String.length text do
    if text.[!i] = '\027' && !i + 1 < String.length text && text.[!i + 1] = '['
    then begin
      i := !i + 2;
      while
        !i < String.length text
        && not (text.[!i] >= '@' && text.[!i] <= '~')
      do
        incr i
      done;
      if !i < String.length text then incr i
    end
    else begin
      Buffer.add_char buf text.[!i];
      incr i
    end
  done;
  Buffer.contents buf

let () =
  (* host key decode: SGR mouse + shift arrows *)
  check "mouse press decode"
    (Mini.decode_keys "\027[<0;10;5M" = [ Mini.Mouse (0, 10, 5, true) ]);
  check "mouse drag decode"
    (Mini.decode_keys "\027[<32;12;5M" = [ Mini.Mouse (32, 12, 5, true) ]);
  check "mouse release decode"
    (Mini.decode_keys "\027[<0;12;5m" = [ Mini.Mouse (0, 12, 5, false) ]);
  check "wheel still wheel"
    (Mini.decode_keys "\027[<64;10;5M" = [ Mini.Wheel_up ]);
  check "shift right decode"
    (Mini.decode_keys "\027[1;2C" = [ Mini.Shift_right ]);
  check "shift up decode" (Mini.decode_keys "\027[1;2A" = [ Mini.Shift_up ]);
  (* compile the codex frontend renderer standalone *)
  let root = Filename.temp_file "par222" "" in
  Sys.remove root;
  Unix.mkdir root 0o755;
  let repo =
    let rec go dir depth =
      if
        Sys.file_exists (Filename.concat dir "lib/plugin_sdk.ml")
        && Sys.file_exists (Filename.concat dir "dune-project")
      then dir
      else if depth = 0 then failwith "repo root not found"
      else go (Filename.dirname dir) (depth - 1)
    in
    go (Sys.getcwd ()) 8
  in
  let shared =
    [
      "ocmini_cmd.ml";
      "ocmini_tools.ml";
      "ocmini_error.ml";
      "muse_common.ml";
      "waterfall_actions.ml";
    ]
  in
  let shared_path file =
    let ocmini = Filename.concat repo ("plugins/ocmini/" ^ file) in
    if Sys.file_exists ocmini then ocmini
    else Filename.concat repo ("plugins/muse-mode/" ^ file)
  in
  let plugin_src = Filename.concat repo "plugins/codex-skin" in
  let command =
    Printf.sprintf
      "cp %s %s %s %s %s %s && cd %s && ocamlopt -thread -o frontend \
       unix.cmxa threads.cmxa json.ml plugin_sdk.ml \
       codex_skin_common.ml %s frontend.ml"
      (Filename.quote (Filename.concat repo "lib/json.ml"))
      (Filename.quote (Filename.concat repo "lib/plugin_sdk.ml"))
      (String.concat " "
         (List.map (fun file -> Filename.quote (shared_path file)) shared))
      (Filename.quote (Filename.concat plugin_src "codex_skin_common.ml"))
      (Filename.quote (Filename.concat plugin_src "frontend.ml"))
      (Filename.quote root) (Filename.quote root)
      (String.concat " " shared)
  in
  check "compile frontend" (Sys.command command = 0);
  match Frontend_plugin.spawn (Filename.concat root "frontend") with
  | None -> failwith "frontend spawn"
  | Some renderer ->
      let settled =
        [
          ("assistant", "alpha beta gamma", "");
          ("assistant", "delta epsilon zeta", "");
          ("assistant", "eta theta iota", "");
          ("assistant", "kappa lambda mu", "");
        ]
      in
      let frame ?(has_older = false) ?(older = []) () =
        match
          Frontend_plugin.frame renderer ~width:80 ~height:16 ~settled
            ~live:[]
            ~state_fields:
              [
                ("input", Json.String "");
                ("model", Json.String "iceman-free");
                ("directory", Json.String "/tmp/proj");
                ("version", Json.String "2.6.6");
                ("running", Json.Bool false);
                ("pending", Json.Number "0");
                ("now", Json.Number "1000.0");
                ("sessionID", Json.String "ses_par222");
                ("hasOlderHistory", Json.Bool has_older);
                ( "olderEntries",
                  Json.Array
                    (List.map
                       (fun (kind, text, detail) ->
                         Json.Object
                           [
                             ("kind", Json.String kind);
                             ("text", Json.String text);
                             ("detail", Json.String detail);
                           ])
                       older) );
              ]
        with
        | None -> failwith "frame"
        | Some frame -> frame
      in
      let footer frame =
        strip_ansi (String.concat "\n" frame.Frontend_plugin.footer)
      in
      let key name = Frontend_plugin.key renderer name in
      let keys names = List.iter (fun name -> ignore (key name)) names in
      ignore (frame ());
      check "pager modal" (key "ctrl+t" = Some "modal");
      ignore (frame ());
      (* --- character selection + vim count --- *)
      keys [ "ctrl+space"; "g" ];
      let f = frame () in
      check "caret status" (contains (footer f) "Select · caret · Ln 1, Col 1");
      keys [ "v"; "5"; "l" ];
      let f = frame () in
      check "char count status" (contains (footer f) "6 chars");
      (match key "y" with
       | Some action ->
           check "char copy" (action = "copy:\226\128\162 alph")
       | None -> failwith "char copy");
      (* word motions w/e/b with count *)
      keys [ "g"; "w" ];
      check "w to alpha" (contains (footer (frame ())) "Col 3");
      keys [ "e" ];
      check "e to alpha end" (contains (footer (frame ())) "Col 7");
      keys [ "b" ];
      check "b back to alpha" (contains (footer (frame ())) "Col 3");
      keys [ "2"; "w" ];
      check "2w to gamma" (contains (footer (frame ())) "Col 14");
      (* yank operator: yw exclusive, yy / 2yy linewise *)
      keys [ "g"; "w" ];
      (match (ignore (key "y"); key "w") with
       | Some action -> if action <> "copy:alpha " then failwith ("yw copy got [" ^ action ^ "]")
       | None -> failwith "yw");
      keys [ "g" ];
      (match (ignore (key "y"); key "y") with
       | Some action ->
           check "yy copy" (contains action "alpha beta gamma")
       | None -> failwith "yy");
      (match (keys [ "2" ]; ignore (key "y"); key "y") with
       | Some action ->
           check "2yy two lines"
             (contains action "alpha beta gamma" && contains action "\n")
       | None -> failwith "2yy");
      (* line mark V + count j *)
      keys [ "g"; "V"; "2"; "j" ];
      check "V span" (contains (footer (frame ())) "3 lines");
      (match key "y" with
       | Some action ->
           check "V copy"
             (contains action "alpha" && contains action "delta")
       | None -> failwith "V copy");
      (* o swaps mark ends *)
      keys [ "g"; "v"; "3"; "l"; "o" ];
      check "o swap caret" (contains (footer (frame ())) "Col 1");
      keys [ "esc" ];
      (* shift+arrow starts a character mark *)
      keys [ "g"; "shift+right"; "shift+right" ];
      check "shift arrow mark" (contains (footer (frame ())) "3 chars");
      keys [ "esc"; "esc" ];
      (* mouse drag selection (body row 1 = first pager line) *)
      ignore (frame ());
      keys [ "mouse:0:3:2:press"; "mouse:32:7:2:press"; "mouse:0:7:2:release" ];
      (match key "y" with
       | Some action -> check "mouse drag copy" (action = "copy:alpha")
       | None -> failwith "mouse drag");
      keys [ "esc" ];
      (* --- search over unloaded older history --- *)
      ignore (frame ~has_older:true ());
      keys [ "/" ];
      List.iter
        (fun c -> ignore (key (String.make 1 c)))
        [ 'n'; 'e'; 'e'; 'd'; 'l'; 'e' ];
      let f = frame ~has_older:true () in
      check "search requests older chunk"
        (f.Frontend_plugin.action = Some "load-older-history"
        && contains (footer f) "Searching earlier history");
      (* chunk without the match: keep scanning automatically *)
      let f =
        frame ~has_older:true
          ~older:[ ("assistant", "ancient history entry", "") ]
          ()
      in
      check "search continues to next chunk"
        (f.Frontend_plugin.action = Some "load-older-history");
      (* chunk with the match: jump to it, loading stops *)
      let f =
        frame ~has_older:false
          ~older:[ ("assistant", "old needle buried here", "") ]
          ()
      in
      check "unloaded match found"
        (contains (footer f) "old needle buried here"
        && contains (footer f) "match "
        && f.Frontend_plugin.action = None);
      (* ctrl+p past the oldest loaded match loads more *)
      keys [ "enter" ];
      ignore (frame ~has_older:true ());
      check "ctrl+p loads older" (key "ctrl+p" = Some "load-older-history");
      let f =
        frame ~has_older:false
          ~older:[ ("assistant", "even older needle", "") ]
          ()
      in
      check "older match after ctrl+p"
        (contains (footer f) "even older needle");
      keys [ "esc" ];
      (* browse at top requests older history *)
      ignore (frame ~has_older:true ());
      keys [ "home" ];
      ignore (frame ~has_older:true ());
      check "browse top loads older" (key "up" = Some "load-older-history");
      check "pager closes" (key "q" = Some "unmodal");
      Frontend_plugin.close renderer;
      print_endline "par222 ok"
