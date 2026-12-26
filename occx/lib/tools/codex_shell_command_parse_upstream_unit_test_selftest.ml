(* Upstream unit-test surface, seventh round (tools line):
   shell-command parse_command.rs (83 named cases, pure
   semantic) and command_safety/powershell_parser.rs (6
   named cases, cfg(windows) parser-process exchange =
   platform blocked; the semantic outcome each case pins --
   literal commands lowered, stop-parsing / param / named
   blocks / using / trap unsupported -- is truly run against
   the direct lowering in Codex_tree_sitter, and the real
   Windows child-process protocol stays registered, not
   fake-wired).  Assertions are upstream-verbatim in
   semantics; a failure means the production body deviates,
   not the assertion.  Resident negative probes at the end
   cover the fail-open shapes this round surfaces. *)

module P = Codex_tools.Codex_shell_parse_command_body
module Ts = Codex_tools.Codex_tree_sitter

let total = ref 0
let failures = ref 0

let check name condition =
  incr total;
  if not condition then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let show = function
  | P.Read { cmd; name; path } ->
      Printf.sprintf "Read{cmd=%S;name=%S;path=%S}" cmd name path
  | P.List_files { cmd; path } ->
      Printf.sprintf "ListFiles{cmd=%S;path=%s}" cmd
        (match path with Some p -> Printf.sprintf "Some %S" p | None -> "None")
  | P.Search { cmd; query; path } ->
      let opt = function
        | Some p -> Printf.sprintf "Some %S" p
        | None -> "None"
      in
      Printf.sprintf "Search{cmd=%S;query=%s;path=%s}" cmd (opt query)
        (opt path)
  | P.Unknown { cmd } -> Printf.sprintf "Unknown{cmd=%S}" cmd

(* upstream assert_parsed, with the mismatch printed *)
let parsed args expected =
  let out = P.parse_command args in
  if out <> expected then
    Printf.printf "  args=[%s]\n  got=[%s]\n  want=[%s]\n%!"
      (String.concat "; " (List.map (Printf.sprintf "%S") args))
      (String.concat "; " (List.map show out))
      (String.concat "; " (List.map show expected));
  out = expected

let split s =
  match P.shlex_split s with
  | Some tokens -> tokens
  | None ->
      String.split_on_char ' ' s
      |> List.concat_map (String.split_on_char '\t')
      |> List.filter (fun token -> token <> "")

let read cmd name path = P.Read { cmd; name; path }
let list_files cmd path = P.List_files { cmd; path }
let search cmd query path = P.Search { cmd; query; path }
let unknown cmd = P.Unknown { cmd }
let bash inner = [ "bash"; "-lc"; inner ]
let small s = P.is_small_formatting_command (split s)

(* ================= parse_command.rs (83) ================= *)

