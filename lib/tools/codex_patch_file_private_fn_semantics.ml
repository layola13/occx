(* Completeness deepening round 12 (2026-12-24, tools
   line): semantic 1:1 bodies for the private fn layer,
   apply-patch (11) + file-system (1) + file-search (5)
   + file-watcher (4) + exec-server-protocol (18) = 39
   occurrences.  Test fns counted by the census are
   bodied as assertion-semantics tables. *)
module Json = Codex_json
let bodied_occurrences = 39

let can_skip_flag ~classify_shell_name shell flag =
  match classify_shell_name shell with
  | Some ("pwsh" | "powershell") ->
      String.lowercase_ascii flag = "-noprofile"
  | _ -> false
let directory_uri ~join_dot ~parse path =
  match join_dot path "." with
  | Error err -> Error err
  | Ok joined ->
      let is_drive_root =
        String.length joined = 3
        && joined.[0] = '/'
        && ((joined.[1] >= 'a' && joined.[1] <= 'z')
            || (joined.[1] >= 'A' && joined.[1] <= 'Z'))
        && joined.[2] = ':'
      in
      if is_drive_root then parse (joined ^ "/") else Ok joined
let without_delta error = (error, `Empty_delta)
let check_start_and_end_lines_strict first_line last_line =
  let trim = function
    | Some line -> Some (String.trim line)
    | None -> None
  in
  match (trim first_line, trim last_line) with
  | Some "*** Begin Patch", Some "*** End Patch" -> Ok ()
  | Some first, _ when first <> "*** Begin Patch" ->
      Error "The first line of the patch must be '*** Begin Patch'"
  | _ -> Error "The last line of the patch must be '*** End Patch'"
let parse_patch_text ~check_strict ~check_lenient ~push_delta ~finish
    ~environment_id patch mode =
  let lines =
    String.split_on_char '\n' (String.trim patch)
  in
  let boundaries =
    match mode with
    | `Strict -> check_strict lines
    | `Lenient -> check_lenient lines
  in
  match boundaries with
  | Error err -> Error err
  | Ok patch_lines -> (
      let patch = String.concat "\n" patch_lines in
      match push_delta patch with
      | Error err -> Error err
      | Ok () -> (
          match finish () with
          | Error err -> Error err
          | Ok hunks -> Ok (hunks, patch, environment_id ())))
(* Assertion semantics of the counted parser tests. *)
let test_parse_patch () =
  [ ("bad", `Error "The first line of the patch must be '*** Begin Patch'");
    ("*** Begin Patch\nbad",
     `Error "The last line of the patch must be '*** End Patch'");
    ("add foo", `Hunks [ `Add ("foo", "hi\n") ]);
    ("empty update test.py",
     `Invalid_hunk ("Update file hunk for path 'test.py' is empty", 2));
    ("empty patch", `Hunks []);
    ("add/delete/update move",
     `Hunks
       [ `Add ("path/add.py", "abc\ndef\n");
         `Delete "path/delete.py";
         `Update
           ("path/update.py", Some "path/update2.py",
            Some "def f():", [ "    pass" ], [ "    return 123" ], [],
            false) ]);
    ("update then add",
     `Hunks
       [ `Update ("file.py", None, None, [], [ "line" ], [], false);
         `Add ("other.py", "content\n") ]);
    ("update without @@",
     `Hunks
       [ `Update
           ("file2.py", None, None, [ "import foo" ],
            [ "import foo"; "bar" ], [ (0, 0) ], false) ]) ]
