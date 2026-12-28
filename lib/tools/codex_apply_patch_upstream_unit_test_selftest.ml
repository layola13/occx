(* Upstream unit-test surface, fourth round (tools line):
   the apply-patch remainder frozen as unregistered in
   round 87 -- invocation.rs 28, lib.rs 13, suite/tool.rs
   22, suite/cli.rs 2, suite/no_follow.rs 3,
   suite/scenarios.rs 1 (25 fixture scenarios embedded
   verbatim below); 69 named cases in all, semantic 1:1
   against the production bodies in this partition.
   Lion classes: invocation parsing pure semantic, the
   rest mock IO (real temp filesystem; CLI arg/stdin
   shapes composed at the tools layer, stdin content
   injected).  Assertions are upstream-verbatim; a
   failure means the production body deviates, never
   weaken the assertion.  The two permission cases run
   in a forked child dropped to nobody, since this
   selftest itself runs as root and root ignores the
   locked-directory mode upstream relies on. *)

module Patch = Codex_tools.Codex_apply_patch
module Standalone = Codex_tools.Codex_settings_environment_handlers

let total = ref 0
let failures = ref 0

let check name f =
  incr total;
  let ok = try f () with _ -> false in
  if not ok then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  go 0

let counter = ref 0

let temp_dir () =
  incr counter;
  let dir =
    Printf.sprintf "/tmp/occx-ap4-%d-%d" (Unix.getpid ()) !counter
  in
  Unix.mkdir dir 0o777;
  Unix.realpath dir

let rec mkdir_p dir =
  if dir <> "" && dir <> "." && dir <> "/" then begin
    mkdir_p (Filename.dirname dir);
    try Unix.mkdir dir 0o777 with Unix.Unix_error _ -> ()
  end

let write path contents =
  mkdir_p (Filename.dirname path);
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let s = really_input_string ic len in
  close_in ic;
  s

let exists path = try ignore (Unix.lstat path); true with _ -> false

let wrap body = "*** Begin Patch\n" ^ body ^ "\n*** End Patch"

let run patch dir = Patch.apply_patch_text patch dir

let run_delta patch dir = Patch.apply_patch_text_with_delta patch dir

let is_ok = function Ok _ -> true | Error _ -> false

(* fork + drop to nobody so permission failures are real *)
let as_nobody f =
  flush stdout;
  match Unix.fork () with
  | 0 ->
      (try
         Unix.setgid 65534;
         Unix.setuid 65534;
         exit (if f () then 0 else 1)
       with _ -> exit 2)
  | pid -> (
      match Unix.waitpid [] pid with
      | _, Unix.WEXITED 0 -> true
      | _ -> false)

(* ================= invocation.rs (28) ================= *)

let heredoc prefix =
  prefix
  ^ "apply_patch <<'PATCH'\n*** Begin Patch\n*** Add File: foo\n+hi\n\
     *** End Patch\nPATCH"

let single_add = [ Patch.Add_file { path = "foo"; contents = "hi\n" } ]

let body_matches argv workdir =
  match Patch.maybe_parse_apply_patch argv with
  | Patch.Body { args; workdir = wd } ->
      wd = workdir && args.Patch.hunks = single_add
  | _ -> false

let not_match argv =
  Patch.maybe_parse_apply_patch argv = Patch.Not_apply_patch

let bash script = [ "bash"; "-lc"; script ]

let implicit_patch =
  "*** Begin Patch\n*** Add File: foo\n+hi\n*** End Patch"

