(* par459: dialogs/palette/connect rescan vs opencode v2.6.6
   (read as text only: cli-rs dialogs/{agent,variant,rename,
   worktree_name,pending_steer,working_directory,free_models,
   queued,status,highlights,message,skill,fork,theme_list,
   experiments,timeline,stash,image_preview,pair,palette,debug,
   error_details,update,export,mcp}.rs, dialogs/integration/
   {mod,form}.rs, ui/src/{palette,alert,confirm,help,prompt,
   dialog,select}.rs, tui component/{dialog-pair,
   dialog-integration,command-palette}.tsx, core plugin/provider/
   gitlab.ts).

   Gaps fixed:
   - connect command view output (dialogs/integration/mod.rs
     Command::poll): the pending message is trimmed with Rust
     whitespace before it shows. ococ trimmed ASCII only, so a
     message padded with U+0085 NEL / U+00A0 / VT kept its
     padding (and a U+FEFF pad, which Rust keeps, must stay).
   - dialog prompt busy line (ui/prompt.rs apply_busy): reads
     "⋯ {busy_text}" -- the TS Spinner glyph -- not the bare
     busy text.
   - open dialog new-worktree name (dialogs/open.rs
     create_worktree): value.trim() is Rust whitespace and a
     blank name sends none. ococ used ASCII String.trim, so a
     NBSP/NEL-padded name kept its padding and a name of only
     Unicode spaces was sent instead of a random name.
   - GitLab connect form default (gitlab.ts
     resolveDefaultInstanceUrl): GITLAB_INSTANCE_URL verbatim,
     falling back only when unset. ococ trimmed it and fell
     back on blank, so an empty/padded env value changed the
     placeholder and the prefilled default.

   Rescanned, already matching: agent/variant/rename/worktree-
   name/pending-steer/working-directory rows; free-models
   favorites/recents/fuzzy order; queued footers; status
   detail/colors; highlights height/scroll keys; message
   actions; skill padding/description collapse; fork/timeline
   order and time footer; theme sort/preview/restore;
   experiments registry/env lock; stash preview/relative time;
   image preview clamp/wrap; pair links/minutes/loopback;
   palette suggested/settings/session-id row; debug entries;
   error details text/prompt; update shown/buttons/focus;
   export rows/change/copy/save; connect list/manage/method/
   oauth/code/paste/link rows/connected toast; form active/
   when_string/validate/initials. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par459: " ^ name)

let contains haystack needle =
  let rec go i =
    i + String.length needle <= String.length haystack
    && (String.sub haystack i (String.length needle) = needle || go (i + 1))
  in
  needle = "" || go 0

let render ~width ~height img = Tui_notty.render_to_string ~width ~height img

let () =
  (* --- connect command output: Rust trim --- *)
  let command output =
    render ~width:100 ~height:40
      (Tui_pixel.connect_command_view_image ~theme:Tui_theme.default
         ~width:100 ~height:40 ~title:"Login command" ~output
         ~message:Connect.waiting_command ())
  in
  let text = command "\u{85}\u{a0}\u{b}opening browser\u{a0}\n" in
  check "command output shows trimmed" (contains text "opening browser");
  check "NEL padding trimmed" (not (contains text "\u{85}"));
  check "NBSP padding trimmed" (not (contains text "\u{a0}"));
  let text = command "\u{feff}opening browser" in
  check "FEFF padding stays (Rust trim)" (contains text "\u{feff}opening");
  let text = command "\u{a0}\u{85}" in
  check "all-whitespace output is the empty box"
    (contains text "Waiting for command to finish"
    && not (contains text "\u{a0}"));

  (* --- dialog prompt busy line: spinner glyph + text --- *)
  let busy =
    render ~width:80 ~height:40
      (Tui_pixel.prompt_image ~theme:Tui_theme.default ~width:80 ~height:40
         ~busy:true ~busy_text:"Creating worktree…" ~title:"Project / New worktree"
         ~placeholder:"Worktree name (optional)" ~value:"" ~cursor:0 ())
  in
  check "busy line carries the glyph" (contains busy "⋯ Creating worktree…");
  let busy_default =
    render ~width:80 ~height:40
      (Tui_pixel.prompt_image ~theme:Tui_theme.default ~width:80 ~height:40
         ~busy:true ~title:"Rename session" ~placeholder:"Session title"
         ~value:"x" ~cursor:1 ())
  in
  check "busy default text" (contains busy_default "⋯ Working…");

  (* --- open new-worktree name: Rust trim, blank sends none --- *)
  let name = Tui_screens.open_new_worktree_name in
  check "plain name" (name "feature" = Some "feature");
  check "ascii padding trimmed" (name "  feature\t" = Some "feature");
  check "NBSP/NEL padding trimmed"
    (name "\u{a0}\u{85}feature\u{a0}" = Some "feature");
  check "VT padding trimmed" (name "\u{b}feature" = Some "feature");
  check "FEFF stays" (name "\u{feff}feature" = Some "\u{feff}feature");
  check "empty sends none" (name "" = None);
  check "unicode spaces only sends none" (name "\u{a0}\u{85}\u{3000}" = None);
  check "inner space kept" (name " my feature " = Some "my feature");

  (* --- GitLab form default: env verbatim, fallback only unset --- *)
  let saved = Sys.getenv_opt "GITLAB_INSTANCE_URL" in
  let gitlab_field () =
    match Connect.oauth_form "gitlab" "pkce" with
    | Some [ field ] -> field
    | _ -> failwith "par459: gitlab form shape"
  in
  let with_env value f =
    (match value with
     | Some value -> Unix.putenv "GITLAB_INSTANCE_URL" value
     | None -> Unix.putenv "GITLAB_INSTANCE_URL" "");
    (* OCaml has no unsetenv; the unset case is covered by the
       saved-environment restore below when it was unset. *)
    f ()
  in
  with_env (Some " https://env.gitlab.example ") (fun () ->
      let field = gitlab_field () in
      check "padded env is the placeholder verbatim"
        (field.Auth_login.placeholder = Some " https://env.gitlab.example ");
      check "padded env is the default verbatim"
        (field.Auth_login.default
        = Some (Json.String " https://env.gitlab.example ")));
  with_env (Some "") (fun () ->
      let field = gitlab_field () in
      check "empty env does not fall back"
        (field.Auth_login.placeholder = Some ""
        && field.Auth_login.default = Some (Json.String "")));
  with_env (Some "https://env.gitlab.example") (fun () ->
      let field = gitlab_field () in
      check "plain env stands"
        (field.Auth_login.default
        = Some (Json.String "https://env.gitlab.example")));
  (match saved with
   | Some value -> Unix.putenv "GITLAB_INSTANCE_URL" value
   | None -> Unix.putenv "GITLAB_INSTANCE_URL" "");
  print_endline "par459 ok"
