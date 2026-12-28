(* Upstream unit-test surface, fifth round (tools line):
   shell-command crate clusters not yet pinned --
   bash.rs (23), command_safety/is_dangerous_command.rs (7)
   and powershell.rs (9) -- semantic 1:1 only against the
   production bodies in this partition (direct text lowering
   in Codex_shell_parse_command_body / Codex_tree_sitter /
   Codex_shell_literal_command_scan; no host CST is bound).
   Assertions are upstream-verbatim in semantics; a failure
   means the production body deviates, not the assertion.
   One forced-rm script fixture in the reference tree is
   truncated/redacted and cannot reproduce its upstream
   assertion from the given input; it is registered in
   DIFFERENTIAL_SCAN_VERDICTS.md, not fake-pinned here.
   Resident wiring probes for the round-5 registry fixes
   (apply_patch escalated no-follow, v2 multi-agent registry
   handlers, exec hook payload dispatch) live at the end. *)

module Parse = Codex_tools.Codex_shell_parse_command_body
module Ts = Codex_tools.Codex_tree_sitter
module Assembly = Codex_tools.Codex_tool_registry_assembly
module Handlers = Codex_tools.Codex_multi_agent_handlers
module Agents = Codex_tools.Codex_multi_agents
module Json = Codex_tools.Codex_json

let total = ref 0
let failures = ref 0

let check name condition =
  incr total;
  if not condition then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let parse_seq = Parse.parse_shell_script_into_commands_direct
let parse_lc = Parse.parse_shell_lc_plain_commands_direct

let dangerous command =
  Ts.dangerous_command_match_direct ~host:Ts.default_dangerous_rule_host
    command

(* ================= bash.rs (23, pure semantic) ================= *)

let () =
  check "upstream bash accepts_single_simple_command"
    (parse_seq "ls -1" = Some [ [ "ls"; "-1" ] ]);
  check "upstream bash accepts_multiple_commands_with_allowed_operators"
    (parse_seq "ls && pwd; echo 'hi there' | wc -l"
     = Some [ [ "ls" ]; [ "pwd" ]; [ "echo"; "hi there" ]; [ "wc"; "-l" ] ]);
  check "upstream bash extracts_double_and_single_quoted_strings"
    (parse_seq "echo \"hello world\"" = Some [ [ "echo"; "hello world" ] ]
     && parse_seq "echo 'hi there'" = Some [ [ "echo"; "hi there" ] ]);
  check "upstream bash accepts_double_quoted_strings_with_newlines"
    (parse_seq "git commit -m \"line1\nline2\""
     = Some [ [ "git"; "commit"; "-m"; "line1\nline2" ] ]);
  check "upstream bash accepts_mixed_quote_concatenation"
    (parse_seq "echo \"/usr\"'/'\"local\"/bin"
     = Some [ [ "echo"; "/usr/local/bin" ] ]
     && parse_seq "echo '/usr'\"/\"'local'/bin"
        = Some [ [ "echo"; "/usr/local/bin" ] ]);
  check "upstream bash rejects_double_quoted_strings_with_expansions"
    (parse_seq "echo \"hi ${USER}\"" = None
     && parse_seq "echo \"$HOME\"" = None);
  check "upstream bash accepts_numbers_as_words"
    (parse_seq "echo 123 456" = Some [ [ "echo"; "123"; "456" ] ]);
  check "upstream bash rejects_parentheses_and_subshells"
    (parse_seq "(ls)" = None && parse_seq "ls || (pwd && echo hi)" = None);
  check "upstream bash rejects_redirections_and_unsupported_operators"
    (parse_seq "ls > out.txt" = None
     && parse_seq "echo hi & echo bye" = None);
  check "upstream bash rejects_command_and_process_substitutions_and_expansions"
    (parse_seq "echo $(pwd)" = None
     && parse_seq "echo `pwd`" = None
     && parse_seq "echo $HOME" = None
     && parse_seq "echo \"hi $USER\"" = None);
  check "upstream bash rejects_runtime_expansion_in_plain_words"
    (List.for_all
       (fun script ->
         List.for_all
           (fun shell ->
             List.for_all
               (fun flag -> parse_lc [ shell; flag; script ] = None)
               [ "-c"; "-lc" ])
           [ "bash"; "zsh" ])
       [
         "find . -{delete,print}";
         "rg --pre{=,=sh} pattern payload.sh";
         "find . -del*";
         "find . -delet?";
         "find . -delet[e]";
         "find . -de\\lete";
         "echo ~";
         "echo ~HOME";
         "echo HEAD~1";
         "echo HEAD^";
         "echo file~";
         "echo =sh";
         "echo foo^bar";
         "echo foo#bar";
         "l* -l";
       ]);
  check "upstream bash preserves_quoted_literals"
    (parse_seq "rg -g\"*.py\" pattern"
     = Some [ [ "rg"; "-g*.py"; "pattern" ] ]
     && parse_seq "echo \"\\n\"" = Some [ [ "echo"; "\\n" ] ]
     && parse_seq "echo \"~HOME\" 'HEAD~1' \"HEAD^\" 'foo#bar' \"=sh\" 'file~'"
        = Some
            [
              [
                "echo"; "~HOME"; "HEAD~1"; "HEAD^"; "foo#bar"; "=sh";
                "file~";
              ];
            ]
     && parse_seq "echo -\"{a,b}\" '*?[]~^#=\\\\'"
        = Some [ [ "echo"; "-{a,b}"; "*?[]~^#=\\\\" ] ]);
  check "upstream bash rejects_double_quoted_escapes"
    (List.for_all
       (fun script ->
         parse_seq script = None
         && List.for_all
              (fun shell -> parse_lc [ shell; "-lc"; script ] = None)
              [ "bash"; "zsh" ])
       [
         "echo \"\\$HOME\\`\\\"\\\\\\n\"";
         "find . \"-de\\\nlete\"";
         "echo \"\\\\\"";
       ]);
  check "upstream bash rejects_variable_assignment_prefix"
    (parse_seq "FOO=bar ls" = None);
  check "upstream bash rejects_trailing_operator_parse_error"
    (parse_seq "ls &&" = None);
  check "upstream bash rejects_empty_command_position_with_leading_operator"
    (parse_seq "&& ls" = None);
  check "upstream bash rejects_empty_command_position_with_double_separator"
    (parse_seq "ls ;; pwd" = None);
  check "upstream bash rejects_empty_command_position_with_empty_pipeline_segment"
    (parse_seq "ls | | wc" = None);
  check "upstream bash parse_zsh_lc_plain_commands"
    (parse_lc [ "zsh"; "-lc"; "ls" ] = Some [ [ "ls" ] ]);
  check "upstream bash accepts_concatenated_flag_and_value"
    (parse_seq "rg -n \"foo\" -g\"*.py\""
     = Some [ [ "rg"; "-n"; "foo"; "-g*.py" ] ]);
  check "upstream bash accepts_concatenated_flag_with_single_quotes"
    (parse_seq "grep -n 'pattern' -g'*.txt'"
     = Some [ [ "grep"; "-n"; "pattern"; "-g*.txt" ] ]);
  check "upstream bash rejects_concatenation_with_variable_substitution"
    (parse_seq "rg -g\"$VAR\" pattern" = None
     && parse_seq "rg -g\"${VAR}\" pattern" = None);
  check "upstream bash rejects_concatenation_with_command_substitution"
    (parse_seq "rg -g\"$(pwd)\" pattern" = None
     && parse_seq "rg -g\"$(echo '*.py')\" pattern" = None)