let () =
  check "upstream test_implicit_patch_single_arg_is_error" (fun () ->
      let dir = temp_dir () in
      Patch.maybe_parse_apply_patch [ implicit_patch ]
      = Patch.Implicit_patch_invocation
      &&
      match
        Patch.maybe_parse_apply_patch_verified [ implicit_patch ] dir
      with
      | Patch.Verified_correctness_error Patch.Implicit_invocation ->
          not (exists (Filename.concat dir "foo"))
      | _ -> false);
  check "upstream test_implicit_patch_bash_script_is_error" (fun () ->
      let dir = temp_dir () in
      Patch.maybe_parse_apply_patch (bash implicit_patch)
      = Patch.Implicit_patch_invocation
      &&
      match
        Patch.maybe_parse_apply_patch_verified (bash implicit_patch) dir
      with
      | Patch.Verified_correctness_error Patch.Implicit_invocation -> true
      | _ -> false);
  check "upstream test_literal" (fun () ->
      body_matches [ "apply_patch"; implicit_patch ^ "\n" ] None);
  check "upstream test_literal_applypatch" (fun () ->
      body_matches [ "applypatch"; implicit_patch ^ "\n" ] None);
  check "upstream test_heredoc" (fun () ->
      body_matches (bash (heredoc "")) None);
  check "upstream test_heredoc_non_login_shell" (fun () ->
      body_matches [ "bash"; "-c"; heredoc "" ] None);
  check "upstream test_heredoc_applypatch" (fun () ->
      body_matches
        (bash
           "applypatch <<'PATCH'\n*** Begin Patch\n*** Add File: foo\n+hi\n\
            *** End Patch\nPATCH")
        None);
  check "upstream test_powershell_heredoc" (fun () ->
      body_matches [ "powershell.exe"; "-Command"; heredoc "" ] None);
  check "upstream test_powershell_heredoc_no_profile" (fun () ->
      body_matches
        [ "powershell.exe"; "-NoProfile"; "-Command"; heredoc "" ]
        None);
  check "upstream test_pwsh_heredoc" (fun () ->
      body_matches [ "pwsh"; "-NoProfile"; "-Command"; heredoc "" ] None);
  check
    "upstream \
     test_apply_patch_interception_uses_cwd_convention_for_windows_pwsh_path"
    (fun () ->
      body_matches
        [ "pwsh"; "-NoProfile"; "-Command"; heredoc "cd .\\src && " ]
        (Some ".\\src")
      && body_matches
           [
             "C:\\Program Files\\PowerShell\\7\\pwsh.exe";
             "-NoProfile";
             "-Command";
             heredoc "cd \"\\\\server\\shared folder\" && ";
           ]
           (Some "\\\\server\\shared folder"));
  check "upstream test_cmd_heredoc_with_cd" (fun () ->
      body_matches [ "cmd.exe"; "/c"; heredoc "cd foo && " ] (Some "foo"));
  check "upstream test_heredoc_with_leading_cd" (fun () ->
      body_matches (bash (heredoc "cd foo && ")) (Some "foo"));
  check "upstream test_cd_with_semicolon_is_ignored" (fun () ->
      not_match (bash (heredoc "cd foo; ")));
  check "upstream test_cd_or_apply_patch_is_ignored" (fun () ->
      not_match (bash (heredoc "cd bar || ")));
  check "upstream test_cd_pipe_apply_patch_is_ignored" (fun () ->
      not_match (bash (heredoc "cd bar | ")));
  check "upstream test_cd_single_quoted_path_with_spaces" (fun () ->
      body_matches (bash (heredoc "cd 'foo bar' && ")) (Some "foo bar"));
  check "upstream test_cd_path_must_be_literal" (fun () ->
      body_matches (bash (heredoc "cd \"foo bar\" && ")) (Some "foo bar")
      && body_matches (bash (heredoc "cd \"src$\" && ")) (Some "src$")
      && List.for_all
           (fun prefix ->
             match
               Patch.maybe_parse_apply_patch (bash (heredoc prefix))
             with
             | Patch.Patch_parse_error _ -> true
             | _ -> false)
           [
             "cd \"packages/$PACKAGE\" && ";
             "cd ~/repo && ";
             "cd src$ && ";
             "CDPATH=nested cd src && ";
           ]);
  check "upstream test_echo_and_apply_patch_is_ignored" (fun () ->
      not_match (bash (heredoc "echo foo && ")));
  check "upstream test_apply_patch_with_arg_is_ignored" (fun () ->
      not_match
        (bash
           "apply_patch foo <<'PATCH'\n*** Begin Patch\n*** Add File: foo\n\
            +hi\n*** End Patch\nPATCH"));
  check "upstream test_double_cd_then_apply_patch_is_ignored" (fun () ->
      not_match (bash (heredoc "cd foo && cd bar && ")));
  check "upstream test_cd_two_args_is_ignored" (fun () ->
      not_match (bash (heredoc "cd foo bar && ")));
  check "upstream test_cd_then_apply_patch_then_extra_is_ignored"
    (fun () -> not_match (bash (heredoc "cd bar && " ^ " && echo done")));
  check "upstream test_echo_then_cd_and_apply_patch_is_ignored" (fun () ->
      not_match (bash (heredoc "echo foo; cd bar && ")));
  check "upstream test_apply_patch_should_resolve_absolute_paths_in_cwd"
    (fun () ->
      let dir = temp_dir () in
      write (Filename.concat dir "source.txt")
        "session directory content\n";
      let body =
        "*** Begin Patch\n*** Update File: source.txt\n@@\n-session \
         directory content\n+updated session directory content\n*** End \
         Patch"
      in
      match
        Patch.maybe_parse_apply_patch_verified [ "apply_patch"; body ] dir
      with
      | Patch.Verified_body action ->
          action.Patch.cwd = dir && action.Patch.patch = body
          && action.Patch.changes
             = [
                 ( Filename.concat dir "source.txt",
                   Patch.Change_update
                     {
                       unified_diff =
                         "@@ -1 +1 @@\n-session directory content\n\
                          +updated session directory content\n";
                       move_path = None;
                       new_content = "updated session directory content\n";
                     } );
               ]
      | _ -> false);
  check "upstream test_apply_patch_resolves_move_path_with_effective_cwd"
    (fun () ->
      let dir = temp_dir () in
      let worktree = Filename.concat dir "nested/alt" in
      mkdir_p worktree;
      write (Filename.concat worktree "old.txt") "before\n";
      let patch =
        wrap
          "*** Update File: old.txt\n*** Move to: renamed.txt\n@@\n-before\n\
           +after"
      in
      let script cd dest =
        Printf.sprintf "cd %s && apply_patch <<'PATCH'\n%s\nPATCH" cd
          (wrap
             (Printf.sprintf
                "*** Update File: old.txt\n*** Move to: %s\n@@\n-before\n\
                 +after"
                dest))
      in
      ignore patch;
      (match
         Patch.maybe_parse_apply_patch_verified
           (bash (script "nested/alt" "renamed.txt"))
           dir
       with
       | Patch.Verified_body action ->
           action.Patch.cwd = worktree
           &&
           (match
              List.assoc_opt (Filename.concat worktree "old.txt")
                action.Patch.changes
            with
            | Some (Patch.Change_update { move_path; _ }) ->
                move_path
                = Some (Filename.concat worktree "renamed.txt")
            | _ -> false)
       | _ -> false)
      &&
      (Unix.symlink worktree (Filename.concat dir "link");
       match
         Patch.maybe_parse_apply_patch_verified
           (bash (script "link" "../renamed.txt"))
           dir
       with
       | Patch.Verified_correctness_error e ->
           contains (Patch.apply_error_to_string e) "Ambiguous"
       | _ -> false));
  check "upstream test_unreadable_destinations_still_verify" (fun () ->
      let dir = temp_dir () in
      write (Filename.concat dir "binary.dat") "\255\254\253";
      write (Filename.concat dir "source.txt") "before\n";
      List.for_all
        (fun body ->
          match
            Patch.maybe_parse_apply_patch_verified
              [ "apply_patch"; body ] dir
          with
          | Patch.Verified_body _ -> true
          | _ -> false)
        [
          "*** Begin Patch\n*** Add File: binary.dat\n+text\n*** End Patch";
          "*** Begin Patch\n*** Update File: source.txt\n*** Move to: \
           binary.dat\n@@\n-before\n+after\n*** End Patch";
        ]);
  check "upstream test_delete_symlink_still_verifies" (fun () ->
      let dir = temp_dir () in
      write (Filename.concat dir "target.txt") "target\n";
      Unix.symlink (Filename.concat dir "target.txt")
        (Filename.concat dir "link.txt");
      match
        Patch.maybe_parse_apply_patch_verified
          [
            "apply_patch";
            "*** Begin Patch\n*** Delete File: link.txt\n*** End Patch";
          ]
          dir
      with
      | Patch.Verified_body _ -> true
      | _ -> false)

