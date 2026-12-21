(* prompt rail (cxu ChatFloorRail semantics): compile the codex
   frontend, drive it over NDJSON, assert Prompts floors +
   click jump, Scheduled (n) / Requests counts, collapse
   shrink, and vertical-only header drag with persisted
   offset. Register in test/dune (names ...) at integration. *)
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
    if text.[!i] = '\027' && !i + 1 < String.length text
       && text.[!i + 1] = '['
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

let write_file path text =
  let oc = open_out path in
  output_string oc text;
  close_out oc

let () =
  let root = Filename.temp_file "promptrail" "" in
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
    [ "ocmini_cmd.ml"; "ocmini_tools.ml"; "ocmini_error.ml";
      "muse_common.ml"; "waterfall_actions.ml" ]
  in
  let shared_path file =
    let a = Filename.concat repo ("plugins/ocmini/" ^ file) in
    if Sys.file_exists a then a
    else Filename.concat repo ("plugins/muse-mode/" ^ file)
  in
  let dir = Filename.concat root "codex-skin" in
  Unix.mkdir dir 0o755;
  let command =
    Printf.sprintf
      "cp %s %s %s %s %s %s && cd %s && ocamlopt -thread -o frontend unix.cmxa threads.cmxa json.ml plugin_sdk.ml codex_skin_common.ml %s frontend.ml"
      (Filename.quote (Filename.concat repo "lib/json.ml"))
      (Filename.quote (Filename.concat repo "lib/plugin_sdk.ml"))
      (String.concat " "
         (List.map (fun f -> Filename.quote (shared_path f)) shared))
      (Filename.quote
         (Filename.concat repo "plugins/codex-skin/codex_skin_common.ml"))
      (Filename.quote
         (Filename.concat repo "plugins/codex-skin/frontend.ml"))
      (Filename.quote dir) (Filename.quote dir)
      (String.concat " " shared)
  in
  check "compile frontend" (Sys.command command = 0);
  (* isolated HOME with a scheduled-task store *)
  let home = Filename.concat root "home" in
  let config = Filename.concat home ".config/opencode" in
  ignore (Sys.command ("mkdir -p " ^ Filename.quote config));
  write_file
    (Filename.concat config "codex-scheduled-tasks.json")
    "[{\"name\":\"daily\",\"kind\":\"task\",\"enabled\":true,\
     \"schedule\":{\"kind\":\"every\",\"seconds\":3600},\"runCount\":2},\
     {\"name\":\"pat\",\"kind\":\"patrol\",\"enabled\":false,\
     \"schedule\":{\"kind\":\"expression\",\"expression\":\"0 9 * * *\",\
     \"timezone\":\"Asia/Shanghai\"}}]";
  Unix.putenv "HOME" home;
  Unix.putenv "XDG_CONFIG_HOME" (Filename.concat home ".config");
  let frontend = Filename.concat dir "frontend" in
  let ic, oc = Unix.open_process frontend in
  let send line =
    output_string oc (line ^ "\n");
    flush oc;
    strip_ansi (input_line ic)
  in
  ignore (send "{}");
  let entries =
    List.init 5 (fun i ->
        let n = i + 1 in
        Printf.sprintf
          "{\"kind\":\"user\",\"text\":\"prompt number %d hello\",\"detail\":\"\"},\
           {\"kind\":\"assistant\",\"text\":\"answer %d\",\"detail\":\"\"}"
          n n)
    |> String.concat ","
  in
  let frame settled =
    send
      (Printf.sprintf
         "{\"type\":\"frame\",\"width\":100,\"height\":30,\
          \"settled\":[%s],\"live\":[],\"running\":true,\"model\":\"m\",\
          \"provider\":\"prov\",\"directory\":\"/tmp\",\"version\":\"2.6.6\",\
          \"input\":\"\",\"cursor\":0,\"sessionID\":\"s1\",\
          \"pendingTexts\":[{\"text\":\"queued one\",\"delivery\":\"queue\"}],\
          \"now\":1000.0}"
         settled)
  in
  ignore (frame entries);
  check "ctrl+l modal"
    (contains (send "{\"type\":\"key\",\"key\":\"ctrl+l\"}") "modal");
  let rail = frame "" in
  check "prompts tab" (contains rail "Prompts");
  check "scheduled count" (contains rail "Scheduled (2)");
  check "requests count" (contains rail "Requests 2");
  check "floor 1" (contains rail "1. prompt number 1");
  check "floor 5" (contains rail "5. prompt number 5");
  (* click floor 1 (screen row 3 at offset 0) -> jump to top *)
  ignore (send "{\"type\":\"key\",\"key\":\"mouse:0:80:3:press\"}");
  ignore (send "{\"type\":\"key\",\"key\":\"mouse:0:80:3:release\"}");
  let jumped = frame "" in
  check "jumped" (contains jumped "prompt number 1 hello");
  (* vertical-only drag: x swings wildly, only dy counts *)
  ignore (send "{\"type\":\"key\",\"key\":\"mouse:0:70:1:press\"}");
  ignore (send "{\"type\":\"key\",\"key\":\"mouse:32:10:4:press\"}");
  ignore (send "{\"type\":\"key\",\"key\":\"mouse:0:10:4:release\"}");
  ignore (frame "");
  let prefs =
    let ic = open_in (Filename.concat config "codex-prompt-rail.json") in
    let text = really_input_string ic (in_channel_length ic) in
    close_in ic;
    text
  in
  check "offset persisted" (contains prefs "\"offset\":3");
  (* live (current turn) user prompt is a floor too *)
  let live_frame =
    send
      "{\"type\":\"frame\",\"width\":100,\"height\":30,\
       \"settled\":[],\"live\":[{\"kind\":\"user\",\"text\":\"live prompt six\",\"detail\":\"\"}],\
       \"running\":true,\"model\":\"m\",\"provider\":\"prov\",\
       \"directory\":\"/tmp\",\"version\":\"2.6.6\",\"input\":\"\",\
       \"cursor\":0,\"sessionID\":\"s1\",\"pendingTexts\":[],\"now\":1000.0}"
  in
  check "live floor" (contains live_frame "6. live prompt six");
  (* tab to scheduled, then collapse shrink *)
  ignore (send "{\"type\":\"key\",\"key\":\"tab\"}");
  let scheduled = frame "" in
  check "scheduled row" (contains scheduled "daily");
  check "scheduled label" (contains scheduled "every 3600s");
  (* j/wheel on scheduled scrolls the list, clamped at the end *)
  ignore (send "{\"type\":\"key\",\"key\":\"j\"}");
  ignore (send "{\"type\":\"key\",\"key\":\"wheel-down\"}");
  let scheduled2 = frame "" in
  check "scheduled scroll clamped" (contains scheduled2 "daily");
  ignore (send "{\"type\":\"key\",\"key\":\"c\"}");
  let collapsed = frame "" in
  check "collapsed hides tabs" (not (contains collapsed "Prompts"));
  ignore (Unix.close_process (ic, oc));
  print_endline "test_promptrail: ok"
