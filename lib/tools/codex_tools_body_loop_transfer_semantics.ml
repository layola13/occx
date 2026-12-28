(* Completeness deepening round 34 (2026-12-25, tools
   line): body-level loop-transfer keywords
   [break]/[continue] (439 occurrences over the 18
   owning crates; see codex_body_loop_transfer_semantics
   for the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the remaining crates' share: 227 occurrences
   (break 69, continue 158; test-file 34; shell-command
   95, git-utils 46, code-mode-runtime 34,
   code-mode-host 16, tools 11, file-watcher 10,
   apply-patch 7, code-mode-protocol 5, file-search 3)
   semantic 1:1, each occurrence a record of source,
   line, kind and transfer text verbatim with whitespace
   collapsed (terminator [;]/[,] not part of the text),
   in source order.  ococ overlap: none (OCaml has no
   Rust [break]/[continue] surface); registered only,
   no replacement. *)

open Codex_body_loop_transfer_semantics

let bodied_occurrences = 227

let all_occurrences : loop_transfer list = [
  { source = "apply-patch/src/file_update.rs"; line = 88; kind = "continue"; text = "continue" };
  { source = "apply-patch/src/file_update.rs"; line = 134; kind = "break"; text = "break" };
  { source = "apply-patch/src/seek_sequence.rs"; line = 47; kind = "break"; text = "break" };
  { source = "apply-patch/src/seek_sequence.rs"; line = 60; kind = "break"; text = "break" };
  { source = "apply-patch/src/seek_sequence.rs"; line = 102; kind = "break"; text = "break" };
  { source = "apply-patch/src/text_file.rs"; line = 50; kind = "continue"; text = "continue" };
  { source = "apply-patch/tests/suite/scenarios.rs"; line = 93; kind = "continue"; text = "continue" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 676; kind = "break"; text = "break" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 175; kind = "continue"; text = "continue" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 186; kind = "continue"; text = "continue" };
  { source = "code-mode-host/tests/grpc.rs"; line = 555; kind = "break"; text = "break" };
  { source = "code-mode-host/tests/grpc.rs"; line = 577; kind = "break"; text = "break Ok(())" };
  { source = "code-mode-host/tests/grpc.rs"; line = 585; kind = "break"; text = "break \
      Err(anyhow::Error::msg(error))" };
  { source = "code-mode-host/tests/grpc.rs"; line = 637; kind = "break"; text = "break Ok(())" };
  { source = "code-mode-host/tests/grpc.rs"; line = 642; kind = "break"; text = "break \
      Err(anyhow::Error::msg(error))" };
  { source = "code-mode-host/tests/grpc.rs"; line = 667; kind = "break"; text = "break Ok(())" };
  { source = "code-mode-host/tests/grpc.rs"; line = 675; kind = "break"; text = "break \
      Err(anyhow::Error::msg(error))" };
  { source = "code-mode-host/tests/grpc.rs"; line = 733; kind = "break"; text = "break" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1039; kind = "break"; text = "break" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1439; kind = "break"; text = "break" };
  { source = "code-mode-host/tests/settled.rs"; line = 109; kind = "break"; text = "break" };
  { source = "code-mode-host/tests/stdio.rs"; line = 1087; kind = "break"; text = "break pid" };
  { source = "code-mode-host/tests/stdio.rs"; line = 1127; kind = "break"; text = "break" };
  { source = "code-mode-protocol/src/description.rs"; line = 469; kind = "continue"; text = "continue" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 165; kind = "continue"; text = "continue" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 212; kind = "continue"; text = "continue" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 218; kind = "continue"; text = "continue" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 221; kind = "continue"; text = "continue" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 173; kind = "break"; text = "break" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 184; kind = "continue"; text = "continue" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 188; kind = "continue"; text = "continue" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 192; kind = "break"; text = "break" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 193; kind = "continue"; text = "continue" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 205; kind = "continue"; text = "continue" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 210; kind = "continue"; text = "continue" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 276; kind = "break"; text = "break" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 308; kind = "break"; text = "break" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 318; kind = "break"; text = "break" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 321; kind = "continue"; text = "continue" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 405; kind = "break"; text = "break" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 425; kind = "break"; text = "break" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 435; kind = "break"; text = "break" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 256; kind = "break"; text = "break" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 267; kind = "break"; text = "break" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 271; kind = "break"; text = "break" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 368; kind = "break"; text = "break" };
  { source = "code-mode-runtime/src/output/output_render.rs"; line = 139; kind = "continue"; text = "continue" };
  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 245; kind = "continue"; text = "continue" };
  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 260; kind = "continue"; text = "continue" };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 35; kind = "break"; text = "break \
      result.unwrap()" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 240; kind = "break"; text = "break" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 303; kind = "continue"; text = "continue" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 562; kind = "break"; text = "break" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 419; kind = "break"; text = "break" };
  { source = "code-mode-runtime/src/ui/watchdog.rs"; line = 58; kind = "continue"; text = "continue" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 107; kind = "continue"; text = "continue" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 121; kind = "continue"; text = "continue" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 172; kind = "continue"; text = "continue" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 186; kind = "continue"; text = "continue" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 201; kind = "continue"; text = "continue" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 212; kind = "continue"; text = "continue" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 223; kind = "continue"; text = "continue" };
  { source = "file-search/src/lib.rs"; line = 560; kind = "break"; text = "break" };
  { source = "file-search/src/lib.rs"; line = 591; kind = "break"; text = "break" };
  { source = "file-search/src/lib.rs"; line = 625; kind = "break"; text = "break" };
  { source = "file-watcher/src/lib.rs"; line = 69; kind = "continue"; text = "continue" };
  { source = "file-watcher/src/lib.rs"; line = 308; kind = "break"; text = "break" };
  { source = "file-watcher/src/lib.rs"; line = 310; kind = "break"; text = "break" };
  { source = "file-watcher/src/lib.rs"; line = 561; kind = "continue"; text = "continue" };
  { source = "file-watcher/src/lib.rs"; line = 572; kind = "continue"; text = "continue" };
  { source = "file-watcher/src/lib.rs"; line = 604; kind = "continue"; text = "continue" };
  { source = "file-watcher/src/lib.rs"; line = 725; kind = "continue"; text = "continue" };
  { source = "file-watcher/src/lib.rs"; line = 728; kind = "continue"; text = "continue" };
  { source = "file-watcher/src/lib.rs"; line = 736; kind = "break"; text = "break" };
  { source = "file-watcher/src/lib.rs"; line = 765; kind = "continue"; text = "continue" };
  { source = "git-utils/src/apply.rs"; line = 67; kind = "continue"; text = "continue" };
  { source = "git-utils/src/apply.rs"; line = 201; kind = "continue"; text = "continue" };
  { source = "git-utils/src/apply.rs"; line = 204; kind = "continue"; text = "continue" };
  { source = "git-utils/src/apply.rs"; line = 235; kind = "break"; text = "break" };
  { source = "git-utils/src/apply.rs"; line = 242; kind = "continue"; text = "continue" };
  { source = "git-utils/src/apply.rs"; line = 245; kind = "break"; text = "break" };
  { source = "git-utils/src/apply.rs"; line = 280; kind = "continue"; text = "continue" };
  { source = "git-utils/src/apply.rs"; line = 284; kind = "break"; text = "break" };
  { source = "git-utils/src/apply.rs"; line = 305; kind = "break"; text = "break" };
  { source = "git-utils/src/apply.rs"; line = 308; kind = "break"; text = "break" };
  { source = "git-utils/src/apply.rs"; line = 448; kind = "continue"; text = "continue" };
  { source = "git-utils/src/apply.rs"; line = 456; kind = "continue"; text = "continue" };
  { source = "git-utils/src/apply.rs"; line = 470; kind = "continue"; text = "continue" };
  { source = "git-utils/src/apply.rs"; line = 482; kind = "continue"; text = "continue" };
  { source = "git-utils/src/apply.rs"; line = 494; kind = "continue"; text = "continue" };
  { source = "git-utils/src/apply.rs"; line = 508; kind = "continue"; text = "continue" };
  { source = "git-utils/src/apply.rs"; line = 521; kind = "continue"; text = "continue" };
  { source = "git-utils/src/apply.rs"; line = 526; kind = "continue"; text = "continue" };
  { source = "git-utils/src/apply.rs"; line = 536; kind = "continue"; text = "continue" };
  { source = "git-utils/src/apply.rs"; line = 561; kind = "continue"; text = "continue" };
  { source = "git-utils/src/apply.rs"; line = 575; kind = "continue"; text = "continue" };
  { source = "git-utils/src/baseline.rs"; line = 280; kind = "continue"; text = "continue" };
  { source = "git-utils/src/baseline.rs"; line = 290; kind = "continue"; text = "continue" };
  { source = "git-utils/src/baseline.rs"; line = 299; kind = "continue"; text = "continue" };
  { source = "git-utils/src/baseline.rs"; line = 380; kind = "continue"; text = "continue" };
  { source = "git-utils/src/baseline.rs"; line = 389; kind = "continue"; text = "continue" };
  { source = "git-utils/src/diff_tests.rs"; line = 196; kind = "break"; text = "break" };
  { source = "git-utils/src/diff_tests.rs"; line = 198; kind = "break"; text = "break" };
  { source = "git-utils/src/git_process_tests.rs"; line = 90; kind = "break"; text = "break \
      child_pid.trim().to_string()" };
  { source = "git-utils/src/git_process_tests.rs"; line = 107; kind = "break"; text = "break" };
  { source = "git-utils/src/info.rs"; line = 313; kind = "continue"; text = "continue" };
  { source = "git-utils/src/info.rs"; line = 604; kind = "continue"; text = "continue" };
  { source = "git-utils/src/info.rs"; line = 612; kind = "break"; text = "break" };
  { source = "git-utils/src/info.rs"; line = 671; kind = "continue"; text = "continue" };
  { source = "git-utils/src/info.rs"; line = 675; kind = "continue"; text = "continue" };
  { source = "git-utils/src/info.rs"; line = 775; kind = "break"; text = "break" };
  { source = "git-utils/src/info/remotes.rs"; line = 74; kind = "continue"; text = "continue" };
  { source = "git-utils/src/info/remotes.rs"; line = 113; kind = "continue"; text = "continue" };
  { source = "git-utils/src/status.rs"; line = 104; kind = "continue"; text = "continue" };
  { source = "git-utils/src/trust.rs"; line = 136; kind = "continue"; text = "continue" };
  { source = "git-utils/src/trust.rs"; line = 148; kind = "break"; text = "break candidate" };
  { source = "git-utils/src/worktree.rs"; line = 118; kind = "continue"; text = "continue" };
  { source = "git-utils/src/worktree.rs"; line = 121; kind = "continue"; text = "continue" };
  { source = "git-utils/src/worktree.rs"; line = 124; kind = "continue"; text = "continue" };
  { source = "git-utils/src/worktree.rs"; line = 127; kind = "continue"; text = "continue" };
  { source = "git-utils/src/worktree.rs"; line = 130; kind = "continue"; text = "continue" };
  { source = "shell-command/src/command_safety/is_dangerous_command.rs"; line = 171; kind = "break"; text = "break" };
  { source = "shell-command/src/command_safety/is_dangerous_command.rs"; line = 179; kind = "continue"; text = "continue" };
  { source = "shell-command/src/command_safety/is_dangerous_command.rs"; line = 181; kind = "break"; text = "break" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 93; kind = "continue"; text = "continue" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 223; kind = "continue"; text = "continue" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 233; kind = "continue"; text = "continue" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 237; kind = "continue"; text = "continue" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 245; kind = "continue"; text = "continue" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 250; kind = "continue"; text = "continue" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 255; kind = "continue"; text = "continue" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 265; kind = "continue"; text = "continue" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 271; kind = "continue"; text = "continue" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 288; kind = "continue"; text = "continue" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 302; kind = "continue"; text = "continue" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 320; kind = "break"; text = "break" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 359; kind = "continue"; text = "continue" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 427; kind = "continue"; text = "continue" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 173; kind = "break"; text = "break" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 174; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 60; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1498; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1622; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1626; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1730; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1737; kind = "break"; text = "break" };
  { source = "shell-command/src/parse_command.rs"; line = 1741; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1748; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1778; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1782; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1786; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1789; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1795; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1798; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1814; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1818; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1827; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1835; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1840; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1845; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1927; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1931; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 1992; kind = "break"; text = "break" };
  { source = "shell-command/src/parse_command.rs"; line = 2004; kind = "break"; text = "break" };
  { source = "shell-command/src/parse_command.rs"; line = 2048; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 2277; kind = "break"; text = "break" };
  { source = "shell-command/src/parse_command.rs"; line = 2286; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 2295; kind = "break"; text = "break" };
  { source = "shell-command/src/parse_command.rs"; line = 2614; kind = "continue"; text = "continue" };
  { source = "shell-command/src/parse_command.rs"; line = 2668; kind = "continue"; text = "continue" };
  { source = "shell-command/src/powershell.rs"; line = 134; kind = "continue"; text = "continue" };
  { source = "shell-command/src/powershell.rs"; line = 138; kind = "continue"; text = "continue" };
  { source = "shell-command/src/powershell.rs"; line = 142; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 340; kind = "break"; text = "break" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 344; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 354; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 132; kind = "break"; text = "break" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 79; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 105; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 109; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 113; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 130; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 141; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 179; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 183; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 196; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 230; kind = "break"; text = "break \
      Some(name.to_string())" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 259; kind = "break"; text = "break None" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 276; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 342; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 372; kind = "break"; text = "break" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 386; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 391; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 561; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 568; kind = "break"; text = "break" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 586; kind = "break"; text = "break" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 599; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 614; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 619; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 631; kind = "break"; text = "break" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 642; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 655; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 664; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 669; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 681; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 69; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 109; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 232; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 290; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 455; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 882; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 967; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1144; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1232; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1570; kind = "continue"; text = "continue" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2313; kind = "continue"; text = "continue" };
  { source = "tools/src/code_mode.rs"; line = 25; kind = "continue"; text = "continue" };
  { source = "tools/src/functions_namespace_function_prefixes.rs"; line = 26; kind = "continue"; text = "continue" };
  { source = "tools/src/functions_namespace_function_prefixes.rs"; line = 29; kind = "continue"; text = "continue" };
  { source = "tools/src/functions_namespace_function_prefixes.rs"; line = 33; kind = "continue"; text = "continue" };
  { source = "tools/src/indirect_namespace_prefixes.rs"; line = 75; kind = "continue"; text = "continue" };
  { source = "tools/src/indirect_namespace_prefixes.rs"; line = 115; kind = "continue"; text = "continue" };
  { source = "tools/src/indirect_namespace_prefixes.rs"; line = 185; kind = "continue"; text = "continue" };
  { source = "tools/src/json_schema.rs"; line = 178; kind = "continue"; text = "continue" };
  { source = "tools/src/json_schema.rs"; line = 184; kind = "continue"; text = "continue" };
  { source = "tools/src/json_schema.rs"; line = 325; kind = "continue"; text = "continue" };
  { source = "tools/src/tool_spec.rs"; line = 117; kind = "continue"; text = "continue" };
]
