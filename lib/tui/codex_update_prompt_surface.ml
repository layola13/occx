(* Update prompt surface (fix round nine, entry 31).
   Upstream: tui/src/update_prompt.rs + updates.rs +
   updates_cache.rs + update_versions.rs + update_action.rs
   at 52baeae. The prompt shows at startup when
   check_for_update_on_startup is on, the cached
   CODEX_HOME/version.json latest_version parses newer
   than the running version (plain x.y.z parse; a
   prerelease running version like 0.164.0-alpha.9 does
   not parse, so the oracle never prompts -- measured
   PTY tui9 updateprompt), the version was not dismissed,
   and an update action exists for the install method
   (CODEX_MANAGED_BY_* env, standalone layout).
   ococ reuse: picker option list shape (tui_dialog). *)

let release_notes_url =
  "https://github.com/openai/codex/releases/latest"

(* update_versions.rs parse_version: trim (Unicode
   White_Space), split '.', first three components must
   parse as u64 (Rust u64::from_str: optional leading +,
   digits only; 0x.., underscores and signs other than a
   leading + are errors, as is overflow beyond the
   replica int range); further components are ignored. *)
let parse_u64_rust text =
  let digits =
    if String.length text > 0 && text.[0] = '+' then
      String.sub text 1 (String.length text - 1)
    else text
  in
  if
    digits = ""
    || not
         (String.for_all
            (fun c -> c >= '0' && c <= '9')
            digits)
  then None
  else int_of_string_opt digits

let parse_version v =
  match String.split_on_char '.'
       (Codex_markdown_table_render.trim_whitespace v) with
  | maj :: min :: pat :: _ -> (
      match
        ( parse_u64_rust maj,
          parse_u64_rust min,
          parse_u64_rust pat )
      with
      | Some a, Some b, Some c -> Some (a, b, c)
      | _ -> None)
  | _ -> None

let is_newer ~latest ~current =
  match (parse_version latest, parse_version current) with
  | Some l, Some c -> Some (l > c)
  | _ -> None

let is_source_build_version v = parse_version v = Some (0, 0, 0)

type version_info = {
  latest_version : string;
  last_checked_at : string;
  dismissed_version : string option;
}

let json_string_field text field =
  let key = "\"" ^ field ^ "\"" in
  let n = String.length text and m = String.length key in
  let rec find i =
    if i + m > n then None
    else if String.sub text i m = key then Some (i + m)
    else find (i + 1)
  in
  match find 0 with
  | None -> None
  | Some i ->
      let rec skip j =
        if
          j < n
          && (text.[j] = ' ' || text.[j] = ':' || text.[j] = '\t'
              || text.[j] = '\n')
        then skip (j + 1)
        else j
      in
      let j = skip i in
      if j < n && text.[j] = '"' then
        match String.index_from_opt text (j + 1) '"' with
        | Some k -> Some (String.sub text (j + 1) (k - j - 1))
        | None -> None
      else None

let read_version_info codex_home =
  let path = Filename.concat codex_home "version.json" in
  match Codex_session_supply.read_file path with
  | None -> None
  | Some text -> (
      match json_string_field text "latest_version" with
      | None -> None
      | Some latest ->
          Some
            { latest_version = latest;
              last_checked_at =
                Option.value
                  (json_string_field text "last_checked_at")
                  ~default:"1970-01-01T00:00:00Z";
              dismissed_version =
                json_string_field text "dismissed_version" })

(* updates_cache.rs dismiss_version: preserve latest +
   last_checked_at, set dismissed_version, one JSON line. *)
let dismiss_version codex_home version =
  let info =
    match read_version_info codex_home with
    | Some info -> info
    | None ->
        { latest_version = version;
          last_checked_at = "1970-01-01T00:00:00Z";
          dismissed_version = None }
  in
  let line =
    Printf.sprintf
      "{\"latest_version\":%S,\"last_checked_at\":%S,\"dismissed_version\":%S}\n"
      info.latest_version info.last_checked_at version
  in
  try
    let oc =
      open_out_bin (Filename.concat codex_home "version.json")
    in
    output_string oc line;
    close_out oc
  with _ -> ()

type update_action =
  | Npm_global_latest
  | Bun_global_latest
  | Vite_plus_global_latest
  | Pnpm_global_latest
  | Brew_upgrade
  | Standalone_unix

let command_str = function
  | Npm_global_latest -> "npm install -g @openai/codex"
  | Bun_global_latest -> "bun install -g @openai/codex"
  | Vite_plus_global_latest -> "vp install -g @openai/codex"
  | Pnpm_global_latest -> "pnpm add -g @openai/codex"
  | Brew_upgrade -> "brew upgrade --cask codex"
  | Standalone_unix ->
      "sh -c 's=$(curl -fsSL https://chatgpt.com/codex/install.sh) \
       && CODEX_NON_INTERACTIVE=1 eval \"$s\"'"

(* install-context method override env, in upstream order. *)
let update_action_of_env () =
  if Sys.getenv_opt "CODEX_MANAGED_BY_VITE_PLUS" <> None then
    Some Vite_plus_global_latest
  else if Sys.getenv_opt "CODEX_MANAGED_BY_PNPM" <> None then
    Some Pnpm_global_latest
  else if Sys.getenv_opt "CODEX_MANAGED_BY_NPM" <> None then
    Some Npm_global_latest
  else if Sys.getenv_opt "CODEX_MANAGED_BY_BUN" <> None then
    Some Bun_global_latest
  else None

(* get_upgrade_version_for_popup, minus the background
   network refresh (integrator/root owns fetching; the
   cached value decides this run upstream too). *)
let upgrade_version_for_popup ~codex_home ~current_version
    ~check_on_startup =
  if (not check_on_startup) || is_source_build_version current_version
  then None
  else
    match read_version_info codex_home with
    | None -> None
    | Some info ->
        if
          is_newer ~latest:info.latest_version ~current:current_version
          <> Some true
        then None
        else if info.dismissed_version = Some info.latest_version then
          None
        else Some info.latest_version

type selection = Update_now | Not_now | Dont_remind

let next_selection = function
  | Update_now -> Not_now
  | Not_now -> Dont_remind
  | Dont_remind -> Update_now

let prev_selection = function
  | Update_now -> Dont_remind
  | Not_now -> Update_now
  | Dont_remind -> Not_now

let selection_index = function
  | Update_now -> 0
  | Not_now -> 1
  | Dont_remind -> 2

(* Prompt lines (update_prompt.rs render + snapshot):
   blank, title, release notes, blank, numbered options
   with > on the highlighted row, blank, hint. The
   menu surface paints from the top of the frame. *)
let lines ~current_version ~latest_version ~action ~highlighted =
  let options =
    [ Printf.sprintf "Update now (runs `%s`)" (command_str action);
      "Skip";
      "Skip until next version" ]
  in
  [ "";
    Printf.sprintf "  Update available \xc2\xb7 %s \xe2\x86\x92 %s"
      current_version latest_version;
    "  Release notes: " ^ release_notes_url;
    "" ]
  @ List.mapi
      (fun i label ->
        Printf.sprintf "%s %d. %s"
          (if i = selection_index highlighted then "\xe2\x80\xba"
           else " ")
          (i + 1) label)
      options
  @ [ ""; "  enter continue \xc2\xb7 esc skip" ]