(* ============ is_dangerous_command.rs (7, pure semantic) ============ *)

let () =
  check "upstream dangerous rm_rf_is_dangerous"
    (dangerous [ "rm"; "-rf"; "/" ] = Some Ts.Match_forced_rm);
  check "upstream dangerous rm_f_is_dangerous"
    (dangerous [ "rm"; "-f"; "/" ] = Some Ts.Match_forced_rm);
  check "upstream dangerous forced_rm_variants_are_dangerous"
    (List.for_all
       (fun command -> dangerous command = Some Ts.Match_forced_rm)
       [
         [ "/bin/rm"; "-fr"; "/tmp/example" ];
         [ "rm"; "-r"; "-f"; "/tmp/example" ];
         [ "rm"; "--force"; "/tmp/example" ];
         [ "rm"; "/tmp/example"; "-f" ];
         [ "sudo"; "rm"; "-rf"; "/tmp/example" ];
         [ "env"; "TARGET=/tmp/example"; "rm"; "-rf"; "/tmp/example" ];
       ]);
  check "upstream dangerous deeply_nested_command_wrappers_fail_closed"
    (let wrap depth =
       List.init depth (fun _ -> "env") @ [ "rm"; "-rf"; "/tmp/example" ]
     in
     dangerous (wrap Ts.max_dangerous_command_wrapper_depth)
     = Some Ts.Match_forced_rm
     && dangerous (wrap (Ts.max_dangerous_command_wrapper_depth + 1))
        = Some Ts.Match_other);
  check "upstream dangerous forced_rm_in_complex_shell_syntax_is_dangerous"
    (List.for_all
       (fun script ->
         dangerous [ "bash"; "-lc"; script ] = Some Ts.Match_forced_rm)
       [
         "printf x | rm -rf /tmp/example";
         "if test -d /tmp/example; then rm --force /tmp/example; fi";
         "rm -rf \"$TARGET\" >/dev/null";
         "for target in /tmp/a /tmp/b; do rm -r -f \"$target\"; done";
         "echo \"$(rm -rf /tmp/example)\"";
         "bash -c 'rm -rf /tmp/example'";
         "trap 'rm -rf /tmp/example' EXIT";
         (* the eighth upstream script fixture is truncated/
            redacted in the reference tree; registered, not
            fake-pinned (see DIFFERENTIAL_SCAN_VERDICTS.md) *)
       ]);
  check "upstream dangerous non_forced_or_non_literal_rm_is_not_dangerous"
    (List.for_all
       (fun command -> dangerous command = None)
       [
         [ "rm"; "-r"; "/tmp/example" ];
         [ "rm"; "--"; "-f" ];
         [ "bash"; "-lc"; "echo 'rm -rf /tmp/example'" ];
         [ "bash"; "-lc"; "cmd=rm; $cmd -rf /tmp/example" ];
         [ "bash"; "-lc"; "if then rm -rf /tmp/example" ];
         [ "env"; "TARGET=/tmp/example"; "rm"; "-r"; "/tmp/example" ];
         [ "bash"; "-lc"; "trap 'echo rm -rf /tmp/example' EXIT" ];
       ]);
  check "upstream dangerous direct_powershell_words_return_other_match_on_windows"
    ((* host platform here is POSIX, as in the upstream
        non-windows arm *)
     Ts.dangerous_powershell_words_match
       ~host:Ts.default_dangerous_rule_host
       ~platform:Ts.host_dangerous_platform
       [ "Remove-Item"; "test"; "-Force" ]
     = None
     && Ts.dangerous_powershell_words_match
          ~host:Ts.default_dangerous_rule_host
          ~platform:Ts.Platform_windows
          [ "Remove-Item"; "test"; "-Force" ]
        = Some Ts.Match_other)

(* ================= powershell.rs (9, pure semantic) ================= *)