let () =
  check "upstream parse_command git_status_is_unknown"
    (parsed [ "git"; "status" ] [ unknown "git status" ]);
  check "upstream parse_command supports_git_grep_and_ls_files"
    (parsed (split "git grep TODO src")
       [ search "git grep TODO src" (Some "TODO") (Some "src") ]
     && parsed (split "git grep -l TODO src")
          [ search "git grep -l TODO src" (Some "TODO") (Some "src") ]
     && parsed (split "git ls-files") [ list_files "git ls-files" None ]
     && parsed (split "git ls-files src")
          [ list_files "git ls-files src" (Some "src") ]
     && parsed (split "git ls-files --exclude target src")
          [ list_files "git ls-files --exclude target src" (Some "src") ]);
  check "upstream parse_command handles_git_pipe_wc"
    (let inner = "git status | wc -l" in
     parsed (bash inner) [ unknown inner ]);
  check "upstream parse_command bash_lc_redirect_not_quoted"
    (parsed (bash "echo foo > bar") [ unknown "echo foo > bar" ]);
  check "upstream parse_command handles_complex_bash_command_head"
    (let inner =
       "rg --version && node -v && pnpm -v && rg --files | wc -l && rg --files | head -n 40"
     in
     parsed (bash inner) [ unknown inner ]);
  check "upstream parse_command supports_searching_for_navigate_to_route"
    (parsed (bash {|rg -n "navigate-to-route" -S|})
       [ search "rg -n navigate-to-route -S" (Some "navigate-to-route") None ]);
  check "upstream parse_command handles_complex_bash_command"
    (parsed (bash {|rg -n "BUG|FIXME|TODO|XXX|HACK" -S | head -n 200|})
       [
         search "rg -n 'BUG|FIXME|TODO|XXX|HACK' -S"
           (Some "BUG|FIXME|TODO|XXX|HACK") None;
       ]);
  check "upstream parse_command supports_rg_files_with_path_and_pipe"
    (parsed (bash "rg --files webview/src | sed -n")
       [ list_files "rg --files webview/src" (Some "webview") ]);
  check "upstream parse_command supports_rg_files_then_head"
    (parsed (bash "rg --files | head -n 50")
       [ list_files "rg --files" None ]);
  check "upstream parse_command keeps_mutating_xargs_pipeline"
    (let inner =
       {|rg -l QkBindingController presentation/src/main/java | xargs perl -pi -e 's/QkBindingController/QkController/g'|}
     in
     parsed (bash inner) [ unknown inner ]);
  check "upstream parse_command collapses_plain_pipeline_when_any_stage_is_unknown"
    (let command =
       split
         {|rg -l QkBindingController presentation/src/main/java | xargs perl -pi -e 's/QkBindingController/QkController/g'|}
     in
     parsed command [ unknown (P.shlex_join command) ]);
  check "upstream parse_command collapses_pipeline_with_helper_when_later_stage_is_unknown"
    (let command = split "rg --files | nl -ba | foo" in
     parsed command [ unknown (P.shlex_join command) ]);
  check "upstream parse_command rg_files_with_matches_flags_are_search"
    (List.for_all
       (fun cmd ->
         parsed (split cmd) [ search cmd (Some "TODO") (Some "src") ])
       [
         "rg -l TODO src";
         "rg --files-with-matches TODO src";
         "rg -L TODO src";
         "rg --files-without-match TODO src";
         "rga -l TODO src";
       ]);
  check "upstream parse_command supports_cat"
    (let inner = "cat webview/README.md" in
     parsed (bash inner) [ read inner "README.md" "webview/README.md" ]);
  check "upstream parse_command zsh_lc_supports_cat"
    (let inner = "cat README.md" in
     parsed [ "zsh"; "-lc"; inner ] [ read inner "README.md" "README.md" ]);
  check "upstream parse_command supports_bat"
    (let inner = "bat --theme TwoDark README.md" in
     parsed (bash inner) [ read inner "README.md" "README.md" ]);
  check "upstream parse_command supports_batcat"
    (let inner = "batcat README.md" in
     parsed (bash inner) [ read inner "README.md" "README.md" ]);
  check "upstream parse_command supports_less"
    (let inner = "less -p TODO README.md" in
     parsed (bash inner) [ read inner "README.md" "README.md" ]);
  check "upstream parse_command supports_more"
    (let inner = "more README.md" in
     parsed (bash inner) [ read inner "README.md" "README.md" ]);
  check "upstream parse_command cd_then_cat_is_single_read"
    (parsed (split "cd foo && cat foo.txt")
       [ read "cat foo.txt" "foo.txt" "foo/foo.txt" ]);
  check "upstream parse_command cd_with_double_dash_then_cat_is_read"
    (parsed (split "cd -- -weird && cat foo.txt")
       [ read "cat foo.txt" "foo.txt" "-weird/foo.txt" ]);
  check "upstream parse_command cd_with_multiple_operands_uses_last"
    (parsed (split "cd dir1 dir2 && cat foo.txt")
       [ read "cat foo.txt" "foo.txt" "dir2/foo.txt" ]);
  check "upstream parse_command bash_cd_then_bar_is_same_as_bar"
    (parsed (split "bash -lc 'cd foo && bar'") [ unknown "cd foo && bar" ]);
  check "upstream parse_command bash_cd_then_cat_is_read"
    (parsed (split "bash -lc 'cd foo && cat foo.txt'")
       [ read "cat foo.txt" "foo.txt" "foo/foo.txt" ]);
  check "upstream parse_command supports_ls_with_pipe"
    (parsed (bash "ls -la | sed -n '1,120p'") [ list_files "ls -la" None ]);
  check "upstream parse_command supports_eza_exa_tree_du"
    (parsed (split "eza --color=always src")
       [ list_files "eza '--color=always' src" (Some "src") ]
     && parsed (split "exa -I target .")
          [ list_files "exa -I target ." (Some ".") ]
     && parsed (split "tree -L 2 src")
          [ list_files "tree -L 2 src" (Some "src") ]
     && parsed (split "du -d 2 .") [ list_files "du -d 2 ." (Some ".") ]);
  check "upstream parse_command supports_head_n"
    (let inner = "head -n 50 Cargo.toml" in
     parsed (bash inner) [ read inner "Cargo.toml" "Cargo.toml" ]);
  check "upstream parse_command supports_head_file_only"
    (let inner = "head Cargo.toml" in
     parsed (bash inner) [ read inner "Cargo.toml" "Cargo.toml" ]);
  check "upstream parse_command supports_cat_sed_n"
    (let inner = "cat tui/Cargo.toml | sed -n '1,200p'" in
     parsed (bash inner) [ read inner "Cargo.toml" "tui/Cargo.toml" ]);
  check "upstream parse_command supports_tail_n_plus"
    (let inner = "tail -n +522 README.md" in
     parsed (bash inner) [ read inner "README.md" "README.md" ]);
  check "upstream parse_command supports_tail_n_last_lines"
    (let inner = "tail -n 30 README.md" in
     parsed (bash inner) [ read inner "README.md" "README.md" ]);
  check "upstream parse_command supports_tail_file_only"
    (let inner = "tail README.md" in
     parsed (bash inner) [ read inner "README.md" "README.md" ]);
  check "upstream parse_command supports_npm_run_build_is_unknown"
    (parsed [ "npm"; "run"; "build" ] [ unknown "npm run build" ]);
  check "upstream parse_command supports_grep_recursive_current_dir"
    (parsed
       [ "grep"; "-R"; "CODEX_SANDBOX_ENV_VAR"; "-n"; "." ]
       [
         search "grep -R CODEX_SANDBOX_ENV_VAR -n ."
           (Some "CODEX_SANDBOX_ENV_VAR") (Some ".");
       ]);
  check "upstream parse_command supports_grep_recursive_specific_file"
    (parsed
       [ "grep"; "-R"; "CODEX_SANDBOX_ENV_VAR"; "-n"; "core/src/spawn.rs" ]
       [
         search "grep -R CODEX_SANDBOX_ENV_VAR -n core/src/spawn.rs"
           (Some "CODEX_SANDBOX_ENV_VAR") (Some "spawn.rs");
       ]);
  check "upstream parse_command supports_egrep_and_fgrep"
    (parsed (split "egrep -R TODO src")
       [ search "egrep -R TODO src" (Some "TODO") (Some "src") ]
     && parsed (split "fgrep -l TODO src")
          [ search "fgrep -l TODO src" (Some "TODO") (Some "src") ]);
  check "upstream parse_command grep_files_with_matches_flags_are_search"
    (List.for_all
       (fun cmd ->
         parsed (split cmd) [ search cmd (Some "TODO") (Some "src") ])
       [
         "grep -l TODO src";
         "grep --files-with-matches TODO src";
         "grep -L TODO src";
         "grep --files-without-match TODO src";
       ]);
  check "upstream parse_command supports_grep_query_with_slashes_not_shortened"
    (parsed (split "grep -R src/main.rs -n .")
       [
         search "grep -R src/main.rs -n ." (Some "src/main.rs") (Some ".");
       ]);
  check "upstream parse_command supports_grep_weird_backtick_in_query"
    (parsed (split "grep -R COD`EX_SANDBOX -n")
       [
         search "grep -R 'COD`EX_SANDBOX' -n" (Some "COD`EX_SANDBOX") None;
       ]);
  check "upstream parse_command supports_cd_and_rg_files"
    (parsed (split "cd codex-rs && rg --files")
       [ list_files "rg --files" None ]);
  check "upstream parse_command supports_single_string_script_with_cd_and_pipe"
    (let inner =
       {|cd /Users/pakrym/code/codex && rg -n "codex_api" codex-rs -S | head -n 50|}
     in
     parsed (bash inner)
       [
         search "rg -n codex_api codex-rs -S" (Some "codex_api")
           (Some "codex-rs");
       ]);
  check "upstream parse_command supports_python_walks_files"
    (let inner = {|python -c "import os; print(os.listdir('.'))"|} in
     parsed (bash inner)
       [ list_files (P.shlex_join (split inner)) None ]);
  check "upstream parse_command supports_python3_walks_files"
    (let inner = {|python3 -c "import glob; print(glob.glob('*.rs'))"|} in
     parsed (bash inner)
       [ list_files (P.shlex_join (split inner)) None ]);
  check "upstream parse_command python_without_file_walk_is_unknown"
    (let inner = {|python -c "print('hello')"|} in
     parsed (bash inner) [ unknown (P.shlex_join (split inner)) ]);
  check "upstream parse_command small_formatting_always_true_commands"
    (List.for_all
       (fun cmd -> small cmd && small (cmd ^ " -x"))
       [ "wc"; "tr"; "cut"; "sort"; "uniq"; "xargs"; "tee"; "column" ]);
  check "upstream parse_command awk_behavior"
    (small "awk '{print $1}'"
     && not (small "awk '{print $1}' Cargo.toml")
     && not (small "awk -f script.awk Cargo.toml"));
  check "upstream parse_command head_behavior"
    (P.is_small_formatting_command [ "head" ]
     && small "head -n 40"
     && not (small "head -n 40 file.txt")
     && not (P.is_small_formatting_command [ "head"; "file.txt" ]));
  check "upstream parse_command tail_behavior"
    (P.is_small_formatting_command [ "tail" ]
     && small "tail -n +10"
     && not (small "tail -n +10 file.txt")
     && small "tail -n 30"
     && not (small "tail -n 30 file.txt")
     && small "tail -c 30"
     && small "tail -c +10"
     && not (P.is_small_formatting_command [ "tail"; "file.txt" ]));
  check "upstream parse_command sed_behavior"
    (P.is_small_formatting_command [ "sed" ]
     && P.is_small_formatting_command [ "sed"; "-n"; "10p" ]
     && not (small "sed -n 10p file.txt")
     && not (small "sed -n -e 10p file.txt")
     && not (small "sed -n 10p -- file.txt")
     && not (small "sed -n 1,200p file.txt")
     && small "sed -n p file.txt"
     && small "sed -n +10p file.txt");
  check "upstream parse_command keeps_mutating_sed_in_compound_command"
    (List.for_all
       (fun sed_command ->
         let inner = "cat README.md && " ^ sed_command in
         parsed (bash inner) [ unknown inner ])
       [
         "sed -n -i.bak 1p secret.txt";
         "sed -ni.bak 1p secret.txt";
         "sed -Eni.bak 1p secret.txt";
       ]);
  check "upstream parse_command ignores_sed_operands_after_double_dash_when_checking_mutation"
    (parsed (bash "cat README.md && sed 's/a/x/' -- -input.txt")
       [ read "cat README.md" "README.md" "README.md" ]);
  check "upstream parse_command empty_tokens_is_not_small"
    (not (P.is_small_formatting_command []));
  check "upstream parse_command supports_nl_then_sed_reading"
    (let inner = "nl -ba core/src/parse_command.rs | sed -n '1200,1720p'" in
     parsed (bash inner)
       [ read inner "parse_command.rs" "core/src/parse_command.rs" ]);
  check "upstream parse_command supports_sed_n"
    (let inner = "sed -n '2000,2200p' tui/src/history_cell.rs" in
     parsed (bash inner)
       [ read inner "history_cell.rs" "tui/src/history_cell.rs" ]);
  check "upstream parse_command supports_awk_with_file"
    (let inner = "awk '{print $1}' Cargo.toml" in
     parsed (bash inner) [ read inner "Cargo.toml" "Cargo.toml" ]);
  check "upstream parse_command filters_out_printf"
    (parsed
       (bash {|printf "\n===== ansi-escape/Cargo.toml =====\n"; cat -- ansi-escape/Cargo.toml|})
       [
         read "cat -- ansi-escape/Cargo.toml" "Cargo.toml"
           "ansi-escape/Cargo.toml";
       ]);
  check "upstream parse_command drops_yes_in_pipelines"
    (parsed (bash "yes | rg --files") [ list_files "rg --files" None ]);
  check "upstream parse_command supports_sed_n_then_nl_as_search"
    (parsed
       (split
          "sed -n '260,640p' exec/src/event_processor_with_human_output.rs | nl -ba")
       [
         read
           "sed -n '260,640p' exec/src/event_processor_with_human_output.rs"
           "event_processor_with_human_output.rs"
           "exec/src/event_processor_with_human_output.rs";
       ]);
  check "upstream parse_command preserves_rg_with_spaces"
    (parsed (split "yes | rg -n 'foo bar' -S")
       [ search "rg -n 'foo bar' -S" (Some "foo bar") None ]);
  check "upstream parse_command ls_with_glob"
    (parsed (split "ls -I '*.test.js'")
       [ list_files "ls -I '*.test.js'" None ]);
  check "upstream parse_command strips_true_in_sequence"
    (parsed (split "true && rg --files") [ list_files "rg --files" None ]
     && parsed (split "rg --files && true") [ list_files "rg --files" None ]);
  check "upstream parse_command strips_true_inside_bash_lc"
    (parsed (bash "true && rg --files") [ list_files "rg --files" None ]
     && parsed (bash "rg --files || true") [ list_files "rg --files" None ]);
  check "upstream parse_command shorten_path_on_windows"
    (parsed (split {|cat "pkg\src\main.rs"|})
       [ read {|cat "pkg\\src\\main.rs"|} "main.rs" {|pkg\src\main.rs|} ]);
  check "upstream parse_command head_with_no_space"
    (parsed (split "bash -lc 'head -n50 Cargo.toml'")
       [ read "head -n50 Cargo.toml" "Cargo.toml" "Cargo.toml" ]);
  check "upstream parse_command bash_dash_c_pipeline_parsing"
    (parsed [ "bash"; "-c"; "rg --files | head -n 1" ]
       [ list_files "rg --files" None ]);
  check "upstream parse_command tail_with_no_space"
    (parsed (split "bash -lc 'tail -n+10 README.md'")
       [ read "tail -n+10 README.md" "README.md" "README.md" ]);
  check "upstream parse_command grep_with_query_and_path"
    (parsed (split "grep -R TODO src")
       [ search "grep -R TODO src" (Some "TODO") (Some "src") ]);
  check "upstream parse_command supports_ag_ack_pt_rga"
    (List.for_all
       (fun cmd ->
         parsed (split cmd) [ search cmd (Some "TODO") (Some "src") ])
       [ "ag TODO src"; "ack TODO src"; "pt TODO src"; "rga TODO src" ]);
  check "upstream parse_command ag_ack_pt_files_with_matches_flags_are_search"
    (List.for_all
       (fun cmd ->
         parsed (split cmd) [ search cmd (Some "TODO") (Some "src") ])
       [ "ag -l TODO src"; "ack -l TODO src"; "pt -l TODO src" ]);
  check "upstream parse_command rg_with_equals_style_flags"
    (parsed (split "rg --colors=never -n foo src")
       [
         search "rg '--colors=never' -n foo src" (Some "foo") (Some "src");
       ]);
  check "upstream parse_command cat_with_double_dash_and_sed_ranges"
    (parsed (split "cat -- ./-strange-file-name")
       [
         read "cat -- ./-strange-file-name" "-strange-file-name"
           "./-strange-file-name";
       ]
     && parsed (split "sed -n '12,20p' Cargo.toml")
          [ read "sed -n '12,20p' Cargo.toml" "Cargo.toml" "Cargo.toml" ]);
  check "upstream parse_command drop_trailing_nl_in_pipeline"
    (parsed (split "rg --files | nl -ba") [ list_files "rg --files" None ]);
  check "upstream parse_command ls_with_time_style_and_path"
    (parsed (split "ls --time-style=long-iso ./dist")
       [ list_files "ls '--time-style=long-iso' ./dist" (Some ".") ]);
  check "upstream parse_command fd_file_finder_variants"
    (parsed (split "fd -t f src/")
       [ list_files "fd -t f src/" (Some "src") ]
     && List.for_all
          (fun (cmd, query, path) ->
            parsed (split cmd)
              [ search cmd (Some query) (Some path) ])
          [
            ("fd main src", "main", "src");
            ("fd -Hd 1 . repro/scripts", ".", "scripts");
            ("fd -d 1 -- -foo repro/scripts", "-foo", "scripts");
            ("fd -Hemd 1 repro/scripts", "1", "scripts");
            ("fd --max-depth 1 --type f -e py . repro/scripts", ".", "scripts");
            ("fd --min-depth 1 -d 2 . repro/scripts", ".", "scripts");
            ("fd --maxdepth 1 --mindepth 1 . repro/scripts", ".", "scripts");
            ("fd 1 --exact-depth 2 repro/scripts", "1", "scripts");
          ]);
  check "upstream parse_command find_basic_name_filter"
    (parsed (split "find . -name '*.rs'")
       [ search "find . -name '*.rs'" (Some "*.rs") (Some ".") ]);
  check "upstream parse_command find_type_only_path"
    (parsed (split "find src -type f")
       [ list_files "find src -type f" (Some "src") ]);
  check "upstream parse_command bin_bash_lc_sed"
    (parsed (split "/bin/bash -lc 'sed -n '1,10p' Cargo.toml'")
       [ read "sed -n '1,10p' Cargo.toml" "Cargo.toml" "Cargo.toml" ]);
  check "upstream parse_command bin_zsh_lc_sed"
    (parsed (split "/bin/zsh -lc 'sed -n '1,10p' Cargo.toml'")
       [ read "sed -n '1,10p' Cargo.toml" "Cargo.toml" "Cargo.toml" ]);
  check "upstream parse_command powershell_command_is_stripped"
    (parsed [ "powershell"; "-Command"; "Get-ChildItem" ]
       [ unknown "Get-ChildItem" ]);
  check "upstream parse_command powershell_file_reads_are_classified"
    (List.for_all
       (fun (shell, script, path) ->
         let name =
           match String.rindex_opt path '/' with
           | Some i -> String.sub path (i + 1) (String.length path - i - 1)
           | None -> path
         in
         parsed [ shell; "-NoProfile"; "-Command"; script ]
           [ read script name path ])
       [
         ("powershell", {|Get-Content C:\skills\demo\SKILL.md|}, "C:/skills/demo/SKILL.md");
         ( "powershell",
           {|get-content -Raw "C:\skills and plugins\SKILL.md"|},
           "C:/skills and plugins/SKILL.md" );
         ( "powershell",
           {|Get-Content 'C:\skills and plugins\SKILL.md'|},
           "C:/skills and plugins/SKILL.md" );
         ( "powershell",
           {|Get-Content -Path C:\skills\demo\SKILL.md|},
           "C:/skills/demo/SKILL.md" );
         ( "powershell",
           {|Get-Content -LiteralPath C:\skills\demo\SKILL.md|},
           "C:/skills/demo/SKILL.md" );
         ( "powershell",
           {|Get-Content C:\skills\demo\SKILL.md -Raw|},
           "C:/skills/demo/SKILL.md" );
         ( "powershell",
           {|Get-Content -Raw -LiteralPath C:\skills\demo\SKILL.md|},
           "C:/skills/demo/SKILL.md" );
         ("powershell", {|Get-Content C:\workspace\README.md|}, "C:/workspace/README.md");
         ("powershell", "gc C:/skills/demo/SKILL.md", "C:/skills/demo/SKILL.md");
         ("powershell", "type C:/skills/demo/SKILL.md", "C:/skills/demo/SKILL.md");
         ( {|C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe|},
           "Get-Content C:/skills/demo/SKILL.md",
           "C:/skills/demo/SKILL.md" );
       ]);
  check "upstream parse_command complex_powershell_file_reads_are_intentionally_not_classified"
    (List.for_all
       (fun script ->
         parsed [ "powershell"; "-Command"; script ] [ unknown script ])
       [
         {|Get-Content 'C:\Users\O''Brien\skill\SKILL.md'|};
         {|Get-Content "$(Remove-Item C:/important)/skills/demo/SKILL.md"|};
         "Get-Content -ReadCount:([IO.File]::Delete('C:/important')) C:/skills/demo/SKILL.md";
         "Get-Content C:/Users/Alice/.ssh/id_rsa,C:/skills/demo/SKILL.md";
         "Get-Content C:/skills/demo/SKILL.md -Raw; Remove-Item C:/important";
         "Get-Content C:/skills/demo/SKILL.md C:/important";
         "Get-Content C:/skills/*/SKILL.md";
         "Get-Content -Encoding UTF8 C:/skills/demo/SKILL.md";
         "Get-Content -Raw";
       ]);
  check "upstream parse_command pwsh_with_noprofile_and_c_alias_is_stripped"
    (parsed [ "pwsh"; "-NoProfile"; "-c"; "Write-Host hi" ]
       [ unknown "Write-Host hi" ]);
  check "upstream parse_command powershell_with_path_is_stripped"
    (* cfg!(windows) arm is the backslash path; the non-Windows
       arm runs here and the backslash arm is probed below *)
    (parsed [ "/usr/local/bin/powershell.exe"; "-NoProfile"; "-c"; "Write-Host hi" ]
       [ unknown "Write-Host hi" ])

