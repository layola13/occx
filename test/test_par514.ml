(* par514: composer/home rescan vs opencode v2.6.6 (original
   read as text only, never compiled or run: TS routes/home.tsx,
   component/prompt/{index,autocomplete,metadata,move,
   draft-stash,local-attachment}, prompt/{parse,display,content,
   mention,history,stash,frecency,attachment,codec,restore,
   traits,reference-completion,directory-completion,
   directory-recents}, feature-plugins/{home,prompt}/footer.tsx).

   Gap fixed: directory-completion.ts
   directoryAutocompleteResultValue strips leading slashes and
   backslashes from basename + "/" before prepending the search
   prefix, so a POSIX subdirectory whose name starts with a
   backslash completes without it (a lone backslash collapses to the
   prefix alone).  The port kept the backslashes in the /cd
   completion value/display, though directory_matches already
   stripped them for matching and the server path must keep the
   real name.  The rest pins neighbouring directory-completion
   edges probed in this lane. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par514: " ^ name)

let () =
  let dir = Filename.temp_file "par514" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  List.iter
    (fun name -> Unix.mkdir (Filename.concat dir name) 0o755)
    [ "\\foo"; "\\\\baz"; "\\"; "\\.hidden"; "plain" ];
  Unix.mkdir (Filename.concat dir "plain/\\inner") 0o755;
  let candidates =
    { Tui_input.no_candidates with directory_root = dir }
  in
  let options query =
    let options, failed = Tui_input.directory_options candidates query in
    check "directory search did not fail" (not failed);
    options
  in
  let values query =
    List.map (fun (o : Tui_input.completion_option) -> o.value) (options query)
  in
  (* empty leaf: backslash-led names complete stripped, the lone
     backslash collapses to the empty prefix, \.hidden stays
     hidden like any dot directory *)
  let empty = values "" in
  check "backslash name stripped" (List.mem "foo/" empty);
  check "double backslash name stripped" (List.mem "baz/" empty);
  check "lone backslash collapses to prefix" (List.mem "" empty);
  check "plain name kept" (List.mem "plain/" empty);
  check "backslash dot directory hidden"
    (not (List.mem ".hidden/" empty)
    && not (List.mem "\\.hidden/" empty));
  check "no value keeps a leading backslash"
    (List.for_all
       (fun value -> value = "" || value.[0] <> '\\')
       empty);
  (* the server path still names the real directory *)
  check "server path keeps real name"
    (List.exists
       (fun (o : Tui_input.completion_option) ->
         o.value = "foo/"
         && o.server_path = Some (Filename.concat dir "\\foo"))
       (options ""));
  (* a dot leaf query surfaces the backslash dot directory,
     still stripped *)
  check "backslash dot directory for dot query"
    (values ".h" = [ ".hidden/" ]);
  (* under a typed prefix the strip applies to the leaf only:
     exact row first, then the stripped inner directory *)
  check "prefixed backslash inner stripped"
    (values "plain/" = [ "plain/"; "plain/inner/" ]);
  (* a leaf query with no trailing slash gets no exact row *)
  check "no exact row for leaf query" (values "plai" = [ "plain/" ]);

  (* directory-completion.ts directoryAutocompleteMatches: the
     same leading-separator strip decides matching *)
  check "matches strips backslash dot"
    (not (Tui_input.directory_matches "\\.hidden" "")
    && Tui_input.directory_matches "\\.hidden" ".h");
  check "matches strips mixed separators"
    (Tui_input.directory_matches "\\\\/Src" "sr");
  check "matches lone backslash empty query"
    (Tui_input.directory_matches "\\" "");
  (* directoryAutocompleteSearch shapes around the fix *)
  check "search double slash absolute"
    (let directory, prefix, leaf =
       Tui_input.directory_search ~root:"/proj" ~home:"/home/u" "//etc"
     in
     prefix = "//" && leaf = "etc"
     && Tui_input.normalize_posix_path directory = "/");
  check "search tilde user is relative"
    (Tui_input.directory_search ~root:"/proj" ~home:"/home/u" "~root"
    = ("/proj", "", "~root"));
  check "search dotdot leaf"
    (Tui_input.directory_search ~root:"/proj/app" ~home:"/home/u" "../x"
    = ("/proj/app/../", "../", "x"))