let () =
  let extract = Ts.extract_powershell_command in
  check "upstream powershell extracts_basic_powershell_command"
    (match
       extract [ "powershell"; "-Command"; "Write-Host hi" ]
     with
     | Some (_, script) -> script = "Write-Host hi"
     | None -> false);
  check "upstream powershell extracts_lowercase_flags"
    (match
       extract [ "powershell"; "-nologo"; "-command"; "Write-Host hi" ]
     with
     | Some (_, script) -> script = "Write-Host hi"
     | None -> false);
  check "upstream powershell extracts_full_path_powershell_command"
    (match
       extract
         [ "/usr/local/bin/powershell.exe"; "-Command"; "Write-Host hi" ]
     with
     | Some (_, script) -> script = "Write-Host hi"
     | None -> false);
  check "upstream powershell extracts_with_noprofile_and_alias"
    (match
       extract
         [
           "pwsh"; "-NoProfile"; "-c";
           "Get-ChildItem | Select-String foo";
         ]
     with
     | Some (_, script) ->
         script = "Get-ChildItem | Select-String foo"
     | None -> false);
  check "upstream powershell parses_powershell_command_chains_and_preserves_windows_paths"
    (Ts.parse_powershell_script_into_plain_commands_direct
       "echo safe && Remove-Item C:\\important"
     = Some [ [ "echo"; "safe" ]; [ "Remove-Item"; "C:\\important" ] ]);
  check "upstream powershell prefixes_powershell_command_with_best_effort_utf8"
    (Ts.prefix_powershell_script_with_utf8
       [ "powershell"; "-Command"; "Write-Host hi" ]
     = [
         "powershell";
         "-Command";
         Ts.powershell_utf8_output_prefix ^ "Write-Host hi";
       ]);
  check "upstream powershell does_not_duplicate_utf8_prefix"
    (let cmd =
       [
         "powershell";
         "-Command";
         Ts.powershell_utf8_output_prefix ^ "Write-Host hi";
       ]
     in
     Ts.prefix_powershell_script_with_utf8 cmd = cmd);
  check "upstream powershell parses_plain_powershell_commands"
    (Ts.parse_powershell_command_into_plain_commands_direct
       [ "powershell.exe"; "-NoProfile"; "-Command"; "echo hi" ]
     = Some [ [ "echo"; "hi" ] ]);
  check "upstream powershell parses_multiple_plain_powershell_commands"
    (Ts.parse_powershell_command_into_plain_commands_direct
       [
         "powershell.exe";
         "-NoProfile";
         "-Command";
         "Write-Output foo | Measure-Object";
       ]
     = Some [ [ "Write-Output"; "foo" ]; [ "Measure-Object" ] ])

(* ============ resident negative probes (constraint class) ============ *)

let () =
  check "probe quoted or concatenated command name is not plain"
    (parse_seq "\"ls\" -l" = None
     && parse_seq "'ls' -l" = None
     && parse_seq "l\"s\" -l" = None
     && parse_seq "123 -l" = None);
  check "probe empty concatenation is not a word, empty string is"
    (parse_seq "echo \"\"''" = None
     && parse_seq "echo \"\"" = Some [ [ "echo"; "" ] ]);
  check "probe trailing pipe or or-operator rejects, continuation accepts"
    (parse_seq "ls |" = None
     && parse_seq "ls ||" = None
     && parse_seq "ls &&\n pwd" = Some [ [ "ls" ]; [ "pwd" ] ]
     && parse_seq "\nls\n\npwd\n" = Some [ [ "ls" ]; [ "pwd" ] ]);
  check "probe dangerous rm hidden in heredoc substitution and case"
    (dangerous
       [
         "bash";
         "-lc";
         "cat <<EOF\n$(rm -rf /tmp/example)\nEOF";
       ]
     = Some Ts.Match_forced_rm
     && dangerous
          [
            "bash";
            "-lc";
            "case $x in a) rm -rf /tmp/example;; *) echo ok;; esac";
          ]
        = Some Ts.Match_forced_rm
     && dangerous
          [ "bash"; "-lc"; "echo 'rm -rf /tmp/example' # rm -rf /" ]
        = None);
  check "probe powershell dynamic segment stays opaque"
    (Ts.parse_powershell_script_into_plain_commands_direct
       "echo $HOME && Remove-Item C:\\important"
     = None
     && Ts.parse_powershell_script_into_plain_commands_direct
          "echo safe &&"
        = None)

(* ============ wiring probes (round-5 registry fixes) ============ *)

let temp_dir prefix =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "%s-%d" prefix (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ());
  dir

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let contents = really_input_string ic (in_channel_length ic) in
  close_in ic;
  contents

let () =
  (* apply_patch: an escalated (sandbox-bypassed) attempt must
     not follow symlinks; the normal attempt still may. *)
  let dir = temp_dir "occx-tools-round5-patch" in
  let outside = temp_dir "occx-tools-round5-outside" in
  let target = Filename.concat outside "secret.txt" in
  write_file target "original\n";
  let link = Filename.concat dir "link.txt" in
  (try Unix.unlink link with Unix.Unix_error _ -> ());
  Unix.symlink target link;
  let patch =
    "*** Begin Patch\n*** Update File: link.txt\n@@\n-original\n+changed\n\
     *** End Patch\n"
  in
  let call assembly =
    Assembly.dispatch_model_call assembly
      {
        Assembly.call_id = "call-patch";
        namespace = None;
        name = "apply_patch";
        arguments = patch;
        custom_input = Some patch;
      }
  in
  let escalated_host =
    {
      (Assembly.default_host ~cwd:dir) with
      Assembly.apply_patch_enabled = true;
      patch_write_policy = `Workspace_write;
      approve_patch = (fun ~patch:_ ~escalated:_ -> Ok ());
    }
  in
  let escalated = Assembly.build escalated_host in
  let _ = call escalated in
  check "probe escalated apply_patch does not follow symlink leaf"
    (read_file target = "original\n");
  escalated.Assembly.close ();
  let normal_host =
    {
      (Assembly.default_host ~cwd:dir) with
      Assembly.apply_patch_enabled = true;
      patch_write_policy = `Unrestricted;
      approve_patch = (fun ~patch:_ ~escalated:_ -> Ok ());
    }
  in
  let normal = Assembly.build normal_host in
  let _ = call normal in
  check "probe non-escalated apply_patch follows symlink leaf"
    (read_file target = "changed\n");
  normal.Assembly.close ()