(* ================= lib.rs (13) ================= *)

let () =
  check "upstream test_add_file_hunk_creates_file_with_contents"
    (fun () ->
      let dir = temp_dir () in
      let path = Filename.concat dir "add.txt" in
      let stdout, stderr, result =
        run (wrap (Printf.sprintf "*** Add File: %s\n+ab\n+cd" path)) dir
      in
      is_ok result
      && stdout
         = Printf.sprintf "Success. Updated the following files:\nA %s\n"
             path
      && stderr = "" && read path = "ab\ncd\n");
  check "upstream test_apply_patch_hunks_accept_relative_and_absolute_paths"
    (fun () ->
      let dir = temp_dir () in
      let j = Filename.concat dir in
      write (j "relative-delete.txt") "delete relative\n";
      write (j "absolute-delete.txt") "delete absolute\n";
      write (j "relative-update.txt") "relative old\n";
      write (j "absolute-update.txt") "absolute old\n";
      let patch =
        wrap
          (Printf.sprintf
             "*** Add File: relative-add.txt\n+relative add\n*** Add File: \
              %s\n+absolute add\n*** Delete File: relative-delete.txt\n*** \
              Delete File: %s\n*** Update File: relative-update.txt\n@@\n\
              -relative old\n+relative new\n*** Update File: %s\n@@\n\
              -absolute old\n+absolute new"
             (j "absolute-add.txt") (j "absolute-delete.txt")
             (j "absolute-update.txt"))
      in
      let stdout, stderr, result = run patch dir in
      is_ok result && stderr = ""
      && read (j "relative-add.txt") = "relative add\n"
      && read (j "absolute-add.txt") = "absolute add\n"
      && not (exists (j "relative-delete.txt"))
      && not (exists (j "absolute-delete.txt"))
      && read (j "relative-update.txt") = "relative new\n"
      && read (j "absolute-update.txt") = "absolute new\n"
      && stdout
         = Printf.sprintf
             "Success. Updated the following files:\nA relative-add.txt\nA \
              %s\nM relative-update.txt\nM %s\nD relative-delete.txt\nD %s\n"
             (j "absolute-add.txt") (j "absolute-update.txt")
             (j "absolute-delete.txt"));
  check "upstream test_delete_file_hunk_removes_file" (fun () ->
      let dir = temp_dir () in
      let path = Filename.concat dir "del.txt" in
      write path "x";
      let stdout, stderr, result =
        run (wrap (Printf.sprintf "*** Delete File: %s" path)) dir
      in
      is_ok result
      && stdout
         = Printf.sprintf "Success. Updated the following files:\nD %s\n"
             path
      && stderr = "" && not (exists path));
  check "upstream test_update_file_hunk_modifies_content" (fun () ->
      let dir = temp_dir () in
      let path = Filename.concat dir "update.txt" in
      write path "foo\nbar\n";
      let stdout, stderr, result =
        run
          (wrap
             (Printf.sprintf "*** Update File: %s\n@@\n foo\n-bar\n+baz" path))
          dir
      in
      is_ok result
      && stdout
         = Printf.sprintf "Success. Updated the following files:\nM %s\n"
             path
      && stderr = "" && read path = "foo\nbaz\n");
  check "upstream test_update_file_hunk_can_move_file" (fun () ->
      let dir = temp_dir () in
      let src = Filename.concat dir "src.txt" in
      let dest = Filename.concat dir "dst.txt" in
      write src "line\n";
      let stdout, stderr, result =
        run
          (wrap
             (Printf.sprintf
                "*** Update File: %s\n*** Move to: %s\n@@\n-line\n+line2"
                src dest))
          dir
      in
      is_ok result
      && stdout
         = Printf.sprintf "Success. Updated the following files:\nM %s\n"
             dest
      && stderr = "" && not (exists src) && read dest = "line2\n");
  check "upstream test_failed_move_returns_committed_destination_delta"
    (fun () ->
      let dir = temp_dir () in
      Unix.chmod dir 0o777;
      let locked = Filename.concat dir "locked" in
      let out = Filename.concat dir "out" in
      Unix.mkdir locked 0o777;
      Unix.mkdir out 0o777;
      Unix.chmod out 0o777;
      let src = Filename.concat locked "src.txt" in
      let dest = Filename.concat out "dst.txt" in
      write src "line\n";
      Unix.chmod src 0o666;
      Unix.chmod locked 0o555;
      let patch =
        wrap
          "*** Update File: locked/src.txt\n*** Move to: out/dst.txt\n@@\n\
           -line\n+line2"
      in
      let ok =
        as_nobody (fun () ->
            let _stdout, stderr, result = run_delta patch dir in
            match result with
            | Error failure ->
                contains stderr
                  (Printf.sprintf "Failed to remove original %s" src)
                && failure.Patch.delta.Patch.exact
                && failure.Patch.delta.Patch.changes
                   = [
                       {
                         Patch.path = dest;
                         change =
                           Patch.Applied_add
                             {
                               content = "line2\n";
                               overwritten_content = None;
                             };
                       };
                     ]
                && read src = "line\n" && read dest = "line2\n"
            | Ok _ -> false)
      in
      Unix.chmod locked 0o755;
      ok);
  check "upstream test_multiple_update_chunks_apply_to_single_file"
    (fun () ->
      let dir = temp_dir () in
      let path = Filename.concat dir "multi.txt" in
      write path "foo\nbar\nbaz\nqux\n";
      let stdout, stderr, result =
        run
          (wrap
             (Printf.sprintf
                "*** Update File: %s\n@@\n foo\n-bar\n+BAR\n@@\n baz\n-qux\n\
                 +QUX"
                path))
          dir
      in
      is_ok result
      && stdout
         = Printf.sprintf "Success. Updated the following files:\nM %s\n"
             path
      && stderr = "" && read path = "foo\nBAR\nbaz\nQUX\n");
  check "upstream test_update_file_hunk_interleaved_changes" (fun () ->
      let dir = temp_dir () in
      let path = Filename.concat dir "interleaved.txt" in
      write path "a\nb\nc\nd\ne\nf\n";
      let stdout, stderr, result =
        run
          (wrap
             (Printf.sprintf
                "*** Update File: %s\n@@\n a\n-b\n+B\n@@\n c\n d\n-e\n+E\n@@\n \
                 f\n+g\n*** End of File"
                path))
          dir
      in
      is_ok result
      && stdout
         = Printf.sprintf "Success. Updated the following files:\nM %s\n"
             path
      && stderr = "" && read path = "a\nB\nc\nd\nE\nf\ng\n");
  check "upstream test_pure_addition_chunk_followed_by_removal" (fun () ->
      let dir = temp_dir () in
      let path = Filename.concat dir "panic.txt" in
      write path "line1\nline2\nline3\n";
      let _stdout, _stderr, result =
        run
          (wrap
             (Printf.sprintf
                "*** Update File: %s\n@@\n+after-context\n+second-line\n@@\n \
                 line1\n-line2\n-line3\n+line2-replacement"
                path))
          dir
      in
      is_ok result
      && read path = "line1\nline2-replacement\nafter-context\nsecond-line\n");
  check "upstream test_update_line_with_unicode_dash" (fun () ->
      let dir = temp_dir () in
      let path = Filename.concat dir "unicode.py" in
      write path
        "import asyncio  # local import \226\128\147 avoids top\226\128\145\
         level dep\n";
      let stdout, stderr, result =
        run
          (wrap
             (Printf.sprintf
                "*** Update File: %s\n@@\n-import asyncio  # local import - \
                 avoids top-level dep\n+import asyncio  # HELLO"
                path))
          dir
      in
      is_ok result && stderr = ""
      && stdout
         = Printf.sprintf "Success. Updated the following files:\nM %s\n"
             path
      && read path = "import asyncio  # HELLO\n");
  check "upstream test_apply_patch_fails_on_write_error" (fun () ->
      let dir = temp_dir () in
      Unix.chmod dir 0o777;
      let locked = Filename.concat dir "locked" in
      Unix.mkdir locked 0o777;
      Unix.chmod locked 0o555;
      let ok =
        as_nobody (fun () ->
            let _stdout, _stderr, result =
              run_delta (wrap "*** Add File: locked/new.txt\n+after") dir
            in
            match result with
            | Error failure -> not failure.Patch.delta.Patch.exact
            | Ok _ -> false)
      in
      Unix.chmod locked 0o755;
      ok);
  check "upstream test_unreadable_destinations_return_inexact_delta"
    (fun () ->
      let dir = temp_dir () in
      write (Filename.concat dir "source.txt") "before\n";
      List.for_all
        (fun patch ->
          write (Filename.concat dir "binary.dat") "\255\254\253";
          match run_delta patch dir with
          | _, _, Ok (_affected, delta) -> not delta.Patch.exact
          | _ -> false)
        [
          wrap "*** Add File: binary.dat\n+text";
          wrap
            "*** Update File: source.txt\n*** Move to: binary.dat\n@@\n\
             -before\n+after";
        ]);
  check "upstream test_delete_symlink_returns_inexact_delta" (fun () ->
      let dir = temp_dir () in
      write (Filename.concat dir "target.txt") "target\n";
      Unix.symlink (Filename.concat dir "target.txt")
        (Filename.concat dir "link.txt");
      match run_delta (wrap "*** Delete File: link.txt") dir with
      | _, _, Ok (_affected, delta) -> not delta.Patch.exact
      | _ -> false)

