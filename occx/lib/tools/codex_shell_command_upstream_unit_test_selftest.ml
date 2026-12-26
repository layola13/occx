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

let () =
  Printf.printf "codex_shell_command_upstream_unit_test_selftest %d/%d\n"
    (!total - !failures) !total;
  if !failures > 0 then exit 1