let () =
  (* v2 multi-agent handlers are registered when the host
     selects the v2 runtime, and only then. *)
  let dir = temp_dir "occx-tools-round5-v2" in
  let v2_host =
    {
      (Assembly.default_host ~cwd:dir) with
      Assembly.multi_agent_version = Agents.V2;
    }
  in
  let assembly = Assembly.build v2_host in
  let specs = Assembly.tools_json_text assembly in
  let contains needle =
    let n = String.length specs and m = String.length needle in
    let rec go i =
      i + m <= n && (String.sub specs i m = needle || go (i + 1))
    in
    go 0
  in
  check "probe v2 collaboration tools registered under V2"
    (contains "\"collaboration\"" && contains "\"send_message\""
     && contains "\"followup_task\"" && contains "\"list_agents\""
     && contains "\"interrupt_agent\"");
  let listed =
    Assembly.dispatch_model_call assembly
      {
        Assembly.call_id = "call-list";
        namespace = Some "collaboration";
        name = "list_agents";
        arguments = "{}";
        custom_input = None;
      }
  in
  check "probe v2 list_agents dispatch reaches handler"
    (let n = String.length listed in
     n > 0
     && (let needle = "agents" in
         let m = String.length needle in
         let rec go i =
           i + m <= n && (String.sub listed i m = needle || go (i + 1))
         in
         go 0));
  assembly.Assembly.close ();
  let v1 = Assembly.build (Assembly.default_host ~cwd:dir) in
  let v1_specs = Assembly.tools_json_text v1 in
  check "probe v1 default does not expose v2 tools"
    (let needle = "\"send_message\"" in
     let n = String.length v1_specs and m = String.length needle in
     let rec go i =
       i + m <= n && (String.sub v1_specs i m = needle || go (i + 1))
     in
     not (go 0));
  v1.Assembly.close ()

let () =
  (* exec hook payloads: pre hook sees the bash payload and
     can block before the command runs; post hook receives
     the completed payload.  write_stdin has no pre payload. *)
  let dir = temp_dir "occx-tools-round5-hook" in
  let marker = Filename.concat dir "ran.txt" in
  let pre_seen = ref [] in
  let post_seen = ref [] in
  let host =
    {
      (Assembly.default_host ~cwd:dir) with
      Assembly.pre_tool_use_hook =
        Some
          (fun ~tool_name ~hook_name ~input ~cwd:_ ->
            pre_seen := (tool_name, hook_name, Json.to_string input) :: !pre_seen;
            if tool_name = "exec_command" then
              Assembly.Hook_blocked "blocked by probe hook"
            else Assembly.Hook_continue None);
      post_tool_use_hook =
        Some
          (fun payload ->
            post_seen := payload :: !post_seen;
            Assembly.Hook_post_continue);
    }
  in
  let assembly = Assembly.build host in
  let result =
    Assembly.dispatch_model_call assembly
      {
        Assembly.call_id = "call-exec";
        namespace = None;
        name = "exec_command";
        arguments =
          Printf.sprintf "{\"cmd\":\"touch %s\"}" marker;
        custom_input = None;
      }
  in
  check "probe pre hook blocks exec before it runs"
    (not (Sys.file_exists marker)
     && List.exists
          (fun (tool_name, hook_name, input) ->
            tool_name = "exec_command" && hook_name = "bash"
            && String.length input > 0)
          !pre_seen
     && String.length result > 0);
  assembly.Assembly.close ();
  (* post payload on an allowed exec *)
  let host2 =
    {
      (Assembly.default_host ~cwd:dir) with
      Assembly.post_tool_use_hook =
        Some
          (fun payload ->
            post_seen := payload :: !post_seen;
            Assembly.Hook_post_continue);
    }
  in
  let assembly2 = Assembly.build host2 in
  let _ =
    Assembly.dispatch_model_call assembly2
      {
        Assembly.call_id = "call-exec-2";
        namespace = None;
        name = "exec_command";
        arguments = "{\"cmd\":\"echo hook-probe\"}";
        custom_input = None;
      }
  in
  check "probe post hook receives exec payload"
    (List.exists
       (fun (payload : Assembly.post_tool_use_hook_payload) ->
         payload.Assembly.hook_tool_name = "bash"
         && payload.Assembly.hook_tool_use_id = "call-exec-2")
       !post_seen);
  assembly2.Assembly.close ()

(* ====== sixth round: windows_dangerous_commands.rs (40),
   shell_detect.rs (4), powershell_tree_sitter_tests.rs (2).
   Pure semantic except the cfg(windows) desktop-bundle
   case, whose loader image validation and canonicalize
   are host probes (mock IO, assertions unchanged). ====== *)

module Win = Codex_tools.Codex_windows_dangerous_commands
module Spawn = Codex_tools.Codex_shell_spawn_environment

let win_dangerous = Win.is_dangerous_command_windows
let ps script = [ "powershell"; "-Command"; script ]
let cmd args = "cmd" :: "/c" :: args