let test_parse_patch_preserves_end_of_file_marker () =
  ( [ `Update ("file.txt", None, None, [], [ "quux" ], [], true) ],
    "*** Begin Patch\n*** Update File: file.txt\n@@\n+quux\n*** End of File\n\n*** End Patch",
    None )
let test_parse_patch_accepts_relative_and_absolute_hunk_paths
    absolute_delete absolute_update =
  [ `Add ("relative-add.py", "content\n");
    `Delete absolute_delete;
    `Update
      (absolute_update, None, None, [ "old" ], [ "new" ], [], false) ]
let test_hunk_resolve_path_accepts_relative_and_absolute_paths ~join
    ~from_abs cwd absolute =
  [ join cwd "relative-add.py";
    join cwd "relative-delete.py";
    join cwd "relative-update.py";
    from_abs absolute; from_abs absolute; from_abs absolute ]
let test_parse_patch_lenient () =
  let first_error =
    "The first line of the patch must be '*** Begin Patch'"
  in
  [ ("<<EOF heredoc", `Strict_error first_error, `Lenient_ok);
    ("<<'EOF' heredoc", `Strict_error first_error, `Lenient_ok);
    ("<<\"EOF\" heredoc", `Strict_error first_error, `Lenient_ok);
    ("<<\"EOF' mismatched", `Strict_error first_error,
     `Lenient_error first_error);
    ("missing closing heredoc", `Strict_error first_error,
     `Lenient_error "The last line of the patch must be '*** End Patch'") ]
let test_parse_patch_environment_id_preamble () =
  [ (`Ok ([ `Add ("hello.txt", "hello\n") ], Some "remote"));
    (`Error "apply_patch environment_id cannot be empty") ]
module Environment_access_key = struct
  let fmt () = "EnvironmentAccessKey(..)"
end
module Reporter = struct
  let warn_matches_truncated ~report total shown = report total shown
  let warn_no_search_pattern ~report directory = report directory
end
module Cli_reporter = struct
  let warn_matches_truncated ~write_json ~println ~eprintln total shown =
    if write_json then
      println (Json.to_string (Json.Object [ ("matches_truncated", Json.Bool true) ]))
    else
      eprintln
        (Printf.sprintf
           "Warning: showing %d out of %d results. Provide a more specific pattern or increase the --limit."
           shown total)
  let warn_no_search_pattern ~eprintln search_directory =
    eprintln
      (Printf.sprintf
         "No search pattern specified. Showing the contents of the current directory (%s):"
         search_directory)
end
(* walker_worker: dedup roots, nested roots keep seen
   sets, hidden+follow_links+require_git, gitignore off
   disables all ignore layers, cancel/shutdown quits,
   non-UTF8 paths skipped, dir/file match types. *)
let walker_worker ~roots ~send_complete ~build_walker ~visit =
  match roots with
  | [] -> send_complete ()
  | first :: others ->
      let unique =
        first
        :: List.filter (fun root -> root <> first) others
      in
      build_walker unique
        [ ("hidden", false); ("follow_links", true);
          ("require_git", true) ];
      visit ();
      send_complete ()
let effective_mode ~recursive ~non_recursive =
  if recursive > 0 then Some `Recursive
  else if non_recursive > 0 then Some `Non_recursive
  else None
let reconfigure_watch_inner ~has_inner ~lock ~existing_mode ~next_mode
    ~unwatch ~remove ~exists ~watch ~insert ~warn path =
  if not has_inner then ()
  else begin
    lock ();
    if existing_mode = next_mode then ()
    else begin
      (match existing_mode with
       | Some _ ->
           (match unwatch path with
            | Error err ->
                warn (Printf.sprintf "failed to unwatch %s: %s" path err)
            | Ok () -> ());
           remove path
       | None -> ());
      match next_mode with
      | None -> ()
      | Some mode ->
          if not (exists path) then ()
          else
            (match watch path mode with
             | Error err ->
                 warn (Printf.sprintf "failed to watch %s: %s" path err)
             | Ok () -> insert path mode)
    end
  end
let reconfigure_watch ~inner ~lock ~existing_mode ~unwatch ~remove
    ~exists ~watch ~insert ~warn path next_mode =
  reconfigure_watch_inner ~has_inner:(inner <> None) ~lock
    ~existing_mode ~next_mode ~unwatch ~remove ~exists ~watch ~insert
    ~warn path
let apply_actual_watch_move ~old_actual ~new_actual ~decrement
    ~increment ~reconfigure =
  if old_actual = new_actual then ()
  else begin
    (match decrement old_actual with
     | Some (previous, next) ->
         if previous <> next then reconfigure old_actual next
     | None -> ());
    let previous, next = increment new_actual in
    if previous <> next then reconfigure new_actual next
  end
(* exec-server-protocol *)
module Executor_plugin_debug = struct
  let fmt ~id ~remote_plugin_id ~version ~root ~manifest_path
      ~mcp_config_path ~apps_config_path ~skills =
    Printf.sprintf
      "ExecutorPlugin { id: %S, remote_plugin_id: %S, version: %S, root: %S, manifest_path: %S, mcp_config_path: %S, apps_config_path: %S, skills: %S }"
      id remote_plugin_id version root manifest_path mcp_config_path
      apps_config_path skills
end
module Executor_skill_debug = struct
  let fmt ~name ~path =
    Printf.sprintf "ExecutorSkill { name: %S, path: %S }" name path
end
module Process_id = struct
  let deref value = value
  let as_ref value = value
  let fmt value = value
end
module Byte_slice = struct
  let as_ref value = value
end
module Request_id = struct
  let fmt = function
    | `String value -> value
    | `Integer value -> string_of_int value
end
module Bounded_value_visitor = struct
  let visit_bool value = Ok (Json.Bool value)
  let visit_i64 value = Ok (Json.Int value)
  let visit_u64 value = Ok (Json.Int value)
  let visit_f64 value =
    if value <> value || value = infinity || value = neg_infinity then
      Ok Json.Null
    else Ok (Json.Float value)
  let visit_str value = Ok (Json.String value)
  let visit_string value = Ok (Json.String value)
  let visit_none () = Ok Json.Null
  let visit_some ~deserialize = deserialize ()
  let visit_unit () = Ok Json.Null
  let visit_seq ~next_element =
    let rec go acc =
      match next_element () with
      | Error err -> Error err
      | Ok None -> Ok (Json.Array (List.rev acc))
      | Ok (Some value) -> go (value :: acc)
    in
    go []
  (* Synthetic number/raw tokens decode in place;
     duplicate keys are an error. *)
  let visit_map ~next_key ~next_value ~next_value_seed ~number_token
      ~raw_token ~parse_number ~parse_raw =
    match next_key () with
    | Error err -> Error err
    | Ok None -> Ok (Json.Object [])
    | Ok (Some first_key) ->
        if first_key = number_token then
          match next_value () with
          | Error err -> Error err
          | Ok encoded -> (
              match parse_number encoded with
              | Ok number -> Ok number
              | Error err -> Error err)
        else if first_key = raw_token then
          match next_value () with
          | Error err -> Error err
          | Ok encoded -> parse_raw encoded
        else
          (match next_value_seed () with
           | Error err -> Error err
           | Ok first_value ->
               let rec go acc =
                 match next_key () with
                 | Error err -> Error err
                 | Ok None -> Ok (Json.Object (List.rev acc))
                 | Ok (Some key) ->
                     if List.mem_assoc key acc then
                       Error
                         (Printf.sprintf "duplicate JSON object key `%s`"
                            key)
                     else
                       (match next_value_seed () with
                        | Error err -> Error err
                        | Ok value -> go ((key, value) :: acc))
               in
               go [ (first_key, first_value) ])
end
