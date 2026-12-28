open Ocaml_opencode_lib

(* par250: @mention completion / attachment / image paste parity
   vs upstream v2.6.6 (prompt_input parse/attach, autocomplete,
   paste). *)

let assert_true name cond =
  if not cond then failwith ("assert failed: " ^ name)

let temp_dir () =
  let dir = Filename.temp_file "par250" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  dir

let write path content =
  let oc = open_out_bin path in
  output_string oc content;
  close_out oc

let sparse path size =
  let fd = Unix.openfile path [ Unix.O_WRONLY; Unix.O_CREAT ] 0o644 in
  ignore (Unix.lseek fd (size - 1) Unix.SEEK_SET);
  ignore (Unix.write fd (Bytes.of_string "x") 0 1);
  Unix.close fd

let mention name path : Tui_input.mention =
  {
    kind = Tui_input.File;
    name;
    start = 0;
    stop = String.length name + 1;
    text = "@" ^ name;
    path;
  }

let () =
  let dir = temp_dir () in
  (* --- parseFileLineRange: JS double fields (par318), #0- is
     line 0 --- *)
  let range input = (Tui_util.parse_file_line_range input).line_range in
  assert_true "single line" (range "a.ts#7" = Some (7., Some 7.));
  assert_true "open range" (range "a.ts#7-" = Some (7., None));
  assert_true "zero open is line 0" (range "a.ts#0-" = Some (0., Some 0.));
  assert_true "backward range opens" (range "a.ts#9-3" = Some (9., None));
  assert_true "huge is a JS double, no crash"
    (range "a.ts#99999999999999999999999" = Some (1e23, Some 1e23));
  assert_true "huge end is a JS double"
    (range "a.ts#1-99999999999999999999999" = Some (1., Some 1e23));
  (* mention uri: &end= whenever the range has an end *)
  assert_true "single-line uri carries end"
    (Prompt_attach.mention_uri (mention "a.ts#7" (Some "/p/a.ts"))
     = "file:///p/a.ts?start=7&end=7");
  assert_true "open uri omits end"
    (Prompt_attach.mention_uri (mention "a.ts#7-" (Some "/p/a.ts"))
     = "file:///p/a.ts?start=7");
  assert_true "zero uri"
    (Prompt_attach.mention_uri (mention "a.ts#0-" (Some "/p/a.ts"))
     = "file:///p/a.ts?start=0&end=0");
  (* --- pathToFileURL encode set + resolve --- *)
  assert_true "url keeps sub-delims"
    (Prompt_attach.file_url_of_path "/p/a+b@c!d[e].ts"
     = "file:///p/a+b@c!d[e].ts");
  assert_true "url encodes space hash backslash"
    (Prompt_attach.file_url_of_path "/p/a b#1.ts"
     = "file:///p/a%20b%231.ts"
    && Prompt_attach.file_url_of_path "/p/a\\b" = "file:///p/a%5Cb");
  assert_true "url resolves dot segments, keeps trailing slash"
    (Prompt_attach.file_url_of_path "/p/./x/../a/" = "file:///p/a/");
  assert_true "windows url resolves"
    (Prompt_attach.file_url_of_path "C:/p/x/../a/" = "file:///C:/p/a/");
  assert_true "unc url"
    (Prompt_attach.file_url_of_path "\\\\srv\\share\\a.ts"
     = "file://srv/share/a.ts");
  (* --- extension semantics --- *)
  assert_true "dotfile has no extension"
    (Prompt_attach.mime_of_path "/p/.png" = None
    && Prompt_attach.mime_of_path "/p/.hidden.png" = Some "image/png"
    && Prompt_attach.mime_of_path "/p/a.png/" = Some "image/png"
    && Prompt_attach.mime_of_path "/p.d/a" = None);
  (* --- normalizePastedFilepath file:// host rules --- *)
  assert_true "localhost file url"
    (Prompt_attach.normalize_filepath "file://localhost/p/a%20b.png"
     = "/p/a b.png");
  assert_true "foreign host stays pasted text"
    (Prompt_attach.normalize_filepath "file://host/share/a.png"
     = "file://host/share/a.png");
  assert_true "localhost prefix is not a host strip"
    (Prompt_attach.normalize_filepath "file://localhostfoo/a.png"
     = "file://localhostfoo/a.png");
  assert_true "query and fragment are not path"
    (Prompt_attach.normalize_filepath "file:///p/a.png?x=1#frag"
     = "/p/a.png");
  assert_true "encoded separator rejected"
    (Prompt_attach.normalize_filepath "file:///p/a%2Fb.png"
     = "file:///p/a%2Fb.png");
  assert_true "malformed escape rejected"
    (Prompt_attach.normalize_filepath "file:///p/a%zz.png"
     = "file:///p/a%zz.png");
  assert_true "wsl drive single path"
    (Prompt_attach.normalize_filepath "C:\\Users\\me\\a.png"
     = "/mnt/c/Users/me/a.png");
  assert_true "backslash before newline is not an escape"
    (Prompt_attach.normalize_filepath "a\\\nb" = "a\\\nb"
    && Prompt_attach.normalize_filepath "a\\ b" = "a b");
  (* --- parsePastedFilepaths --- *)
  assert_true "comment lines of a file list skipped"
    (Prompt_attach.parse_filepaths
       "# copied from finder\nfile:///p/a.png\n# note\nfile:///p/b.png"
     = [ "/p/a.png"; "/p/b.png" ]);
  assert_true "hash paths without file url stay"
    (Prompt_attach.parse_filepaths "#a.png b.png" = [ "#a.png"; "b.png" ]);
  assert_true "list entries get no wsl mapping"
    (Prompt_attach.parse_filepaths "'C:\\a\\b c.png' /p/d.png"
     = [ "C:\\a\\b c.png"; "/p/d.png" ]);
  assert_true "vertical tab separates"
    (Prompt_attach.parse_filepaths "/p/a.png\x0b/p/b.png"
     = [ "/p/a.png"; "/p/b.png" ]);
  let paths count =
    List.init count (fun i -> Printf.sprintf "/%d.png" i)
    |> String.concat " "
  in
  assert_true "32 paths ok"
    (List.length (Prompt_attach.parse_filepaths (paths 32)) = 32);
  assert_true "33 paths empty"
    (Prompt_attach.parse_filepaths (paths 33) = []);
  (* --- may_attach --- *)
  assert_true "may attach single"
    (Prompt_attach.may_attach "/p/a.png"
    && not (Prompt_attach.may_attach "/p/a.txt")
    && not (Prompt_attach.may_attach "https://x/a.png")
    && not (Prompt_attach.may_attach "/p/a.mp4")
    && Prompt_attach.may_attach ~video:true "/p/a.mp4");
  assert_true "may attach list all-or-nothing"
    (Prompt_attach.may_attach "/p/a.png /p/b.pdf"
    && not (Prompt_attach.may_attach "/p/a.png hello"));
  (* --- SVG: empty rejected, lossy decode --- *)
  let svg = Filename.concat dir "icon.svg" in
  write svg "";
  assert_true "empty svg stays text"
    (Prompt_attach.resolve_pasted svg = None);
  write svg "<svg>\xff</svg>";
  (match Prompt_attach.resolve_pasted svg with
   | Some [ Prompt_attach.Svg_text { content; _ } ] ->
       assert_true "svg lossy" (content = "<svg>\xef\xbf\xbd</svg>")
   | _ -> assert_true "svg resolves" false);
  (* --- oversized video: first crossing decides --- *)
  let big_png = Filename.concat dir "big.png" in
  sparse big_png (21 * 1024 * 1024);
  let big_mp4 = Filename.concat dir "big.mp4" in
  sparse big_mp4 (21 * 1024 * 1024);
  let small_mp4 = Filename.concat dir "small.mp4" in
  write small_mp4 "x";
  assert_true "png crosses first, no warning"
    (Prompt_attach.oversized_video (big_png ^ " " ^ big_mp4) = None);
  assert_true "video crosses first, warned"
    (Prompt_attach.oversized_video (big_mp4 ^ " " ^ big_png)
     = Some big_mp4);
  assert_true "cumulative crossing on video"
    (Prompt_attach.oversized_video (small_mp4 ^ " " ^ big_mp4)
     = Some big_mp4);
  (* --- label: digits only, file video newline guard --- *)
  let chip label uri : Tui_input.file_chip =
    { uri; name = None; description = None; path = None; server = None; label; start = 0; stop = 0 }
  in
  assert_true "non-digit label number ignored"
    (Prompt_attach.label_for
       [ chip "[Image 1_0]" "data:image/png;base64,a" ]
       "data:image/png;base64,b"
     = Some "[Image 1]");
  assert_true "label past highest"
    (Prompt_attach.label_for
       [ chip "[Image 3]" "data:image/png;base64,a" ]
       "data:image/png;base64,b"
     = Some "[Image 4]");
  assert_true "file video with newline is not a video label"
    (Prompt_attach.label_for [] "file:///p/a.mp4\n" = None
    && Prompt_attach.label_for [] "file:///p/a.mp4" = Some "[Video 1]");
  (* --- unreadable kept names --- *)
  let gone : Tui_input.file_chip =
    {
      uri = "file:///p/gone.png";
      name = Some "gone.png";
      description = None;
      path = Some (Filename.concat dir "gone.png");
      server = None;
      label = "[Image 1]";
      start = 0;
      stop = 9;
    }
  in
  assert_true "unreadable named"
    (Prompt_attach.unreadable_names [ gone ] = [ "gone.png" ]);
  (* --- command sort is localeCompare --- *)
  let options = Tui_slash.completion_options () in
  let displays =
    List.map
      (fun (o : Tui_input.completion_option) -> String.trim o.display)
      options
  in
  let sorted = List.sort Fuzzy.locale_compare displays in
  assert_true "commands locale sorted" (displays = sorted);
  print_endline "test_par250 ok"