let () =
  check "upstream windows powershell_start_process_url_is_dangerous"
    (win_dangerous
       [ "powershell"; "-NoLogo"; "-Command";
         "Start-Process 'https://example.com'" ]);
  check "upstream windows powershell_start_process_url_with_trailing_semicolon_is_dangerous"
    (win_dangerous (ps "Start-Process('https://example.com');"));
  check "upstream windows powershell_start_process_mixed_case_urls_are_dangerous"
    (List.for_all
       (fun script -> win_dangerous (ps script))
       [ "Start-Process('HTTP://example.com');";
         "Start-Process('hTtPs://example.com');" ]);
  check "upstream windows powershell_start_process_local_is_not_flagged"
    (not (win_dangerous (ps "Start-Process notepad.exe")));
  check "upstream windows cmd_start_with_url_is_dangerous"
    (win_dangerous (cmd [ "start"; "https://example.com" ]));
  check "upstream windows msedge_with_url_is_dangerous"
    (win_dangerous [ "msedge.exe"; "https://example.com" ]);
  check "upstream windows explorer_with_directory_is_not_flagged"
    (not (win_dangerous [ "explorer.exe"; "." ]));
  check "upstream windows powershell_remove_item_force_is_dangerous"
    (win_dangerous (ps "Remove-Item test -Force"));
  check "upstream windows powershell_remove_item_recurse_force_is_dangerous"
    (win_dangerous (ps "Remove-Item test -Recurse -Force"));
  check "upstream windows powershell_ri_alias_force_is_dangerous"
    (win_dangerous [ "pwsh"; "-Command"; "ri test -Force" ]);
  check "upstream windows powershell_remove_item_without_force_is_not_flagged"
    (not (win_dangerous (ps "Remove-Item test")));
  check "upstream windows cmd_del_force_is_dangerous"
    (win_dangerous (cmd [ "del"; "/f"; "test.txt" ]));
  check "upstream windows cmd_erase_force_is_dangerous"
    (win_dangerous (cmd [ "erase"; "/f"; "test.txt" ]));
  check "upstream windows cmd_del_without_force_is_not_flagged"
    (not (win_dangerous (cmd [ "del"; "test.txt" ])));
  check "upstream windows cmd_rd_recursive_is_dangerous"
    (win_dangerous (cmd [ "rd"; "/s"; "/q"; "test" ]));
  check "upstream windows cmd_rd_without_quiet_is_not_flagged"
    (not (win_dangerous (cmd [ "rd"; "/s"; "test" ])));
  check "upstream windows cmd_rmdir_recursive_is_dangerous"
    (win_dangerous (cmd [ "rmdir"; "/s"; "/q"; "test" ]));
  check "upstream windows powershell_remove_item_path_recurse_force_is_dangerous"
    (win_dangerous (ps "Remove-Item -Path 'test' -Recurse -Force"));
  check "upstream windows powershell_remove_item_force_with_semicolon_is_dangerous"
    (win_dangerous (ps "Remove-Item test -Force; Write-Host done"));
  check "upstream windows powershell_remove_item_force_inside_block_is_dangerous"
    (win_dangerous (ps "if ($true) { Remove-Item test -Force}"));
  check "upstream windows powershell_remove_item_force_inside_brackets_is_dangerous"
    (win_dangerous (ps "[void]( Remove-Item test -Force)]"));
  check "upstream windows cmd_del_path_containing_f_is_not_flagged"
    (not (win_dangerous (cmd [ "del"; "C:/foo/bar.txt" ])));
  check "upstream windows cmd_rd_path_containing_s_is_not_flagged"
    (not (win_dangerous (cmd [ "rd"; "C:/source" ])));
  check "upstream windows cmd_bypass_chained_del_is_dangerous"
    (win_dangerous (cmd [ "echo"; "hello"; "&"; "del"; "/f"; "file.txt" ]));
  check "upstream windows powershell_chained_no_space_is_dangerous"
    (win_dangerous (ps "Write-Host hi;Remove-Item -Force C:\\tmp"));
  check "upstream windows powershell_comma_separated_is_dangerous"
    (win_dangerous (ps "del,-Force,C:\\foo"));
  check "upstream windows cmd_echo_del_is_not_dangerous"
    (not (win_dangerous (cmd [ "echo"; "del"; "/f" ])));
  check "upstream windows cmd_del_single_string_argument_is_dangerous"
    (win_dangerous (cmd [ "del /f file.txt" ]));
  check "upstream windows cmd_del_chained_single_string_argument_is_dangerous"
    (win_dangerous (cmd [ "echo hello & del /f file.txt" ]));
  check "upstream windows cmd_chained_no_space_del_is_dangerous"
    (win_dangerous (cmd [ "echo hi&del /f file.txt" ]));
  check "upstream windows cmd_chained_andand_no_space_del_is_dangerous"
    (win_dangerous (cmd [ "echo hi&&del /f file.txt" ]));
  check "upstream windows cmd_chained_oror_no_space_del_is_dangerous"
    (win_dangerous (cmd [ "echo hi||del /f file.txt" ]));
  check "upstream windows cmd_start_url_single_string_is_dangerous"
    (win_dangerous (cmd [ "start https://example.com" ]));
  check "upstream windows cmd_chained_no_space_rmdir_is_dangerous"
    (win_dangerous (cmd [ "echo hi&rmdir /s /q testdir" ]));
  check "upstream windows cmd_del_force_uppercase_flag_is_dangerous"
    (win_dangerous (cmd [ "DEL"; "/F"; "file.txt" ]));
  check "upstream windows cmdexe_r_del_force_is_dangerous"
    (win_dangerous [ "cmd.exe"; "/r"; "del"; "/f"; "file.txt" ]);
  check "upstream windows cmd_start_quoted_url_single_string_is_dangerous"
    (win_dangerous (cmd [ "start \"https://example.com\"" ]));
  check "upstream windows cmd_start_title_then_url_is_dangerous"
    (win_dangerous (cmd [ "start \"\" https://example.com" ]));
  check "upstream windows powershell_rm_alias_force_is_dangerous"
    (win_dangerous (ps "rm test -Force"));
  check "upstream windows powershell_benign_force_separate_command_is_not_dangerous"
    (not (win_dangerous (ps "Get-ChildItem -Force; Remove-Item test")))