(* ================= suite/tool.rs (22, CLI surface) ================= *)

let cli_ok name patch setup expected_stdout verify =
  check name (fun () ->
      let dir = temp_dir () in
      setup dir;
      let stdout, stderr, result = run patch dir in
      is_ok result && stdout = expected_stdout && stderr = ""
      && verify dir)

let cli_err name patch setup expected_stderr verify =
  check name (fun () ->
      let dir = temp_dir () in
      setup dir;
      let stdout, stderr, result = run patch dir in
      (not (is_ok result))
      && stdout = "" && stderr = expected_stderr dir && verify dir)

let updates_file name file original patch expected =
  cli_ok name patch
    (fun dir -> write (Filename.concat dir file) original)
    (Printf.sprintf "Success. Updated the following files:\nM %s\n" file)
    (fun dir -> read (Filename.concat dir file) = expected)

let () =
  cli_ok "upstream test_apply_patch_cli_applies_multiple_operations"
    "*** Begin Patch\n*** Add File: nested/new.txt\n+created\n*** Delete \
     File: delete.txt\n*** Update File: modify.txt\n@@\n-line2\n+changed\n\
     *** End Patch"
    (fun dir ->
      write (Filename.concat dir "modify.txt") "line1\nline2\n";
      write (Filename.concat dir "delete.txt") "obsolete\n")
    "Success. Updated the following files:\nA nested/new.txt\nM modify.txt\nD \
     delete.txt\n"
    (fun dir ->
      read (Filename.concat dir "nested/new.txt") = "created\n"
      && read (Filename.concat dir "modify.txt") = "line1\nchanged\n"
      && not (exists (Filename.concat dir "delete.txt")));
  cli_ok "upstream test_apply_patch_cli_applies_multiple_chunks"
    "*** Begin Patch\n*** Update File: multi.txt\n@@\n-line2\n+changed2\n@@\n\
     -line4\n+changed4\n*** End Patch"
    (fun dir ->
      write (Filename.concat dir "multi.txt") "line1\nline2\nline3\nline4\n")
    "Success. Updated the following files:\nM multi.txt\n"
    (fun dir ->
      read (Filename.concat dir "multi.txt")
      = "line1\nchanged2\nline3\nchanged4\n");
  cli_err "upstream test_apply_patch_cli_rejects_overlapping_end_of_file_chunks"
    "*** Begin Patch\n*** Update File: overlapping.txt\n@@\n-one\n+first\n@@\n\
     -one\n+second\n*** End of File\n*** End Patch"
    (fun dir -> write (Filename.concat dir "overlapping.txt") "one\n")
    (fun dir ->
      Printf.sprintf "Failed to find expected lines in %s:\none\n"
        (Filename.concat dir "overlapping.txt"))
    (fun dir -> read (Filename.concat dir "overlapping.txt") = "one\n");
  updates_file "upstream test_apply_patch_cli_preserves_crlf_from_target_file"
    "crlf.txt" "one\r\ntwo\r\nthree\r\n"
    "*** Begin Patch\n*** Update File: crlf.txt\n@@\n-one\n+uno\n@@\n two\n+\n\
     +between\n three\n*** End Patch"
    "uno\r\ntwo\r\n\r\nbetween\r\nthree\r\n";
  updates_file
    "upstream test_apply_patch_cli_appends_after_trailing_blank_crlf_line"
    "trailing_blank.txt" "a\r\n\r\n"
    "*** Begin Patch\n*** Update File: trailing_blank.txt\n@@\n+new\n*** End \
     Patch"
    "a\r\n\r\nnew\r\n";
  updates_file "upstream test_apply_patch_cli_preserves_cr_from_target_file"
    "cr.txt" "one\rtwo\rthree\r"
    "*** Begin Patch\n*** Update File: cr.txt\n@@\n-one\n+uno\n@@\n two\n+\n\
     +between\n three\n*** End Patch"
    "uno\rtwo\r\rbetween\rthree\r";
  updates_file
    "upstream test_apply_patch_cli_preserves_change_order_with_repeated_lines"
    "repeated.txt" "a\nb\n"
    "*** Begin Patch\n*** Update File: repeated.txt\n@@\n-a\n-b\n+b\n+b\n+a\n\
     *** End Patch"
    "b\nb\na\n";
  updates_file
    "upstream test_apply_patch_cli_preserves_repeated_context_line_ending"
    "repeated_context.txt" "same\r\nsame\n"
    "*** Begin Patch\n*** Update File: repeated_context.txt\n@@\n-same\n same\n\
     *** End Patch"
    "same\n";
  updates_file
    "upstream test_apply_patch_cli_preserves_untouched_mixed_line_endings"
    "mixed.txt" "one\r\ntwo\rthree\nfour\r\n"
    "*** Begin Patch\n*** Update File: mixed.txt\n@@\n one\n two\n-three\n\
     +THREE\n four\n*** End Patch"
    "one\r\ntwo\rTHREE\r\nfour\r\n";
  updates_file
    "upstream test_apply_patch_cli_uses_crlf_for_new_trailing_newline"
    "no_trailing_newline.txt" "one\r\ntwo"
    "*** Begin Patch\n*** Update File: no_trailing_newline.txt\n@@\n-one\n\
     +ONE\n*** End Patch"
    "ONE\r\ntwo\r\n";
  cli_ok "upstream test_apply_patch_cli_moves_file_to_new_directory"
    "*** Begin Patch\n*** Update File: old/name.txt\n*** Move to: \
     renamed/dir/name.txt\n@@\n-old content\n+new content\n*** End Patch"
    (fun dir -> write (Filename.concat dir "old/name.txt") "old content\n")
    "Success. Updated the following files:\nM renamed/dir/name.txt\n"
    (fun dir ->
      not (exists (Filename.concat dir "old/name.txt"))
      && read (Filename.concat dir "renamed/dir/name.txt") = "new content\n");
  cli_err "upstream test_apply_patch_cli_rejects_empty_patch"
    "*** Begin Patch\n*** End Patch" (fun _ -> ())
    (fun _ -> "No files were modified.\n")
    (fun _ -> true);
  cli_err "upstream test_apply_patch_cli_reports_missing_context"
    "*** Begin Patch\n*** Update File: modify.txt\n@@\n-missing\n+changed\n\
     *** End Patch"
    (fun dir -> write (Filename.concat dir "modify.txt") "line1\nline2\n")
    (fun dir ->
      Printf.sprintf "Failed to find expected lines in %s:\nmissing\n"
        (Filename.concat dir "modify.txt"))
    (fun dir -> read (Filename.concat dir "modify.txt") = "line1\nline2\n");
  cli_err "upstream test_apply_patch_cli_rejects_missing_file_delete"
    "*** Begin Patch\n*** Delete File: missing.txt\n*** End Patch"
    (fun _ -> ())
    (fun dir ->
      Printf.sprintf "Failed to delete file %s\n"
        (Filename.concat dir "missing.txt"))
    (fun _ -> true);
  cli_err "upstream test_apply_patch_cli_rejects_empty_update_hunk"
    "*** Begin Patch\n*** Update File: foo.txt\n*** End Patch" (fun _ -> ())
    (fun _ ->
      "Invalid patch hunk on line 2: Update file hunk for path 'foo.txt' is \
       empty\n")
    (fun _ -> true);
  cli_err "upstream test_apply_patch_cli_requires_existing_file_for_update"
    "*** Begin Patch\n*** Update File: missing.txt\n@@\n-old\n+new\n*** End \
     Patch"
    (fun _ -> ())
    (fun dir ->
      Printf.sprintf
        "Failed to read file to update %s: No such file or directory (os \
         error 2)\n"
        (Filename.concat dir "missing.txt"))
    (fun _ -> true);
  cli_ok "upstream test_apply_patch_cli_move_overwrites_existing_destination"
    "*** Begin Patch\n*** Update File: old/name.txt\n*** Move to: \
     renamed/dir/name.txt\n@@\n-from\n+new\n*** End Patch"
    (fun dir ->
      write (Filename.concat dir "old/name.txt") "from\n";
      write (Filename.concat dir "renamed/dir/name.txt") "existing\n")
    "Success. Updated the following files:\nM renamed/dir/name.txt\n"
    (fun dir ->
      not (exists (Filename.concat dir "old/name.txt"))
      && read (Filename.concat dir "renamed/dir/name.txt") = "new\n");
  cli_ok "upstream test_apply_patch_cli_add_overwrites_existing_file"
    "*** Begin Patch\n*** Add File: duplicate.txt\n+new content\n*** End Patch"
    (fun dir -> write (Filename.concat dir "duplicate.txt") "old content\n")
    "Success. Updated the following files:\nA duplicate.txt\n"
    (fun dir -> read (Filename.concat dir "duplicate.txt") = "new content\n");
  cli_err "upstream test_apply_patch_cli_delete_directory_fails"
    "*** Begin Patch\n*** Delete File: dir\n*** End Patch"
    (fun dir -> Unix.mkdir (Filename.concat dir "dir") 0o777)
    (fun dir ->
      Printf.sprintf "Failed to delete file %s\n"
        (Filename.concat dir "dir"))
    (fun dir -> exists (Filename.concat dir "dir"));
  cli_err "upstream test_apply_patch_cli_rejects_invalid_hunk_header"
    "*** Begin Patch\n*** Frobnicate File: foo\n*** End Patch" (fun _ -> ())
    (fun _ ->
      "Invalid patch hunk on line 2: '*** Frobnicate File: foo' is not a \
       valid hunk header. Valid hunk headers: '*** Add File: {path}', '*** \
       Delete File: {path}', '*** Update File: {path}'\n")
    (fun _ -> true);
  cli_ok "upstream test_apply_patch_cli_updates_file_appends_trailing_newline"
    "*** Begin Patch\n*** Update File: no_newline.txt\n@@\n-no newline at \
     end\n+first line\n+second line\n*** End Patch"
    (fun dir ->
      write (Filename.concat dir "no_newline.txt") "no newline at end")
    "Success. Updated the following files:\nM no_newline.txt\n"
    (fun dir ->
      read (Filename.concat dir "no_newline.txt")
      = "first line\nsecond line\n");
  cli_err
    "upstream test_apply_patch_cli_failure_after_partial_success_leaves_changes"
    "*** Begin Patch\n*** Add File: created.txt\n+hello\n*** Update File: \
     missing.txt\n@@\n-old\n+new\n*** End Patch"
    (fun _ -> ())
    (fun dir ->
      Printf.sprintf
        "Failed to read file to update %s: No such file or directory (os \
         error 2)\n"
        (Filename.concat dir "missing.txt"))
    (fun dir -> read (Filename.concat dir "created.txt") = "hello\n")

