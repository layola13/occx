(* codex git diff directives goal image checks: body transcription.
   Upstream: get-git-diff, git-action directives, goal display, IDE context and image-decode tests
   at 52baeae (37 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed bodies: inputs, keys, widths,
   snapshot names and asserted text/styles follow
   upstream; executable semantic pins for the
   pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty
   shapes registered only, no replacement. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/get_git_diff.rs ---- *)

(* src/get_git_diff.rs:354 *)
let staged_args_const =
  "const STAGED_ARGS: &[&str] = &[ \"diff\", \"--no-textconv\", \"--no-ex \
        t-diff\", \"--submodule=short\", \"--ignore-submodules=dirty\", \"--co \
        lor\", \"--cached\", ]"

(* src/get_git_diff.rs:365 *)
let diff_profile_after_live_reattachment () =
  scenario
    [ Act "use crate::app_server_session::ResumeModelSettings;";
      Act "use crate::legacy_core::config::ConfigBuilder;";
      Act "use crate::workspace_command::AppServerWorkspaceCommandRunner;";
      Setup "let home = tempfile::tempdir()?;";
      Setup "let repo = tempfile::tempdir()?;";
      Setup "let cwd = dunce::canonicalize(repo.path())?;";
      Check "assert!( std::process::Command::new(\"git\") .args([\"init\", \"-q \
            \"]) .current_dir(&cwd) .status()? .success() );";
      Act "std::fs::write( home.path().join(\"config.toml\"), \"default_permi \
            ssions = ':danger-full-access'\\n[permissions.disk]\\nextends = ': \
            read-only'...";
      Setup "let config = || { ConfigBuilder::default() .codex_home(home.path() \
            .into()) .fallback_cwd(Some(cwd.clone())) };";
      Setup "let disk_config = config().build().await?;";
      Setup "let mut server = crate::start_embedded_app_server_for_picker(&disk \
            _config).await?;";
      Setup "let first = config() .cli_overrides(vec![ ( \"permissions.session- \
            only.extends\".into(), \":read-only\".into(), ), (\"default_permis \
            sions\".int...";
      Setup "let thread_id = server.start_thread(&first).await?.session.thread_ \
            id;";
      Act "// Materialize history so the thread can be resumed without unload \
            ing it. server.thread_inject_items(thread_id, vec![serde_json::fro \
            m_val...";
      Act "// Rejoin the running thread with a fresh client's settings, witho \
            ut the CLI definition. let mut second = server.request_view();";
      Setup "let resumed = second .resume_thread( &crate::test_support::client_ \
            settings(&disk_config), disk_config, thread_id, ResumeModelSetting \
            s::Pr...";
      Setup "let profile = resumed.session.active_permission_profile.unwrap();";
      Check "assert_eq!(profile.id, \"session-only\");";
      Setup "let runner = AppServerWorkspaceCommandRunner::new(second.request_h \
            andle());";
      Setup "let cwd = resumed.session.cwd.to_path_buf();";
      Check "assert!(runner.has_permission_profile(&cwd, \"disk\").await?);";
      Check "assert_eq!( get_git_diff(&runner, &cwd, Some(&profile.id)).await,  \
            Ok((true, String::new())) );";
      Act "server.shutdown().await?;";
      Act "Ok(())" ]

(* src/get_git_diff.rs:431 *)
let get_git_diff_returns_not_git_for_non_git_cwd () =
  scenario
    [ Setup "let cwd = PathBuf::from(\"/workspace\");";
      Setup "let mut probe = response( git_command(FsmonitorOverride::Disabled, \
             WORKTREE_PROBE), /*exit_code*/ 128, \"\", );";
      Act "probe.output.stderr = \"fatal: not a git repository (or any of the \
             parent directories): .git\\n\".into();";
      Setup "let runner = FakeRunner::new(vec![probe]);";
      Setup "let result = get_git_diff(&runner, &cwd, Some(\":workspace\")).awa \
            it;";
      Check "assert_eq!(result, Ok((false, String::new())));";
      Act "assert_command_metadata(&runner.commands(), &cwd);" ]

(* src/get_git_diff.rs:448 *)
let get_git_diff_preserves_profiled_worktree_discovery_errors () =
  scenario
    [ Setup "let mut probe = response( git_command(FsmonitorOverride::Disabled, \
             WORKTREE_PROBE), /*exit_code*/ 128, \"\", );";
      Act "probe.output.stderr = \"fatal: gitfile does not point to a valid r \
            epository: /linked/.git\\n\".into();";
      Setup "let runner = FakeRunner::new(vec![probe]);";
      Setup "let error = get_git_diff(&runner, Path::new(\"/linked\"), Some(\": \
            workspace\")) .await .unwrap_err();";
      Snapshot "insta::assert_snapshot!(error, @r\" git rev-parse failed under the \
             session permission profile (exit 128). fatal: gitfile does not po \
            int to..." ]

(* src/get_git_diff.rs:467 *)
let get_git_diff_disables_helpers_for_tracked_and_untracked_diffs () =
  scenario
    [ Setup "let cwd = PathBuf::from(\"/workspace\");";
      Setup "let runner = FakeRunner::new(vec![ response( git_command(Fsmonitor \
            Override::Disabled, WORKTREE_PROBE), /*exit_code*/ 0, \"true\\n\\n \
            /workspa...";
      Setup "let result = get_git_diff(&runner, &cwd, Some(\":workspace\")).awa \
            it;";
      Setup "let (is_repo, diff) = result.expect(\"show readable patches even i \
            f staged changes fail\");";
      Check "assert!(is_repo);";
      Snapshot "insta::assert_snapshot!(diff, @r#\" Warning: incomplete diff. Stag \
            ed changes are unavailable. tracked untracked \"#);";
      Setup "let commands = runner.commands();";
      Act "assert_command_metadata(&commands, &cwd);";
      Check "assert!( commands .iter() .all(|command| command.permission_profil \
            e.as_deref() == Some(\":workspace\")) );";
      Check "assert_eq!(commands[4].env, filter_override_env(\"filter.evil\"));";
      Check "assert_eq!(commands[5].env, filter_override_env(\"filter.evil\"));";
      Check "assert_eq!(commands[7].env, filter_override_env(\"filter.evil\"));" ]

(* src/get_git_diff.rs:575 *)
let get_git_diff_preserves_builtin_fsmonitor_for_diff_workflow () =
  scenario
    [ Setup "let cwd = PathBuf::from(\"/workspace\");";
      Setup "let untracked = |file: &str| { git_command( FsmonitorOverride::Bui \
            ltIn, &[ \"diff\", \"--no-textconv\", \"--no-ext-diff\", \"--submo \
            dule=short\",...";
      Setup "let mut missing = response(untracked(\"gone.txt\"), /*exit_code*/  \
            1, \"\");";
      Act "missing.output.stderr = \"error: Could not access 'gone.txt'\\n\". \
            into();";
      Setup "let mut patch = response(untracked(\"bad-é\"), /*exit_code*/ 1, \" \
            untracked\\n\");";
      Act "patch.output.stderr = \"warning: LF will be replaced by CRLF\\n\". \
            into();";
      Setup "let runner = FakeRunner::new(vec![ response( git_command(Fsmonitor \
            Override::Disabled, WORKTREE_PROBE), /*exit_code*/ 0, \"true\\n\\n \
            /workspa...";
      Setup "let (is_repo, diff) = get_git_diff(&runner, &cwd, /*permission_pro \
            file*/ None) .await .expect(\"show remaining patches\");";
      Check "assert!(is_repo);";
      Snapshot "insta::assert_snapshot!(codex_ansi_escape::ansi_escape(&diff).to_s \
            tring(), @r#\" Warning: incomplete diff. Could not compare \"gone. \
            txt\". W...";
      Act "assert_command_metadata(&runner.commands(), &cwd);" ]

(* src/get_git_diff.rs:675 *)
let get_git_diff_accepts_diff_exit_code_one () =
  scenario
    [ Setup "let cwd = PathBuf::from(\"/workspace\");";
      Setup "let runner = FakeRunner::new(vec![ response( git_command(Fsmonitor \
            Override::Disabled, WORKTREE_PROBE), /*exit_code*/ 0, \"true\\n\\n \
            /workspa...";
      Setup "let result = get_git_diff(&runner, &cwd, /*permission_profile*/ No \
            ne).await;";
      Check "assert_eq!(result, Ok((true, \"tracked\\n\".to_string())));";
      Act "assert_command_metadata(&runner.commands(), &cwd);" ]

(* src/get_git_diff.rs:736 *)
let get_git_diff_rejects_unexpected_git_diff_status () =
  scenario
    [ Setup "let cwd = PathBuf::from(\"/workspace\");";
      Setup "let runner = FakeRunner::new(vec![ response( git_command(Fsmonitor \
            Override::Disabled, WORKTREE_PROBE), /*exit_code*/ 0, \"true\\n\\n \
            /workspa...";
      Check "let error = get_git_diff(&runner, &cwd, /*permission_profile*/ Non \
            e) .await .expect_err(\"unexpected git diff status should fail\");";
      Check "assert_eq!( error, \"git [\\\"diff\\\", \\\"--no-textconv\\\", \\ \
            \"--no-ext-diff\\\", \\\"--submodule=short\\\", \\\"--ignore-submo \
            dules=dirty\\\", \\\"--color\\...";
      Act "assert_command_metadata(&runner.commands(), &cwd);" ]

(* src/get_git_diff.rs:802 *)
let staged_changes_remain_visible_when_reversed_in_the_working_tree () =
  scenario
    [ Setup "let tempdir = tempfile::tempdir().unwrap();";
      Setup "let repo = tempdir.path();";
      Act "run_git_setup(repo, &[\"init\", \"-q\"]);";
      Act "run_git_setup(repo, &[\"config\", \"user.name\", \"test\"]);";
      Act "run_git_setup(repo, &[\"config\", \"user.email\", \"test@example.c \
            om\"]);";
      Setup "let diff = || async { let (_, text) = get_git_diff(&LOCAL_RUNNER,  \
            repo, /*permission_profile*/ None) .await .unwrap(); codex_ansi_es \
            cape:...";
      Act "fs::write(repo.join(\"tracked.txt\"), \"before\\n\").unwrap();";
      Act "run_git_setup(repo, &[\"add\", \"tracked.txt\"]);";
      Check "assert!(diff().await.contains(\"+before\"));";
      Act "run_git_setup(repo, &[\"commit\", \"--no-gpg-sign\", \"-qm\", \"in \
            itial\"]);";
      Act "fs::write(repo.join(\"tracked.txt\"), \"after\\n\").unwrap();";
      Act "fs::write(repo.join(\"new.txt\"), \"new file\\n\").unwrap();";
      Act "run_git_setup(repo, &[\"add\", \"tracked.txt\", \"new.txt\"]);";
      Setup "let staged = diff().await;";
      Check "assert!(staged.starts_with(\"Staged\\n\"));";
      Check "assert!(staged.contains(\"+new file\"));";
      Check "assert!(staged.contains(\"-before\\n+after\"));";
      Act "fs::write(repo.join(\"tracked.txt\"), \"before\\n\").unwrap();";
      Setup "let mixed = diff().await;";
      Setup "let (committing, remaining) = mixed.split_once(\"\\n\\nUnstaged an \
            d untracked\\n\").unwrap();";
      Check "assert_eq!(committing, staged);";
      Check "assert!(remaining.contains(\"-after\\n+before\"));" ]

(* src/get_git_diff.rs:837 *)
let subdirectory_diff_matches_worktree_root () =
  scenario
    [ Setup "let repo = tempfile::tempdir().unwrap();";
      Setup "let root = repo.path();";
      Act "// The directory prefix must survive untracked path parsing verbat \
            im. let src = root.join(\" src\");";
      Act "fs::create_dir(&src).unwrap();";
      Act "run_git_setup(root, &[\"init\", \"-q\"]);";
      Act "run_git_setup(root, &[\"config\", \"diff.relative\", \"true\"]);";
      Act "run_git_setup(root, &[\"config\", \"core.quotePath\", \"false\"]);";
      Act "fs::write(root.join(\"same.txt\"), \"before\\n\").unwrap();";
      Act "fs::write(src.join(\"tracked.txt\"), \"before\\n\").unwrap();";
      Act "run_git_setup(root, &[\"add\", \"same.txt\", \" src/tracked.txt\"] \
            );";
      Act "fs::write(root.join(\"outside-猫.txt\"), \"outside\\n\").unwrap();";
      Setup "let (_, diff) = get_git_diff(&LOCAL_RUNNER, &src, /*permission_pro \
            file*/ None) .await .unwrap();";
      Check "assert!(diff.contains(\"outside-猫.txt\"));";
      Act "fs::write(root.join(\"same.txt\"), \"edited\\n\").unwrap();";
      Act "fs::write(src.join(\"tracked.txt\"), \"edited\\n\").unwrap();";
      Act "fs::write(src.join(\"same.txt\"), \"created\\n\").unwrap();";
      Setup "let from_root = get_git_diff(&LOCAL_RUNNER, root, /*permission_pro \
            file*/ None) .await .unwrap();";
      Setup "let from_src = get_git_diff(&LOCAL_RUNNER, &src, /*permission_prof \
            ile*/ None) .await .unwrap();";
      Check "assert_eq!(from_src, from_root);";
      Setup "let explicit = LocalRunner { explicit_worktree: Some(root.to_path_ \
            buf()), };";
      Check "assert_eq!( get_git_diff(&explicit, &src, /*permission_profile*/ N \
            one) .await .unwrap(), from_root );";
      Setup "let headers = from_src .1 .lines() .map(|line| codex_ansi_escape:: \
            ansi_escape_line(line).to_string()) .filter(|line| { line.starts_w \
            ith(\"...";
      Snapshot "insta::assert_snapshot!(headers, @r\" Staged diff --git a/ src/tra \
            cked.txt b/ src/tracked.txt diff --git a/same.txt b/same.txt Unsta \
            ged an..." ]

(* src/get_git_diff.rs:900 *)
let get_git_diff_does_not_fetch_missing_blobs () =
  scenario
    [ Setup "let tempdir = tempfile::tempdir().unwrap();";
      Setup "let repo = tempdir.path();";
      Act "run_git_setup(repo, &[\"init\", \"-q\"]);";
      Act "run_git_setup(repo, &[\"config\", \"remote.origin.promisor\", \"tr \
            ue\"]);";
      Act "run_git_setup(repo, &[\"config\", \"remote.origin.url\", \"ext::to \
            uch fetched\"]);";
      Act "run_git_setup(repo, &[\"config\", \"protocol.ext.allow\", \"always \
            \"]);";
      Act "run_git_setup( repo, &[ \"update-index\", \"--add\", \"--cacheinfo \
            \", \"100644,1111111111111111111111111111111111111111,missing\", ] \
            , );";
      Act "fs::write(repo.join(\"missing\"), \"changed\").unwrap();";
      Check "for profile in [Some(\":workspace\"), None] { get_git_diff(&LOCAL_ \
            RUNNER, repo, profile) .await .expect_err(\"missing blob\"); asser \
            t!(!repo...." ]

(* src/get_git_diff.rs:928 *)
let get_git_diff_does_not_execute_configured_filters_fsmonitor_or_hooks () =
  scenario
    [ Setup "let tempdir = tempfile::tempdir().expect(\"create temp directory\" \
            );";
      Setup "let repo = tempdir.path().join(\"repo\");";
      Act "fs::create_dir(&repo).expect(\"create test repository directory\") \
            ;";
      Act "run_git_setup(&repo, &[\"init\", \"-q\"]);";
      Act "run_git_setup(&repo, &[\"config\", \"user.name\", \"test\"]);";
      Act "run_git_setup(&repo, &[\"config\", \"user.email\", \"test@example. \
            com\"]);";
      Act "fs::write(repo.join(\".gitattributes\"), \"*.txt filter=x=y\\n\"). \
            expect(\"write attributes\");";
      Act "fs::write(repo.join(\"tracked.txt\"), \"before\\n\").expect(\"writ \
            e tracked file\");";
      Act "fs::write(repo.join(\"unchanged.txt\"), \"unchanged\\n\").expect( \
            \"write unchanged file\");";
      Act "run_git_setup( &repo, &[\"add\", \".gitattributes\", \"tracked.txt \
            \", \"unchanged.txt\"], );";
      Act "run_git_setup(&repo, &[\"commit\", \"-qm\", \"initial\"]);";
      Check "assert_eq!( get_git_diff(&LOCAL_RUNNER, &repo, /*permission_profil \
            e*/ None).await, Ok((true, String::new())) );";
      Setup "let filter_helper = tempdir.path().join(\"filter-helper.sh\");";
      Setup "let fsmonitor_helper = tempdir.path().join(\"fsmonitor-helper.sh\" \
            );";
      Setup "let hooks_dir = tempdir.path().join(\"hooks\");";
      Setup "let hook_helper = hooks_dir.join(\"post-index-change\");";
      Act "fs::create_dir(&hooks_dir).expect(\"create hooks directory\");";
      Act "write_marker_helper(&filter_helper);";
      Act "write_marker_helper(&fsmonitor_helper);";
      Act "write_marker_helper(&hook_helper);";
      Act "run_git_setup( &repo, &[ \"config\", \"filter.x=y.clean\", filter_ \
            helper.to_str().expect(\"filter helper path\"), ], );";
      Act "run_git_setup( &repo, &[ \"config\", \"filter.x=y.process\", filte \
            r_helper.to_str().expect(\"filter helper path\"), ], );";
      Act "run_git_setup(&repo, &[\"config\", \"filter.x=y.required\", \"true \
            \"]);";
      Act "run_git_setup( &repo, &[ \"config\", \"core.fsmonitor\", fsmonitor \
            _helper.to_str().expect(\"fsmonitor helper path\"), ], );";
      Act "run_git_setup( &repo, &[ \"config\", \"core.hooksPath\", hooks_dir \
            .to_str().expect(\"hooks directory path\"), ], );";
      Act "std::thread::sleep(Duration::from_secs(/*secs*/ 1));";
      Act "fs::write(repo.join(\"unchanged.txt\"), \"unchanged\\n\").expect( \
            \"refresh unchanged file\");";
      Act "fs::write(repo.join(\"tracked.txt\"), \"after\\n\").expect(\"modif \
            y tracked file\");";
      Act "fs::write(repo.join(\" café.txt\"), \"new work\\n\").expect(\"crea \
            te untracked file\");";
      Act "run_git_setup(&repo, &[\"init\", \"-q\", \"nested\"]);";
      Setup "let result = get_git_diff(&LOCAL_RUNNER, &repo, /*permission_profi \
            le*/ None) .await .expect(\"generate diff without invoking helpers \
            \");";
      Check "assert_eq!( ( result.1.contains(\"before\"), result.1.contains(\"a \
            fter\"), result.1.contains(\"new work\"), filter_helper.with_exten \
            sion(\"sh.ra..." ]

(* src/get_git_diff.rs:1017 *)
let get_git_diff_does_not_execute_helpers_while_checking_dirty_submodules () =
  scenario
    [ Setup "let tempdir = tempfile::tempdir().expect(\"create temp directory\" \
            );";
      Setup "let child = tempdir.path().join(\"child\");";
      Setup "let repo = tempdir.path().join(\"repo\");";
      Act "fs::create_dir(&child).expect(\"create child repository directory \
            \");";
      Act "fs::create_dir(&repo).expect(\"create parent repository directory \
            \");";
      Act "run_git_setup(&child, &[\"init\", \"-q\"]);";
      Act "run_git_setup(&child, &[\"config\", \"user.name\", \"test\"]);";
      Act "run_git_setup(&child, &[\"config\", \"user.email\", \"test@example \
            .com\"]);";
      Act "fs::write(child.join(\".gitattributes\"), \"*.txt filter=evil\\n\" \
            ) .expect(\"write child attributes\");";
      Act "fs::write(child.join(\"tracked.txt\"), \"before\\n\").expect(\"wri \
            te child tracked file\");";
      Act "run_git_setup(&child, &[\"add\", \".gitattributes\", \"tracked.txt \
            \"]);";
      Act "run_git_setup(&child, &[\"commit\", \"-qm\", \"initial\"]);";
      Act "run_git_setup(&repo, &[\"init\", \"-q\"]);";
      Act "run_git_setup(&repo, &[\"config\", \"user.name\", \"test\"]);";
      Act "run_git_setup(&repo, &[\"config\", \"user.email\", \"test@example. \
            com\"]);";
      Act "run_git_setup( &repo, &[ \"-c\", \"protocol.file.allow=always\",  \
            \"submodule\", \"add\", \"-q\", child.to_str().expect(\"child repo \
            sitory path\"), \"c...";
      Act "run_git_setup(&repo, &[\"commit\", \"-qm\", \"add submodule\"]);";
      Setup "let helper = tempdir.path().join(\"submodule-helper.sh\");";
      Act "write_marker_helper(&helper);";
      Setup "let checkout = repo.join(\"child\");";
      Act "run_git_setup( &checkout, &[ \"config\", \"filter.evil.clean\", he \
            lper.to_str().expect(\"submodule helper path\"), ], );";
      Act "run_git_setup(&checkout, &[\"config\", \"filter.evil.required\",  \
            \"true\"]);";
      Act "std::thread::sleep(Duration::from_secs(/*secs*/ 1));";
      Act "fs::write(checkout.join(\"tracked.txt\"), \"before\\n\").expect(\" \
            refresh child tracked file\");";
      Setup "let result = get_git_diff(&LOCAL_RUNNER, &repo, /*permission_profi \
            le*/ None) .await .expect(\"generate diff without inspecting submo \
            dule w...";
      Check "assert_eq!( (result.1, helper.with_extension(\"sh.ran\").exists()) \
            , (String::new(), false) );" ]

(* src/get_git_diff.rs:1074 *)
let git_command () =
  scenario
    [ Act "[ \"git\", \"-c\", codex_git_utils::SAFE_BARE_REPOSITORY_CONFIG,  \
            \"-c\", fsmonitor.git_config_arg(), \"-c\", DISABLE_HOOKS_CONFIG,  \
            ] .into_iter()..." ]

(* src/get_git_diff.rs:1090 *)
let git_probe_command () =
  scenario
    [ Act "[\"git\", \"-c\", codex_git_utils::SAFE_BARE_REPOSITORY_CONFIG] .i \
            nto_iter() .chain(args.iter().copied()) .map(str::to_string) .coll \
            ect()" ]

(* src/get_git_diff.rs:1098 *)
let filter_override_env () =
  scenario
    [ Act "HashMap::from([ (\"GIT_NO_LAZY_FETCH\".to_string(), Some(\"1\".to_ \
            string())), (\"GIT_ALLOW_PROTOCOL\".to_string(), Some(String::new( \
            ))), (\"GIT_..." ]

(* src/get_git_diff.rs:1132 *)
let run_git_setup () =
  scenario
    [ Setup "let output = ProcessCommand::new(\"git\") .args(args) .current_dir \
            (cwd) .env(\"GIT_CONFIG_GLOBAL\", \"/dev/null\") .output() .expect \
            (\"run git s...";
      Check "assert_eq!( output.status.code(), Some(0), \"git setup command fai \
            led: {args:?}\\nstdout:\\n{}\\nstderr:\\n{}\", String::from_utf8_l \
            ossy(&outpu..." ]

(* src/get_git_diff.rs:1149 *)
let write_marker_helper () =
  scenario
    [ Act "codex_utils_cargo_bin::write_executable( path, \"#!/bin/sh\\nprint \
            f ran >> \\\"$0.ran\\\"\\nexit 1\\n\", ) .expect(\"write helper sc \
            ript\");" ]

(* src/get_git_diff.rs:1157 *)
let assert_command_metadata () =
  scenario
    [ Check "for command in commands { assert_eq!(command.cwd.as_path(), cwd);  \
            if matches!( command.argv.get(3).map(String::as_str), Some(\"confi \
            g\" | \"..." ]

(* src/get_git_diff.rs:1174 *)
let fakeresponse_decl =
  "struct FakeResponse { argv, output }"

(* src/get_git_diff.rs:1179 *)
let fakerunner_decl =
  "struct FakeRunner { responses, commands }"

(* src/get_git_diff.rs:1223 *)
let local_runner_const =
  "const LOCAL_RUNNER: LocalRunner = LocalRunner { explicit_worktree: Non \
        e, }"

(* src/get_git_diff.rs:1227 *)
let localrunner_decl =
  "struct LocalRunner { explicit_worktree }"

(* ---- src/git_action_directives.rs ---- *)

(* src/git_action_directives.rs:215 *)
let strips_and_parses_git_action_directives () =
  scenario
    [ Setup "let parsed = parse_assistant_markdown( \"Done\\n\\n::git-stage{cwd \
            =\\\"/repo\\\"} ::git-push{cwd=\\\"/repo\\\" branch=\\\"feat/x\\\" \
            } ::git-stage{cwd=\\\"...";
      Check "assert_eq!(parsed.visible_markdown, \"Done\");";
      Check "assert_eq!( parsed.git_actions, vec![ GitActionDirective::Stage {  \
            cwd: \"/repo\".to_string(), }, GitActionDirective::Push { cwd: \"/ \
            repo\".to..." ]

(* src/git_action_directives.rs:244 *)
let hides_malformed_directives_without_materializing_rows () =
  scenario
    [ Setup "let parsed = parse_assistant_markdown(\"Done ::git-push{cwd=\\\"/r \
            epo\\\"}\", Path::new(\"/repo\"));";
      Check "assert_eq!(parsed.visible_markdown, \"Done\");";
      Check "assert!(parsed.git_actions.is_empty());" ]

(* src/git_action_directives.rs:252 *)
let parses_unquoted_git_flags_and_quoted_closing_braces () =
  scenario
    [ Setup "let cwd = Path::new(\"/repo\");";
      Setup "let parsed = parse_assistant_markdown( r#\"Done ::git-create-pr{cw \
            d=\"C:\\repo\" branch=\"feature/{rollout}\" isDraft=true}\"#, cwd, \
             );";
      Snapshot "insta::assert_snapshot!(parsed.visible_markdown, @\"Done\");";
      Check "assert_eq!( parsed.git_actions, vec![GitActionDirective::CreatePr  \
            { cwd: r\"C:\\repo\".to_string(), branch: \"feature/{rollout}\".to \
            _string(),..." ]

(* src/git_action_directives.rs:271 *)
let renders_code_comment_directives_as_markdown () =
  scenario
    [ Setup "let parsed = parse_assistant_markdown( concat!( \"Found two issues \
            .\\n\\n\", r#\"::code-comment{title=\"Fix body= parsing\" body=\"C \
            :\\temp says \\...";
      Snapshot "insta::assert_snapshot!(\"code_comment_directive_fallback\", parse \
            d.visible_markdown);";
      Check "assert_eq!( parsed.git_actions, vec![GitActionDirective::Stage { c \
            wd: \"/repo\".to_string() }], );" ]

(* src/git_action_directives.rs:292 *)
let preserves_non_directive_and_malformed_code_comment_text () =
  scenario
    [ Setup "let markdown = \"Mention `::code-comment{title=\\\"Example\\\"}` a \
            nd `::git-push}` inline.\\n::code-comment{title=\\\"Missing body\\ \
            \" file=\\\"/repo...";
      Setup "let parsed = parse_assistant_markdown(markdown, Path::new(\"/repo \
            \"));";
      Check "assert_eq!(parsed.visible_markdown, markdown);" ]

(* src/git_action_directives.rs:300 *)
let last_created_branch_cwd_uses_the_last_matching_directive () =
  scenario
    [ Setup "let parsed = parse_assistant_markdown( \"::git-create-branch{cwd= \
            \\\"/first\\\" branch=\\\"first\\\"}\\n::git-push{cwd=\\\"/repo\\ \
            \" branch=\\\"first\\\"}\\...";
      Check "assert_eq!(parsed.last_created_branch_cwd(), Some(\"/second\"));" ]

(* ---- src/goal_display.rs ---- *)

(* src/goal_display.rs:70 *)
let format_goal_elapsed_seconds_is_compact () =
  scenario
    [ Check "assert_eq!(format_goal_elapsed_seconds(/*seconds*/ 0), \"0s\");";
      Check "assert_eq!(format_goal_elapsed_seconds(/*seconds*/ 59), \"59s\");";
      Check "assert_eq!(format_goal_elapsed_seconds(/*seconds*/ 60), \"1m\");";
      Check "assert_eq!(format_goal_elapsed_seconds(30 * 60), \"30m\");";
      Check "assert_eq!(format_goal_elapsed_seconds(90 * 60), \"1h 30m\");";
      Check "assert_eq!(format_goal_elapsed_seconds(2 * 60 * 60), \"2h\");";
      Setup "let just_before_one_day = 24 * 60 * 60 - 1;";
      Check "assert_eq!(format_goal_elapsed_seconds(just_before_one_day), \"23h \
             59m\");";
      Setup "let one_day = 24 * 60 * 60;";
      Check "assert_eq!(format_goal_elapsed_seconds(one_day), \"1d 0h 0m\");";
      Setup "let almost_three_days = 2 * 24 * 60 * 60 + 23 * 60 * 60 + 42 * 60;";
      Check "assert_eq!(format_goal_elapsed_seconds(almost_three_days), \"2d 23 \
            h 42m\");" ]

(* src/goal_display.rs:87 *)
let test_thread_goal () =
  scenario
    [ Act "ThreadGoal { thread_id: \"thread-1\".to_string(), objective: \"Com \
            plete the task described in ../gameboy-long-running-prompt5.txt\"  \
            .to_strin..." ]

(* src/goal_display.rs:102 *)
let goal_usage_summary_formats_time_and_budgeted_tokens () =
  scenario
    [ Check "assert_eq!( goal_usage_summary(&test_thread_goal( /*token_budget*/ \
             Some(50_000), /*tokens_used*/ 63_876, )), \"Objective: Complete t \
            he tas..." ]

(* ---- src/ide_context.rs ---- *)

(* src/ide_context.rs:60 *)
let deserializes_existing_ide_context_shape () =
  scenario
    [ Setup "let value = json!({ \"activeFile\": { \"label\": \"lib.rs\", \"pat \
            h\": \"src/lib.rs\", \"fsPath\": \"/repo/src/lib.rs\", \"selection \
            \": { \"start\": { \"lin...";
      Setup "let context: IdeContext = serde_json::from_value(value).expect(\"d \
            eserialize ide context\");";
      Check "assert_eq!( context, IdeContext { active_file: Some(ActiveFile { d \
            escriptor: FileDescriptor { label: \"lib.rs\".to_string(), path:  \
            \"src/lib..." ]

(* ---- src/image_decode_tests.rs ---- *)

(* src/image_decode_tests.rs:14 *)
let write_fixture () =
  scenario
    [ Act "if let Some(orientation) = orientation { // A little-endian EXIF d \
            irectory with a single orientation entry. let mut exif = b\"II\\x2 \
            a\\0\\x08...";
      Act "encoder .write_image( &[0, 40, 80, 120, 160, 200], /*width*/ 3, /* \
            height*/ 2, image::ExtendedColorType::L8, ) .unwrap();" ]

(* src/image_decode_tests.rs:31 *)
let check_orientation () =
  scenario
    [ Setup "let mut png = Vec::new();";
      Act "write_fixture(PngEncoder::new(&mut png), orientation);";
      Setup "let mut jpeg = Vec::new();";
      Act "write_fixture(JpegEncoder::new(&mut jpeg), orientation);";
      Check "for (data, format) in [(png, ImageFormat::Png), (jpeg, ImageFormat \
            ::Jpeg)] { let raw = image::load_from_memory_with_format(&data, fo \
            rmat)..." ]

(* src/image_decode_tests.rs:53 *)
let decodes_images_in_display_orientation () =
  scenario
    [ Act "check_orientation(/*orientation*/ None, DynamicImage::clone);";
      Act "check_orientation(Some(1), DynamicImage::clone);";
      Act "check_orientation(Some(2), DynamicImage::fliph);";
      Act "check_orientation(Some(3), DynamicImage::rotate180);";
      Act "check_orientation(Some(4), DynamicImage::flipv);";
      Act "check_orientation(Some(5), |image| image.rotate90().fliph());";
      Act "check_orientation(Some(6), DynamicImage::rotate90);";
      Act "check_orientation(Some(7), |image| image.rotate270().fliph());";
      Act "check_orientation(Some(8), DynamicImage::rotate270);" ]

(* src/image_decode_tests.rs:66 *)
let rejects_images_larger_than_the_pixel_budget () =
  scenario
    [ Setup "let mut jpeg = Vec::new();";
      Act "write_fixture(JpegEncoder::new(&mut jpeg), /*orientation*/ None);";
      Setup "let reader = ImageReader::with_format(Cursor::new(jpeg), ImageForm \
            at::Jpeg);";
      Setup "let mut limits = Limits::default();";
      Act "limits.max_alloc = Some(5);";
      Check "// The fixture has six grayscale pixels. assert!(matches!( decode_ \
            oriented(reader, limits), Err(image::ImageError::Limits(_)) ));" ]

let all_scenarios =
  [ diff_profile_after_live_reattachment ();
    get_git_diff_returns_not_git_for_non_git_cwd ();
    get_git_diff_preserves_profiled_worktree_discovery_errors ();
    get_git_diff_disables_helpers_for_tracked_and_untracked_diffs ();
    get_git_diff_preserves_builtin_fsmonitor_for_diff_workflow ();
    get_git_diff_accepts_diff_exit_code_one ();
    get_git_diff_rejects_unexpected_git_diff_status ();
    staged_changes_remain_visible_when_reversed_in_the_working_tree ();
    subdirectory_diff_matches_worktree_root ();
    get_git_diff_does_not_fetch_missing_blobs ();
    get_git_diff_does_not_execute_configured_filters_fsmonitor_or_hooks ();
    get_git_diff_does_not_execute_helpers_while_checking_dirty_submodules ();
    git_command ();
    git_probe_command ();
    filter_override_env ();
    run_git_setup ();
    write_marker_helper ();
    assert_command_metadata ();
    strips_and_parses_git_action_directives ();
    hides_malformed_directives_without_materializing_rows ();
    parses_unquoted_git_flags_and_quoted_closing_braces ();
    renders_code_comment_directives_as_markdown ();
    preserves_non_directive_and_malformed_code_comment_text ();
    last_created_branch_cwd_uses_the_last_matching_directive ();
    format_goal_elapsed_seconds_is_compact ();
    test_thread_goal ();
    goal_usage_summary_formats_time_and_budgeted_tokens ();
    deserializes_existing_ide_context_shape ();
    write_fixture ();
    check_orientation ();
    decodes_images_in_display_orientation ();
    rejects_images_larger_than_the_pixel_budget () ]

(* ---- executable semantic pins ---- *)
(* Git diff argv/exit-code/filter-override semantics,
   git-action directive parsing, goal elapsed/summary
   wording, IDE prompt shape and preview sizing. *)
let git_diff_directives_goal_image_pin =
  let module G = Codex_git_diff_command in
  let output exit_code stdout stderr =
    { G.exit_code; G.stdout; G.stderr }
  in
  G.capture_diff_args [ "--cached" ]
  = [ "diff"; "--no-textconv"; "--no-ext-diff";
      "--submodule=short"; "--ignore-submodules=dirty"; "--color";
      "--cached" ]
  && G.capture_diff_result [] (output 1 "diff" "") = Ok (output 1 "diff" "")
  && G.capture_diff_result [] (output 2 "" "boom")
     = Error
         "git [\"diff\", \"--no-textconv\", \"--no-ext-diff\", \
          \"--submodule=short\", \"--ignore-submodules=dirty\", \
          \"--color\"] failed with status 2"
  && G.filter_config_overrides
       (output 0 "filter.evil.clean\x00filter.evil.process\x00" "")
     = Ok
         [ ("filter.evil.clean", ""); ("filter.evil.process", "");
           ("filter.evil.required", "false") ]
  && G.filter_config_overrides (output 1 "" "") = Ok []
  && G.format_diff ~staged:"" ~working_tree:"wt" = "wt"
  && G.format_diff ~staged:"s" ~working_tree:""
     = "\x1b[1mStaged\x1b[0m\ns"
  && G.untracked_step ~decoded:(Some "nested/") "nested/"
     = G.Skip_directory
  && G.untracked_step ~decoded:None "bad\\303\\251"
     = G.Warn_unsupported
         "Warning: incomplete diff. Unsupported untracked path \
          bad\\303\\251.\n"
  && (let module D = Codex_git_goal_status_format_surface in
      let directive name attributes =
        { D.name; D.attributes; D.raw = "" }
      in
      D.parse_git_action
        (directive "git-create-branch"
           [ ("cwd", "/repo"); ("branch", "feat") ])
      = Some (D.Create_branch ("/repo", "feat"))
      && D.parse_git_action (directive "git-stage" [])
         = None
      && D.last_created_branch_cwd
           { D.visible_markdown = "";
             D.git_actions =
               [ D.Create_branch ("/first", "a");
                 D.Stage "/repo";
                 D.Create_branch ("/last", "b") ] }
         = Some "/last")
  && Codex_precision_clock_color_goal.format_goal_elapsed_seconds
       (-5)
     = "0s"
  && Codex_precision_clock_color_goal.format_goal_elapsed_seconds
       5400
     = "1h 30m"
  && Codex_precision_clock_color_goal.format_goal_elapsed_seconds
       86400
     = "1d 0h 0m"
  && Codex_precision_clock_color_goal.goal_usage_summary
       ~objective:"ship" ~time_used_seconds:65
       ~token_budget:(Some 10000) ~tokens_used:1500
     = "Objective: ship Time: 1m. Tokens: 1.5K/10K."
  && Codex_app_info_backend_cli.preview_size ~width:1536 ~height:768
     = (768, 384)
  && Codex_app_info_backend_cli.preview_size ~width:100 ~height:50
     = (100, 50)
  && Codex_app_info_backend_cli.ide_context_prompt
       { Codex_app_info_backend_cli.active_file = None;
         open_tabs = [] }
     = ""