let () =
  (* cfg(windows) desktop bundle: share/device/drive-relative
     paths rejected before probing; install/removal tracked
     through the injected loader-image probe (a 2-byte MZ
     stub is not a valid image; a full executable image is).
     The bundle path is presented in Windows disk form; the
     probe reads the real temp file behind it. *)
  let dir = temp_dir "occx-tools-round6-desktop" in
  let real_path = Filename.concat dir "PwSh.EXE" in
  (try Unix.unlink real_path with Unix.Unix_error _ -> ());
  let bundle_path = "C:\\Users\\user\\AppData\\Local\\Codex\\PwSh.EXE" in
  let is_windows_image _path =
    try
      let ic = open_in_bin real_path in
      let size = in_channel_length ic in
      close_in ic;
      size > 1024
    with Sys_error _ -> false
  in
  let default_from path =
    Spawn.default_user_shell_from_path_windows ~path ~resolved:None
      ~is_windows_image (fun _ -> None)
  in
  let fallback = default_from None in
  check "upstream shell_detect windows_shell_tracks_powershell_installation_and_removal"
    (List.for_all
       (fun path -> not (Spawn.is_desktop_powershell_path path))
       [ "\\\\server\\share\\pwsh.exe";
         "\\\\?\\UNC\\server\\share\\pwsh.exe";
         "\\\\.\\pipe\\pwsh.exe";
         "C:pwsh.exe" ]
     && default_from (Some bundle_path) = fallback
     && (write_file real_path "MZ";
         default_from (Some bundle_path) = fallback)
     && (let exe = read_file Sys.executable_name in
         write_file real_path exe;
         Spawn.detect_shell_type ~windows:true bundle_path
         = Some Spawn.Shell_powershell
         && default_from (Some bundle_path)
            = { Spawn.shell_type = Spawn.Shell_powershell;
                shell_path = bundle_path })
     && (Unix.unlink real_path;
         default_from (Some bundle_path) = fallback));
  check "upstream shell_detect elevated_sandbox_filter_rejects_store_and_script_powershell_paths"
    (List.for_all
       (fun path ->
         not (Spawn.windows_sandbox_compatible_powershell path))
       [ "C:\\Program Files\\WindowsApps\\Microsoft.PowerShell_7.6.4.0_x64__8wekyb3d8bbwe\\pwsh.exe";
         "C:\\Program Files\\WindowsApps\\Microsoft.PowerShellPreview_8wekyb3d8bbwe\\pwsh.exe";
         "C:\\Users\\user\\AppData\\Local\\Microsoft\\WindowsApps\\pwsh.exe";
         "C:\\Users\\user\\AppData\\Local\\Microsoft\\WindowsApps\\powershell.exe";
         "C:\\Users\\user\\AppData\\Local\\Microsoft\\WindowsApps\\Microsoft.PowerShell_8wekyb3d8bbwe\\pwsh.exe";
         "C:\\PROGRAM FILES\\WINDOWSAPPS\\MICROSOFT.POWERSHELL\\PWSH.EXE";
         "C:\\portable\\pwsh.cmd" ]
     && List.for_all Spawn.windows_sandbox_compatible_powershell
          [ "C:\\Program Files\\PowerShell\\7\\pwsh.exe";
            "C:\\Program Files\\WindowsApps\\OpenAI.CodexPrimaryRuntime.v26-813-10124-0_26.813.10124.0_x64__3k8sg7r9htsxt\\dependencies\\native\\powershell\\pwsh.exe";
            "C:\\Program Files\\WindowsApps\\OpenAI.CodexPrimaryRuntime.v26-813-10124-0_26.813.10124.0_arm64__3k8sg7r9htsxt\\dependencies\\native\\powershell\\pwsh.exe";
            "C:\\PROGRAM FILES\\WINDOWSAPPS\\OPENAI.CODEXPRIMARYRUNTIME.V26-813-10124-0\\DEPENDENCIES\\NATIVE\\POWERSHELL\\PWSH.EXE";
            "\\\\?\\C:\\Program Files\\WindowsApps\\OpenAI.CodexPrimaryRuntime.v26-813-10124-0\\dependencies\\native\\powershell\\pwsh.exe";
            "C:\\Users\\user\\.cache\\codex-runtimes\\codex-primary-runtime\\dependencies\\native\\powershell\\pwsh.exe";
            "C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe";
            "C:\\portable\\NotWindowsApps\\pwsh.EXE" ]);
  check "upstream shell_detect elevated_sandbox_filter_preserves_ordered_fallback"
    (let portable =
       "C:\\Users\\user\\.cache\\codex-runtimes\\codex-primary-runtime\\dependencies\\native\\powershell\\pwsh.exe"
     in
     List.find_opt Spawn.windows_sandbox_compatible_powershell
       [ "C:\\Program Files\\WindowsApps\\Microsoft.PowerShell_7.6.4.0_x64__8wekyb3d8bbwe\\pwsh.exe";
         "C:\\Users\\user\\AppData\\Local\\Microsoft\\WindowsApps\\pwsh.exe";
         "C:\\runtime\\dependencies\\bin\\fallback\\pwsh.cmd";
         portable;
         "C:\\Program Files\\PowerShell\\7\\pwsh.exe" ]
     = Some portable);
  check "upstream shell_detect test_detect_shell_type"
    (let detect = Spawn.detect_shell_type ~windows:false in
     detect "zsh" = Some Spawn.Shell_zsh
     && detect "bash" = Some Spawn.Shell_bash
     && detect "pwsh" = Some Spawn.Shell_powershell
     && detect "powershell" = Some Spawn.Shell_powershell
     && detect "fish" = None
     && detect "other" = None
     && detect "/bin/zsh" = Some Spawn.Shell_zsh
     && detect "/bin/bash" = Some Spawn.Shell_bash
     && detect "/usr/bin/bash" = Some Spawn.Shell_bash
     && detect "powershell.exe" = Some Spawn.Shell_powershell
     (* non-Windows arm of the cfg!(windows) path *)
     && detect "/usr/local/bin/pwsh" = Some Spawn.Shell_powershell
     && detect "pwsh.exe" = Some Spawn.Shell_powershell
     && detect "/bin/sh" = Some Spawn.Shell_sh
     && detect "sh" = Some Spawn.Shell_sh
     && detect "cmd" = Some Spawn.Shell_cmd
     && detect "cmd.exe" = Some Spawn.Shell_cmd)