(* ================= suite/cli.rs (2) ================= *)

let cli_add_update file via_stdin =
  let dir = temp_dir () in
  let invoke patch =
    let patch =
      if via_stdin then
        match Standalone.standalone_invocation [] with
        | Standalone.Patch_from_stdin -> (
            match Standalone.standalone_stdin_patch patch with
            | Standalone.Patch_argument p -> p
            | _ -> "")
        | _ -> ""
      else
        match Standalone.standalone_invocation [ patch ] with
        | Standalone.Patch_argument p -> p
        | _ -> ""
    in
    run patch dir
  in
  let add =
    Printf.sprintf "*** Begin Patch\n*** Add File: %s\n+hello\n*** End Patch"
      file
  in
  let stdout, _stderr, result = invoke add in
  is_ok result
  && stdout
     = Printf.sprintf "Success. Updated the following files:\nA %s\n" file
  && read (Filename.concat dir file) = "hello\n"
  &&
  let update =
    Printf.sprintf
      "*** Begin Patch\n*** Update File: %s\n@@\n-hello\n+world\n*** End Patch"
      file
  in
  let stdout, _stderr, result = invoke update in
  is_ok result
  && stdout
     = Printf.sprintf "Success. Updated the following files:\nM %s\n" file
  && read (Filename.concat dir file) = "world\n"

