(* par422: composer/home scan vs opencode v2.6.6 (read as text
   only).

   - autocomplete.tsx triggerDestructive + options memo (cli-rs
     autocomplete destructive refreshes): removing a directory
     recent recomputes the /cd options, so a searched directory
     the recent had deduped away returns as its own row in
     searched order, and duplicate recent rows all go; the
     selection clamp is against the old option count.
   - prompt/part.ts expandPastedTextPlaceholders: indexOf("",
     cursor) is the cursor, so a pasted part whose source text
     is "" still inserts its text at the cursor when copying.
   - prompt/frecency.tsx calculateFrecency: a string frequency /
     lastOpen coerces with JS Number -- unsigned 0x/0b/0o
     literals parse in their radix, while "1_000", "0x1p4" and
     "-0x10" are NaN. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par422: " ^ name)

let mkdir_p path =
  let rec go dir =
    if dir <> "" && dir <> "." && dir <> "/" && not (Sys.file_exists dir)
    then begin
      go (Filename.dirname dir);
      try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ()
    end
  in
  go path

let option_values state =
  match state.Tui_input.autocomplete with
  | Some ac ->
      List.map (fun (o : Tui_input.completion_option) -> o.value) ac.options
  | None -> []

let () =
  let root =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par422-%d" (Unix.getpid ()))
  in
  mkdir_p (Filename.concat root "a");
  mkdir_p (Filename.concat root "b");
  Unix.putenv "HOME" (Filename.concat root "home");
  Unix.putenv "XDG_STATE_HOME" (Filename.concat root "state");

  (* --- destructive recent removal refreshes the options --- *)
  let recent_b = Filename.concat root "b" in
  let candidates =
    {
      Tui_input.no_candidates with
      directory_root = root;
      directory_recents = [ recent_b ];
    }
  in
  let s =
    Tui_input.refresh_autocomplete (Tui_input.of_text "/cd ") candidates
  in
  check "recent dedups the searched row"
    (match s.Tui_input.autocomplete with
     | Some ac ->
         List.map
           (fun (o : Tui_input.completion_option) -> o.description)
           ac.options
         = [ Some "recent"; None ]
         && option_values s = [ recent_b; "a/" ]
     | None -> false);
  let s, action = Tui_input.step_with_candidates s candidates Tui_input.Ctrl_d in
  check "first ctrl+d only arms"
    (action = Tui_input.Continue
     && match s.Tui_input.autocomplete with
        | Some ac -> ac.confirming = Some recent_b
        | None -> false);
  let s, action = Tui_input.step_with_candidates s candidates Tui_input.Ctrl_d in
  check "second ctrl+d removes the recent"
    (action = Tui_input.Remove_directory_recent recent_b);
  check "searched row returns in searched order"
    (option_values s = [ "a/"; "b/" ]
     && match s.Tui_input.autocomplete with
        | Some ac ->
            ac.selected = 0 && ac.confirming = None
            && List.for_all
                 (fun (o : Tui_input.completion_option) ->
                   o.description = None)
                 ac.options
        | None -> false);

  (* duplicate recent rows all go; selection clamps to old count - 2 *)
  let candidates =
    { candidates with directory_recents = [ recent_b; recent_b ] }
  in
  let s =
    Tui_input.refresh_autocomplete (Tui_input.of_text "/cd ") candidates
  in
  let s, _ = Tui_input.step_with_candidates s candidates Tui_input.Ctrl_n in
  let s, _ = Tui_input.step_with_candidates s candidates Tui_input.Ctrl_d in
  let s, action = Tui_input.step_with_candidates s candidates Tui_input.Ctrl_d in
  check "duplicate recents removed together"
    (action = Tui_input.Remove_directory_recent recent_b
     && option_values s = [ "a/"; "b/" ]
     && match s.Tui_input.autocomplete with
        | Some ac -> ac.selected = 1
        | None -> false);

  (* --- empty-label pasted part expands at the cursor on copy --- *)
  let session =
    Session.create_new ~projectID:"par422"
      ~location:{ Session.directory = root; workspaceID = None }
      ()
  in
  let tui =
    Tui.create ~agent:"build" ~model:"some-model" ~provider:"opencode"
      ~directory:root ~color_enabled:false session
  in
  let state = Tui_app.create ~width:80 ~height:24 tui in
  let with_pasted pasted =
    {
      state with
      Tui_app.input = { state.Tui_app.input with Tui_input.pasted };
    }
  in
  let state =
    with_pasted
      [
        { Tui_input.text = "PASTED"; label = ""; start = 2; stop = 2 };
        {
          Tui_input.text = "X";
          label = "[Pasted ~2 lines]";
          start = 5;
          stop = 23;
        };
      ]
  in
  check "empty label inserts at cursor, labelled part still expands"
    (Tui_app.expand_pasted_labels state "ab [Pasted ~2 lines] cd"
     = "PASTEDab X cd");
  let state =
    with_pasted
      [
        { Tui_input.text = "1"; label = ""; start = 0; stop = 0 };
        { Tui_input.text = "2"; label = ""; start = 0; stop = 0 };
      ]
  in
  check "two empty labels insert in order at the same cursor"
    (Tui_app.expand_pasted_labels state "ab" = "12ab");

  (* --- frecency string fields coerce with JS Number --- *)
  let entries =
    Prompt_attach.parse_frecency
      (String.concat "\n"
         [
           {|{"path":"/bin","frequency":"0b101","lastOpen":"0o17"}|};
           {|{"path":"/oct","frequency":"0o17","lastOpen":0}|};
           {|{"path":"/arr","frequency":["0b11"],"lastOpen":0}|};
           {|{"path":"/under","frequency":"1_000","lastOpen":0}|};
           {|{"path":"/hexfloat","frequency":"0x1p4","lastOpen":0}|};
           {|{"path":"/signedhex","frequency":"-0x10","lastOpen":0}|};
           {|{"path":"/dec","frequency":" 5.e1 ","lastOpen":".5e2"}|};
           "";
         ])
  in
  let frequency path =
    match
      List.find_opt
        (fun (e : Prompt_attach.frecency_entry) -> e.frecency_path = path)
        entries
    with
    | Some entry -> entry.frequency
    | None -> Float.nan
  in
  check "binary frequency and octal lastOpen"
    (frequency "/bin" = 5.
     && Prompt_attach.frecency_score entries ~now_ms:15. "/bin" = 5.);
  check "octal frequency" (frequency "/oct" = 15.);
  check "array frequency joins then parses" (frequency "/arr" = 3.);
  check "underscore frequency is NaN" (Float.is_nan (frequency "/under"));
  check "hex-float frequency is NaN" (Float.is_nan (frequency "/hexfloat"));
  check "signed hex frequency is NaN"
    (Float.is_nan (frequency "/signedhex"));
  check "decimal grammar keeps 5.e1 and .5e2"
    (frequency "/dec" = 50.
     && Prompt_attach.frecency_score entries ~now_ms:50. "/dec" = 50.);
  print_endline "par422 ok"