let () =
  let lower = Ts.parse_powershell_script_into_plain_commands_direct in
  let fixture =
    [ ("echo", "echo hi", Some [ [ "echo"; "hi" ] ]);
      ("single_quote", "Get-Content 'foo bar'",
       Some [ [ "Get-Content"; "foo bar" ] ]);
      ("quoted_comma", "Get-Content 'foo,bar'",
       Some [ [ "Get-Content"; "foo,bar" ] ]);
      ("double_quote", "Get-Content \"foo bar\"",
       Some [ [ "Get-Content"; "foo bar" ] ]);
      ("doubled_single_quote", "Write-Output 'a''b'",
       Some [ [ "Write-Output"; "a'b" ] ]);
      ("escaped_double_quote", "Write-Output \"a`\"b\"",
       Some [ [ "Write-Output"; "a\"b" ] ]);
      ("powershell_7_escape_in_double_quote",
       "rg \"--pr`e=helper.exe\" pattern", None);
      ("unicode_escape_in_double_quote",
       "rg \"--pre=`u{68}elper.exe\" pattern", None);
      ("escaped_space", "Get-Content foo` bar",
       Some [ [ "Get-Content"; "foo bar" ] ]);
      ("powershell_7_escape_in_bare_word", "rg --pr`e helper.exe pattern",
       None);
      ("command_parameter", "Get-ChildItem -Path .",
       Some [ [ "Get-ChildItem"; "-Path"; "." ] ]);
      ("attached_parameter_argument", "Get-Content -Path:1", None);
      ("attached_quoted_parameter_argument", "Get-Content -Path:'foo bar'",
       None);
      ("pipeline", "Write-Output foo | Measure-Object",
       Some [ [ "Write-Output"; "foo" ]; [ "Measure-Object" ] ]);
      ("semicolon", "Get-Content Cargo.toml; Test-Path Cargo.toml",
       Some [ [ "Get-Content"; "Cargo.toml" ];
              [ "Test-Path"; "Cargo.toml" ] ]);
      ("and_chain", "pwd && ls", Some [ [ "pwd" ]; [ "ls" ] ]);
      ("or_chain", "pwd || ls", Some [ [ "pwd" ]; [ "ls" ] ]);
      ("parenthesized_command", "(Get-Content foo.rs -Raw)", None);
      ("parenthesized_pipeline", "(Get-Content foo | Measure-Object)",
       None);
      ("parenthesized_chain", "(pwd && ls)", None);
      ("canonical_numeric_argument", "Get-Content -TotalCount 100",
       Some [ [ "Get-Content"; "-TotalCount"; "100" ] ]);
      ("negative_numeric_argument", "git log -1 Cargo.toml",
       Some [ [ "git"; "log"; "-1"; "Cargo.toml" ] ]);
      ("hexadecimal_numeric_argument", "Write-Output 0x10", None);
      ("signed_hexadecimal_numeric_argument", "Write-Output 0xFFFFFFFF",
       None);
      ("binary_numeric_argument", "Write-Output 0b101", None);
      ("type_suffixed_numeric_argument", "Write-Output 1d", None);
      ("powershell_7_type_suffixed_numeric_argument", "Write-Output 1u",
       None);
      ("size_suffixed_numeric_argument", "Write-Output 1kb", None);
      ("leading_zero_numeric_argument", "Write-Output 01", None);
      ("real_numeric_argument", "Write-Output 1.0", None);
      ("exponent_numeric_argument", "Write-Output 1e3", None);
      ("numeric_leading_filename", "Get-Content 1.0.0", None);
      ("inline_double_dash_parameter", "Get-Content --flag=value",
       Some [ [ "Get-Content"; "--flag=value" ] ]);
      ("inline_double_dash_parameter_pipeline",
       "Get-Content --flag=value | Measure-Object",
       Some [ [ "Get-Content"; "--flag=value" ]; [ "Measure-Object" ] ]);
      ("git_dir_inline", "git --git-dir=.git status",
       Some [ [ "git"; "--git-dir=.git"; "status" ] ]);
      ("windows_path", "Get-Content C:\\tmp\\x",
       Some [ [ "Get-Content"; "C:\\tmp\\x" ] ]);
      ("verbatim_here_string", "Write-Output @'\nhello\n'@", None);
      ("expandable_here_string_without_expansion",
       "Write-Output @\"\nhello\n\"@", None);
      ("expandable_here_string_with_escaped_dollar",
       "Write-Output @\"\n`$foo\n\"@", None);
      ("dangerous_literal_url", "Start-Process 'https://example.com'",
       Some [ [ "Start-Process"; "https://example.com" ] ]);
      ("dangerous_literal_force", "Remove-Item test -Force",
       Some [ [ "Remove-Item"; "test"; "-Force" ] ]);
      ("unicode_dash_parameter", "Remove-Item test \xe2\x80\x93Force",
       None);
      ("trailing_comment", "Get-Content Cargo.toml # comment",
       Some [ [ "Get-Content"; "Cargo.toml" ] ]);
      ("hash_inside_token", "Get-Content foo#bar",
       Some [ [ "Get-Content"; "foo#bar" ] ]);
      ("embedded_hash_before_separator",
       "git status --short#; Remove-Item victim", None);
      ("smart_quote_delimiter",
       "rg \xe2\x80\x9c--pre=helper.exe\xe2\x80\x9d pattern", None);
      ("hash_inside_recovered_command_token", "pwd#evil --flag=value",
       Some [ [ "pwd#evil"; "--flag=value" ] ]);
      ("block_comment_before_command", "<# note #>\nGet-Content foo",
       Some [ [ "Get-Content"; "foo" ] ]);
      ("stop_parsing", "git log --% HEAD --output=codex_poc.txt", None);
      ("param_block", "param([string]$path = (Get-Location)) Write-Output test",
       None);
      ("named_blocks",
       "begin { Set-Content codex_poc.txt pwned } end { Get-Content Cargo.toml }",
       None);
      ("using_statement", "using module ./codex_poc.psm1\nGet-Content Cargo.toml",
       None);
      ("mixed_case_using_statement",
       "Using module ./codex_poc.psm1\nGet-Content Cargo.toml", None);
      ("trap_block",
       "trap { Set-Content codex_poc.txt pwned; continue } Get-Content missing -ErrorAction Stop",
       None);
      ("redirection", "echo hi > out.txt", None);
      ("invocation_operator", "& Remove-Item foo", None);
      ("nested_command", "Write-Output (Set-Content foo6.txt 'abc')", None);
      ("subexpression", "Write-Output $(Get-Content foo)", None);
      ("array_expression", "ls @(calc.exe)", None);
      ("splat", "Get-Content @args", None);
      ("empty_word", "''", None);
      ("dynamic_argument", "Get-Content $foo", None);
      ("expandable_dynamic", "Write-Output \"foo $bar\"", None);
      ("comma_form", "Get-Content foo,bar", None);
      ("single_dash_equals_is_not_recovery", "Get-Content -foo=bar", None);
      ("uncovered_closing_paren", "Get-Content --flag=value )", None);
      ("uncovered_invalid_tail", "Get-Content --flag=value | if (", None);
      ("dangling_escape_after_recovery", "Get-Content --flag=value `",
       None) ]
  in
  check "upstream powershell_tree_sitter lowers_compact_literal_fixture"
    (List.fold_left
       (fun all_ok (name, script, expected) ->
         let ok = lower script = expected in
         if not ok then Printf.printf "fixture case: %s\n%!" name;
         all_ok && ok)
       true fixture);
  check "upstream powershell_tree_sitter rejects_requires_directives"
    (lower "#requires -Modules Evil\nGet-Location" = None)