let () =
  check "upstream test_apply_patch_cli_add_and_update" (fun () ->
      cli_add_update "cli_test.txt" false);
  check "upstream test_apply_patch_cli_stdin_add_and_update" (fun () ->
      cli_add_update "cli_test_stdin.txt" true
      && Standalone.standalone_stdin_patch ""
         = Standalone.Standalone_error
             { message = Standalone.apply_patch_usage; exit_code = 2 })

(* ================= suite/no_follow.rs (3) ================= *)

let no_follow = { Patch.follow_symlinks = false }

let run_no_follow patch dir =
  Patch.apply_patch_text_with_options patch no_follow dir

let () =
  check
    "upstream \
     no_follow_rejects_leaf_and_ancestor_links_for_every_patch_operation"
    (fun () ->
      List.for_all
        (fun path ->
          List.for_all
            (fun body ->
              let root = temp_dir () in
              let work = Filename.concat root "work" in
              let outside = Filename.concat root "outside" in
              Unix.mkdir work 0o777;
              Unix.mkdir outside 0o777;
              write (Filename.concat outside "victim.txt") "original\n";
              write (Filename.concat work "source.txt") "original\n";
              Unix.symlink (Filename.concat outside "victim.txt")
                (Filename.concat work "link.txt");
              Unix.symlink outside (Filename.concat work "linked");
              match run_no_follow (wrap body) work with
              | _, _, Error failure ->
                  failure.Patch.delta.Patch.changes = []
                  && read (Filename.concat outside "victim.txt")
                     = "original\n"
                  && read (Filename.concat work "source.txt") = "original\n"
                  && not (exists (Filename.concat outside "new"))
                  && not (exists (Filename.concat work "moved.txt"))
                  && (Unix.lstat (Filename.concat work "link.txt"))
                       .Unix.st_kind
                     = Unix.S_LNK
              | _ -> false)
            [
              Printf.sprintf "*** Add File: %s\n+changed" path;
              Printf.sprintf "*** Update File: %s\n@@\n-original\n+changed"
                path;
              Printf.sprintf "*** Delete File: %s" path;
              Printf.sprintf
                "*** Update File: %s\n*** Move to: moved.txt\n@@\n-original\n\
                 +changed"
                path;
              Printf.sprintf
                "*** Update File: source.txt\n*** Move to: %s\n@@\n-original\n\
                 +changed"
                path;
              "*** Add File: linked/new/nested.txt\n+changed";
              "*** Update File: source.txt\n*** Move to: \
               linked/new/nested.txt\n@@\n-original\n+changed";
            ])
        [ "link.txt"; "linked/victim.txt" ]);
  check "upstream no_follow_rechecks_paths_after_verification" (fun () ->
      let root = temp_dir () in
      Unix.mkdir (Filename.concat root "approved") 0o777;
      Unix.mkdir (Filename.concat root "outside") 0o777;
      write (Filename.concat root "approved/file.txt") "original\n";
      write (Filename.concat root "outside/file.txt") "original\n";
      let patch =
        "*** Begin Patch\n*** Update File: approved/file.txt\n@@\n-original\n\
         +changed\n*** End Patch"
      in
      let verified =
        match Patch.parse_patch patch with
        | Ok args -> Patch.verify_apply_patch_args args root
        | Error _ -> Error Patch.Implicit_invocation
      in
      is_ok verified
      &&
      (Unix.rename (Filename.concat root "approved")
         (Filename.concat root "original");
       Unix.symlink (Filename.concat root "outside")
         (Filename.concat root "approved");
       match run_no_follow patch root with
       | _, _, Error _ ->
           read (Filename.concat root "outside/file.txt") = "original\n"
           && read (Filename.concat root "original/file.txt") = "original\n"
       | _ -> false));
  check "upstream no_follow_applies_regular_files_and_default_still_follows_links"
    (fun () ->
      let root = temp_dir () in
      let patch =
        "*** Begin Patch\n*** Add File: new/file.txt\n+original\n*** Update \
         File: new/file.txt\n*** Move to: moved/file.txt\n@@\n-original\n\
         +changed\n*** Add File: remove.txt\n+remove\n*** Delete File: \
         remove.txt\n*** End Patch"
      in
      let _o, _e, result = run_no_follow patch root in
      is_ok result
      && read (Filename.concat root "moved/file.txt") = "changed\n"
      && not (exists (Filename.concat root "new/file.txt"))
      && not (exists (Filename.concat root "remove.txt"))
      &&
      (Unix.symlink (Filename.concat root "moved/file.txt")
         (Filename.concat root "link.txt");
       let _o, _e, result =
         run
           "*** Begin Patch\n*** Update File: link.txt\n@@\n-changed\n\
            +followed\n*** End Patch"
           root
       in
       is_ok result
       && read (Filename.concat root "moved/file.txt") = "followed\n"))

