(* cxu-permission plugin: two modes only (prompt /
   autoaccept). Switching persists cli.json
   session.permissions preserving other entries; the TUI
   dispatch_result carries the generic "permission"
   request (toggle resolved once, status carries none);
   the host Permission mode mapping is prompt/autoaccept
   with required requests still prompting. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("check failed: " ^ name)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let run_capture command =
  let channel = Unix.open_process_in command in
  let buffer = Buffer.create 4096 in
  (try
     while true do
       Buffer.add_channel buffer channel 4096
     done
   with End_of_file -> ());
  ignore (Unix.close_process_in channel);
  Buffer.contents buffer

let write_file path text =
  let oc = open_out_bin path in
  output_string oc text;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let buffer = Buffer.create 4096 in
  (try
     while true do
       Buffer.add_channel buffer ic 4096
     done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buffer

let () =
  (* host mode semantics: autoaccept approves non-required
     once, required still prompts, prompt asks *)
  let request required : Permission.request =
    {
      id = "per_test";
      session_id = "ses_test";
      action = "bash";
      resources = [ "ls" ];
      save = None;
      source = None;
      message = None;
      required;
      metadata = [];
      metadata_json = None;
      tool_name = None;
      tool_input = None;
      scope = None;
      files = None;
    }
  in
  check "autoaccept once"
    (Permission.auto_reply ~mode:Permission.Autoaccept
       (request false)
     = Some Permission.Once);
  check "required still prompts"
    (Permission.auto_reply ~mode:Permission.Autoaccept
       (request true)
     = None);
  check "prompt asks"
    (Permission.auto_reply ~mode:Permission.Prompt (request false)
     = None);
  check "mode_of flag wins"
    (Permission.mode_of ~auto:true ~config_mode:Permission.Prompt
     = Permission.Autoaccept);
  (* plugin CLI + tui protocol against an isolated cli.json *)
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      ("cxu-permission-test-" ^ string_of_int (Unix.getpid ()))
  in
  Unix.mkdir dir 0o755;
  let cli_json = Filename.concat dir "cli.json" in
  write_file cli_json
    {|{"theme":{"name":"opencode"},"session":{"tps":true}}|};
  let env = "CXU_PERMISSION_CLI_CONFIG=" ^ cli_json ^ " " in
  let repo =
    let rec go dir depth =
      if Sys.file_exists (Filename.concat dir "dune-project") then dir
      else if depth <= 0 then failwith "repo root not found"
      else go (Filename.dirname dir) (depth - 1)
    in
    go (Sys.getcwd ()) 6
  in
  let plugin = Filename.concat repo "plugins/cxu-permission" in
  ignore (run_capture ("cd " ^ Filename.quote plugin ^ " && ./build.sh"));
  let out =
    run_capture (env ^ plugin ^ "/cxu-permission status")
  in
  check "default ask" (contains out "Ask (prompt)");
  let out = run_capture (env ^ plugin ^ "/cxu-permission full") in
  check "full label" (contains out "Full Access / Safe Bypass");
  let stored = read_file cli_json in
  check "stored autoaccept"
    (contains stored {|"permissions":"autoaccept"|});
  check "theme preserved" (contains stored {|"name":"opencode"|});
  check "session sibling preserved" (contains stored {|"tps":true|});
  (* tui dispatch: toggle twice returns to autoaccept, and
     each dispatch_result permission matches the toast *)
  let input = Filename.concat dir "input.ndjson" in
  write_file input
    ({|{"type":"dispatch","id":"cxu-permission","input":"toggle"}|}
    ^ "\n"
    ^ {|{"type":"dispatch","id":"cxu-permission","input":"toggle"}|}
    ^ "\n"
    ^ {|{"type":"dispatch","id":"cxu-permission-status"}|} ^ "\n"
    ^ {|{"type":"cleanup"}|} ^ "\n");
  let out =
    run_capture (env ^ plugin ^ "/tui < " ^ input)
  in
  check "toggle to prompt" (contains out {|"permission":"prompt"|});
  check "toggle back" (contains out {|"permission":"autoaccept"|});
  check "stored back to autoaccept"
    (contains (read_file cli_json) {|"permissions":"autoaccept"|});
  print_endline "test_cxupermissionplugin ok"