(* resident negative probes, sixth round: constraint class *)
let () =
  check "probe windows dangerous hidden behind alias chain and case"
    (win_dangerous (ps "echo hi; RI C:\\tmp -FORCE")
     && win_dangerous (cmd [ "echo hi&DEL /F file.txt" ])
     && not (win_dangerous (ps "Remove-Item test -Recurse"))
     && not (win_dangerous (cmd [ "rd"; "/q"; "test" ])));
  check "probe store powershell via canonicalized target rejected"
    (not
       (Spawn.windows_sandbox_compatible_powershell_resolved
          ~resolved:
            (Some
               "C:\\Program Files\\WindowsApps\\Microsoft.PowerShell_7\\pwsh.exe")
          "C:\\portable\\pwsh.exe")
     && Spawn.windows_sandbox_compatible_powershell_resolved ~resolved:None
          "C:\\portable\\pwsh.exe");
  check "probe desktop bundle targeting store powershell refused"
    (Spawn.default_user_shell_from_path_windows
       ~path:
         (Some
            "C:\\Program Files\\WindowsApps\\Microsoft.PowerShell_7\\pwsh.exe")
       ~resolved:None ~is_windows_image:(fun _ -> true) (fun _ -> None)
     = Spawn.ultimate_fallback_shell ~windows:true);
  check "probe powershell comments do not split or hide commands"
    (let lower = Ts.parse_powershell_script_into_plain_commands_direct in
     lower "echo hi # comment; Remove-Item test -Force"
     = Some [ [ "echo"; "hi" ] ]
     && lower "echo hi\n# note\necho bye"
        = Some [ [ "echo"; "hi" ]; [ "echo"; "bye" ] ]
     && lower "<# note #>\nGet-Content foo"
        = Some [ [ "Get-Content"; "foo" ] ]
     && lower "echo hi;" = Some [ [ "echo"; "hi" ] ]
     && lower "echo hi && && echo bye" = None
     && lower "echo hi | ; echo bye" = None
     && lower "| echo hi" = None
     && lower "#requires -Modules Evil; echo hi" = None);
  check "probe dynamic powershell lowering stays opaque"
    (Ts.parse_powershell_script_into_plain_commands_direct
       "Remove-Item $target -Force"
     = None
     && Ts.parse_powershell_script_into_plain_commands_direct
          "echo $(Remove-Item test -Force)"
        = None)

let () =
  Printf.printf "codex_shell_command_upstream_unit_test_selftest %d/%d\n"
    (!total - !failures) !total;
  if !failures > 0 then exit 1