(* ================= suite/scenarios.rs (1, 25 fixtures) ================= *)

let snapshot root =
  let files = ref [] in
  let dirs = ref [] in
  let rec walk rel =
    let dir = if rel = "" then root else Filename.concat root rel in
    Array.iter
      (fun name ->
        let child_rel = if rel = "" then name else rel ^ "/" ^ name in
        let path = Filename.concat root child_rel in
        match (Unix.lstat path).Unix.st_kind with
        | Unix.S_DIR ->
            dirs := child_rel :: !dirs;
            walk child_rel
        | _ -> files := (child_rel, read path) :: !files)
      (Sys.readdir dir)
  in
  walk "";
  (List.sort compare !files, List.sort compare !dirs)

let expected_dirs files =
  let dirs = ref [] in
  List.iter
    (fun (path, _) ->
      let rec parents p =
        match String.rindex_opt p '/' with
        | Some i ->
            let parent = String.sub p 0 i in
            if not (List.mem parent !dirs) then dirs := parent :: !dirs;
            parents parent
        | None -> ()
      in
      parents path)
    files;
  List.sort compare !dirs
let scenarios : (string * (string * string) list * string * (string * string) list) list = [
  ("001_add_file", [], "*** Begin Patch\n*** Add File: bar.md\n+This is a new file\n*** End Patch\n", [ ("bar.md", "This is a new file\n") ]);
  ("002_multiple_operations", [ ("delete.txt", "obsolete\n"); ("modify.txt", "line1\nline2\n") ], "*** Begin Patch\n*** Add File: nested/new.txt\n+created\n*** Delete File: delete.txt\n*** Update File: modify.txt\n@@\n-line2\n+changed\n*** End Patch\n", [ ("modify.txt", "line1\nchanged\n"); ("nested/new.txt", "created\n") ]);
  ("003_multiple_chunks", [ ("multi.txt", "line1\nline2\nline3\nline4\n") ], "*** Begin Patch\n*** Update File: multi.txt\n@@\n-line2\n+changed2\n@@\n-line4\n+changed4\n*** End Patch\n", [ ("multi.txt", "line1\nchanged2\nline3\nchanged4\n") ]);
  ("004_move_to_new_directory", [ ("old/name.txt", "old content\n"); ("old/other.txt", "unrelated file\n") ], "*** Begin Patch\n*** Update File: old/name.txt\n*** Move to: renamed/dir/name.txt\n@@\n-old content\n+new content\n*** End Patch\n", [ ("old/other.txt", "unrelated file\n"); ("renamed/dir/name.txt", "new content\n") ]);
  ("005_rejects_empty_patch", [ ("foo.txt", "stable\n") ], "*** Begin Patch\n*** End Patch\n", [ ("foo.txt", "stable\n") ]);
  ("006_rejects_missing_context", [ ("modify.txt", "line1\nline2\n") ], "*** Begin Patch\n*** Update File: modify.txt\n@@\n-missing\n+changed\n*** End Patch\n", [ ("modify.txt", "line1\nline2\n") ]);
  ("007_rejects_missing_file_delete", [ ("foo.txt", "stable\n") ], "*** Begin Patch\n*** Delete File: missing.txt\n*** End Patch\n", [ ("foo.txt", "stable\n") ]);
  ("008_rejects_empty_update_hunk", [ ("foo.txt", "stable\n") ], "*** Begin Patch\n*** Update File: foo.txt\n*** End Patch\n", [ ("foo.txt", "stable\n") ]);
  ("009_requires_existing_file_for_update", [ ("foo.txt", "stable\n") ], "*** Begin Patch\n*** Update File: missing.txt\n@@\n-old\n+new\n*** End Patch\n", [ ("foo.txt", "stable\n") ]);
  ("010_move_overwrites_existing_destination", [ ("old/name.txt", "from\n"); ("old/other.txt", "unrelated file\n"); ("renamed/dir/name.txt", "existing\n") ], "*** Begin Patch\n*** Update File: old/name.txt\n*** Move to: renamed/dir/name.txt\n@@\n-from\n+new\n*** End Patch\n", [ ("old/other.txt", "unrelated file\n"); ("renamed/dir/name.txt", "new\n") ]);
  ("011_add_overwrites_existing_file", [ ("duplicate.txt", "old content\n") ], "*** Begin Patch\n*** Add File: duplicate.txt\n+new content\n*** End Patch\n", [ ("duplicate.txt", "new content\n") ]);
  ("012_delete_directory_fails", [ ("dir/foo.txt", "stable\n") ], "*** Begin Patch\n*** Delete File: dir\n*** End Patch\n", [ ("dir/foo.txt", "stable\n") ]);
  ("013_rejects_invalid_hunk_header", [ ("foo.txt", "stable\n") ], "*** Begin Patch\n*** Frobnicate File: foo\n*** End Patch\n", [ ("foo.txt", "stable\n") ]);
  ("014_update_file_appends_trailing_newline", [ ("no_newline.txt", "no newline at end\n") ], "*** Begin Patch\n*** Update File: no_newline.txt\n@@\n-no newline at end\n+first line\n+second line\n*** End Patch\n", [ ("no_newline.txt", "first line\nsecond line\n") ]);
  ("015_failure_after_partial_success_leaves_changes", [], "*** Begin Patch\n*** Add File: created.txt\n+hello\n*** Update File: missing.txt\n@@\n-old\n+new\n*** End Patch\n", [ ("created.txt", "hello\n") ]);
  ("016_pure_addition_update_chunk", [ ("input.txt", "line1\nline2\n") ], "*** Begin Patch\n*** Update File: input.txt\n@@\n+added line 1\n+added line 2\n*** End Patch\n", [ ("input.txt", "line1\nline2\nadded line 1\nadded line 2\n") ]);
  ("017_whitespace_padded_hunk_header", [ ("foo.txt", "old\n") ], "*** Begin Patch\n  *** Update File: foo.txt\n@@\n-old\n+new\n*** End Patch\n", [ ("foo.txt", "new\n") ]);
  ("018_whitespace_padded_patch_markers", [ ("file.txt", "one\n") ], " *** Begin Patch\n*** Update File: file.txt\n@@\n-one\n+two\n*** End Patch \n", [ ("file.txt", "two\n") ]);
  ("019_unicode_simple", [ ("foo.txt", "line1\nna\195\175ve caf\195\169\nline3\n") ], "*** Begin Patch\n*** Update File: foo.txt\n@@\n line1\n-na\195\175ve caf\195\169\n+na\195\175ve caf\195\169 \226\156\133\n*** End Patch\n", [ ("foo.txt", "line1\nna\195\175ve caf\195\169 \226\156\133\nline3\n") ]);
  ("020_delete_file_success", [ ("keep.txt", "keep\n"); ("obsolete.txt", "obsolete\n") ], "*** Begin Patch\n*** Delete File: obsolete.txt\n*** End Patch\n", [ ("keep.txt", "keep\n") ]);
  ("020_whitespace_padded_patch_marker_lines", [ ("file.txt", "one\n") ], "*** Begin Patch \n*** Update File: file.txt\n@@\n-one\n+two\n *** End Patch\n", [ ("file.txt", "two\n") ]);
  ("021_update_file_deletion_only", [ ("lines.txt", "line1\nline2\nline3\n") ], "*** Begin Patch\n*** Update File: lines.txt\n@@\n line1\n-line2\n line3\n*** End Patch\n", [ ("lines.txt", "line1\nline3\n") ]);
  ("022_update_file_end_of_file_marker", [ ("tail.txt", "first\nsecond\n") ], "*** Begin Patch\n*** Update File: tail.txt\n@@\n first\n-second\n+second updated\n*** End of File\n*** End Patch\n", [ ("tail.txt", "first\nsecond updated\n") ]);
  ("023_preserves_crlf_line_endings", [ ("lines.txt", "one\r\ntwo\r\nthree\r\n") ], "*** Begin Patch\n*** Update File: lines.txt\n@@\n-one\n+ONE\n two\n+between\n three\n*** End Patch\n", [ ("lines.txt", "ONE\r\ntwo\r\nbetween\r\nthree\r\n") ]);
  ("024_preserves_mixed_line_endings", [ ("lines.txt", "one\r\ntwo\rthree\nfour\r\n") ], "*** Begin Patch\n*** Update File: lines.txt\n@@\n one\n two\n-three\n+THREE\n four\n*** End Patch\n", [ ("lines.txt", "one\r\ntwo\rTHREE\r\nfour\r\n") ]);
]