(* ============ powershell_parser.rs (6, cfg(windows)) ============ *)

let lower = Ts.parse_powershell_script_into_plain_commands_direct

let () =
  check "upstream powershell_parser parser_process_handles_multiple_requests"
    (lower "Get-Content 'foo bar'" = Some [ [ "Get-Content"; "foo bar" ] ]
     && lower "Write-Output foo | Measure-Object"
        = Some [ [ "Write-Output"; "foo" ]; [ "Measure-Object" ] ]);
  check "upstream powershell_parser parser_process_rejects_stop_parsing_forms"
    (lower "git log --% HEAD --output=codex_poc.txt" = None);
  check "upstream powershell_parser parser_process_rejects_param_blocks"
    (lower "param([string]$path = (Get-Location)) Write-Output test" = None);
  check "upstream powershell_parser parser_process_rejects_named_blocks"
    (lower
       "begin { Set-Content codex_poc.txt pwned } end { Get-Content Cargo.toml }"
     = None);
  check "upstream powershell_parser parser_process_rejects_using_statements"
    (lower "using module ./codex_poc.psm1\nGet-Content Cargo.toml" = None);
  check "upstream powershell_parser parser_process_rejects_trap_blocks"
    (lower
       "trap { Set-Content codex_poc.txt pwned; continue } Get-Content missing -ErrorAction Stop"
     = None)

