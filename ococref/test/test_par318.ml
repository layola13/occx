open Ocaml_opencode_lib

(* par318 composer/home/prompt scan vs opencode v2.6.6
   (packages/tui/src/prompt/parse.ts, component/prompt/
   autocomplete.tsx createFilePart/expandDirectory,
   component/prompt/draft-stash.ts + index.tsx onCleanup/onMount,
   prompt/history.tsx appendPrompt):
   - parseFileLineRange fields are JS doubles (Number), not
     saturating integers; the mention filename prints them with
     String(), and the file uri carries searchParams-encoded
     exponent forms.
   - a tab draft is {prompt, cursor} only, stashed only when the
     text is non-empty and consumed on restore: the remounted
     composer is normal-mode with fresh undo/history-index/
     autocomplete, and an empty composer drops the old entry.
   - expandDirectory trimEnd()s the value before appending "/".
   - appendPrompt leaves the blank-line separator behind a
     draft even when the restored text is empty. *)

let check name cond = if not cond then failwith ("par318: " ^ name)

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
  (* --- JS double line ranges --- *)
  let range input = (Tui_util.parse_file_line_range input).line_range in
  check "past u32 stays" (range "a.ts#5000000000" = Some (5e9, Some 5e9));
  check "huge prints as double" (range "a.ts#999999999999999999999" = Some (1e21, Some 1e21));
  check "backward huge opens" (range "a.ts#999999999999999999999-1" = Some (1e21, None));
  check "uri past u32"
    (Prompt_attach.mention_uri (mention "a.ts#5000000000" (Some "/p/a.ts"))
     = "file:///p/a.ts?start=5000000000&end=5000000000");
  check "uri exponent encoded"
    (Prompt_attach.mention_uri (mention "a.ts#999999999999999999999" (Some "/p/a.ts"))
     = "file:///p/a.ts?start=1e%2B21&end=1e%2B21");
  check "uri printed exponent name"
    (Prompt_attach.mention_uri (mention "a.ts#1e+21" (Some "/p/a.ts"))
     = "file:///p/a.ts?start=1e%2B21&end=1e%2B21");
  check "uri printed exponent open"
    (Prompt_attach.mention_uri (mention "a.ts#1.5e+21-" (Some "/p/a.ts"))
     = "file:///p/a.ts?start=1.5e%2B21");
  check "uri printed infinity"
    (Prompt_attach.mention_uri (mention "a.ts#Infinity" (Some "/p/a.ts"))
     = "file:///p/a.ts?start=Infinity&end=Infinity");
  (* autocomplete option value carries the printed suffix *)
  let state =
    Tui_input.of_text "@a.ts#999999999999999999999"
  in
  let candidates =
    {
      Tui_input.no_candidates with
      files =
        [
          Tui_input.completion_option ~kind:Tui_input.OFile
            ~display:"a.ts" "a.ts";
        ];
    }
  in
  let state = Tui_input.refresh_autocomplete state candidates in
  check "option value exponent suffix"
    (match state.autocomplete with
     | Some ac ->
         List.exists
           (fun (o : Tui_input.completion_option) -> o.value = "a.ts#1e+21")
           ac.options
     | None -> false);

  (* --- expandDirectory trimEnd --- *)
  let expand mode value =
    let text = match mode with Tui_input.Directory -> "/cd x" | _ -> "@x" in
    let base = Tui_input.of_text text in
    let opt =
      Tui_input.completion_option ~kind:Tui_input.OFile ~is_directory:true
        ~display:value value
    in
    let ac : Tui_input.autocomplete =
      {
        mode;
        index = (match mode with Tui_input.Directory -> 4 | _ -> 0);
        query = "x";
        options = [ opt ];
        selected = 0;
        failed = false;
        confirming = None;
      }
    in
    let state, _ =
      Tui_input.autocomplete_complete { base with autocomplete = Some ac }
    in
    state.text
  in
  check "directory expand trims trailing space"
    (expand Tui_input.Directory "~/my dir " = "/cd ~/my dir/");
  check "directory expand trims NBSP"
    (expand Tui_input.Directory "~/dir\xc2\xa0" = "/cd ~/dir/");
  check "reference expand trims trailing space"
    (expand Tui_input.Reference "src " = "@src/");
  check "reference expand keeps inner space"
    (expand Tui_input.Reference "my dir" = "@my dir/");

  (* --- appendPrompt separator --- *)
  check "append empty restored" (Tui_feature.append_prompt "draft" "" = "draft\n\n");
  check "append empty draft" (Tui_feature.append_prompt "" "restored" = "restored");
  check "append both" (Tui_feature.append_prompt "draft" "restored" = "draft\n\nrestored");

  (* --- tab draft stash/restore --- *)
  let make session =
    let tui =
      Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
        ~directory:"/tmp/proj" ~color_enabled:false session
    in
    Tui_app.create ~width:120 ~height:36 tui
  in
  let a = Session.create_new ~title:"Par318 A" () in
  let b = Session.create_new ~title:"Par318 B" () in
  let state = make a in
  (* shell draft with undo/selection/history-index/autocomplete *)
  let input =
    {
      state.Tui_app.input with
      Tui_input.text = "ls -la";
      cursor = 2;
      anchor = Some 0;
      mode = Tui_input.Shell;
      history_index = -1;
      undo =
        [
          {
            Tui_input.snap_text = "ls";
            snap_cursor = 2;
            snap_pasted = [];
            snap_mentions = [];
            snap_files = [];
          };
        ];
    }
  in
  let state = { state with Tui_app.input } in
  let state = Tui_app.switch_session state b in
  check "other tab fresh" (state.input.text = "" && state.input.mode = Tui_input.Normal);
  let state = Tui_app.switch_session state a in
  check "draft text restored" (state.input.text = "ls -la");
  check "draft cursor restored" (state.input.cursor = 2);
  check "draft mode normal" (state.input.mode = Tui_input.Normal);
  check "draft undo fresh" (state.input.undo = [] && state.input.redo = []);
  check "draft selection dropped" (state.input.anchor = None);
  check "draft history index reset" (state.input.history_index = 0);
  check "draft autocomplete closed" (state.input.autocomplete = None);
  (* clearing the composer then leaving drops the entry: coming
     back must not resurrect the consumed draft *)
  let state =
    {
      state with
      Tui_app.input = { state.input with Tui_input.text = ""; cursor = 0 };
    }
  in
  let state = Tui_app.switch_session state b in
  let state = Tui_app.switch_session state a in
  check "empty composer stashes nothing" (state.input.text = "");
  print_endline "par318 ok"