let () =
  check "upstream test_apply_patch_scenarios" (fun () ->
      List.for_all
        (fun (name, input, patch, expected) ->
          let dir = temp_dir () in
          List.iter
            (fun (path, contents) ->
              write (Filename.concat dir path) contents)
            input;
          (* upstream asserts final state only, not exit status *)
          ignore (run patch dir);
          let files, dirs = snapshot dir in
          let ok =
            files = List.sort compare expected
            && dirs = expected_dirs expected
          in
          if not ok then
            Printf.printf "scenario %s mismatch\n%!" name;
          ok)
        scenarios)

(* resident negative probes (constraint class) *)

let () =
  check "probe no_follow_dotdot_path_rejected" (fun () ->
      let dir = temp_dir () in
      write (Filename.concat dir "victim.txt") "original\n";
      Unix.mkdir (Filename.concat dir "sub") 0o777;
      match
        run_no_follow
          (wrap "*** Update File: sub/../victim.txt\n@@\n-original\n+changed")
          dir
      with
      | _, _, Error failure ->
          failure.Patch.delta.Patch.changes = []
          && read (Filename.concat dir "victim.txt") = "original\n"
      | _ -> false);
  check "probe no_follow_second_hunk_rejection_keeps_first_delta"
    (fun () ->
      let dir = temp_dir () in
      write (Filename.concat dir "target.txt") "target\n";
      Unix.symlink (Filename.concat dir "target.txt")
        (Filename.concat dir "link.txt");
      match
        run_no_follow
          (wrap
             "*** Add File: created.txt\n+hello\n*** Update File: \
              link.txt\n@@\n-target\n+changed")
          dir
      with
      | _, _, Error failure ->
          List.length failure.Patch.delta.Patch.changes = 1
          && read (Filename.concat dir "created.txt") = "hello\n"
          && read (Filename.concat dir "target.txt") = "target\n"
      | _ -> false);
  check "probe implicit_invocation_never_writes" (fun () ->
      let dir = temp_dir () in
      match
        Patch.maybe_parse_apply_patch_verified (bash implicit_patch) dir
      with
      | Patch.Verified_correctness_error _ ->
          not (exists (Filename.concat dir "foo"))
      | _ -> false)

let () =
  Printf.printf
    "codex_apply_patch_upstream_unit_test_selftest: %d/%d passed\n%!"
    (!total - !failures) !total;
  if !failures > 0 then exit 1