(* resident negative probes, seventh round: fail-open class.
   A mutating or dynamic stage must never be summarized as a
   benign read/search/list, and PowerShell top-level regions
   outside the end block must never lower to literal argv. *)
let () =
  check "probe mutating stage collapses summary to unknown"
    (parsed (bash "cat README.md && rm -rf build")
       [ unknown "cat README.md && rm -rf build" ]
     && parsed (split "rg --files | xargs rm")
          [ unknown (P.shlex_join (split "rg --files | xargs rm")) ]
     && parsed (bash "sed -i s/a/b/ README.md")
          [ unknown "sed -i s/a/b/ README.md" ]);
  check "probe powershell top-level regions stay opaque"
    (List.for_all
       (fun script -> lower script = None)
       [
         "process { Remove-Item test -Force }";
         "clean { Remove-Item test -Force }";
         "dynamicparam { Remove-Item test -Force }";
         "using namespace System.IO\nGet-Content Cargo.toml";
         "param($x) Get-Content Cargo.toml";
         "trap { continue } Get-Content Cargo.toml";
         "begin { Get-Content Cargo.toml }";
       ]);
  check "probe powershell_with_path windows arm stripped"
    (parsed
       [ {|C:\windows\System32\WindowsPowerShell\v1.0\powershell.exe|};
         "-NoProfile"; "-c"; "Write-Host hi" ]
       [ unknown "Write-Host hi" ]);
  check "probe get-content alias cannot smuggle second command"
    (parsed
       [ "powershell"; "-Command";
         "gc C:/skills/demo/SKILL.md; Remove-Item C:/important" ]
       [ unknown "gc C:/skills/demo/SKILL.md; Remove-Item C:/important" ])

let () =
  Printf.printf
    "codex_shell_command_parse_upstream_unit_test_selftest %d/%d\n"
    (!total - !failures) !total;
  if !failures > 0 then exit 1
