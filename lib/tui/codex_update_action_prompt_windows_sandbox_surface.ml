(* Update action and prompt, Windows sandbox config.
   Upstream: update_action.rs (3 residual declarations),
   update_prompt.rs (4) and windows_sandbox.rs (4)
   non-test bodies at 52baeae.  Host effects are explicit
   plans; command lines and wording follow upstream.
   ococ overlap: mini shapes registered only; no
   replacement. *)

(* Upstream declarations transcribed: from_install_context,
   command_args, get_update_action, RELEASE_NOTES_URL,
   run_update_prompt_if_needed, UpdateSelection,
   UpdatePromptScreen, WindowsSandboxConfig, from_responses,
   requires_elevated, host_from_environments *)

(* ---- update_action.rs ---- *)

let update_action_from_install_context = function
  | "Npm" -> Some "NpmGlobalLatest"
  | "Bun" -> Some "BunGlobalLatest"
  | "VitePlus" -> Some "VitePlusGlobalLatest"
  | "Pnpm" -> Some "PnpmGlobalLatest"
  | "Brew" -> Some "BrewUpgrade"
  | "StandaloneUnix" -> Some "StandaloneUnix"
  | "StandaloneWindows" -> Some "StandaloneWindows"
  | _ -> None

let update_command_args = function
  | "NpmGlobalLatest" -> ("npm", [ "install"; "-g"; "@openai/codex" ])
  | "BunGlobalLatest" -> ("bun", [ "install"; "-g"; "@openai/codex" ])
  | "VitePlusGlobalLatest" ->
      ("vp", [ "install"; "-g"; "@openai/codex" ])
  | "PnpmGlobalLatest" -> ("pnpm", [ "add"; "-g"; "@openai/codex" ])
  | "BrewUpgrade" -> ("brew", [ "upgrade"; "--cask"; "codex" ])
  | "StandaloneUnix" ->
      ( "sh",
        [ "-c";
          "s=$(curl -fsSL https://chatgpt.com/codex/install.sh) \
           && CODEX_NON_INTERACTIVE=1 eval \"$s\"" ] )
  | "StandaloneWindows" ->
      ( "powershell",
        [ "-ExecutionPolicy"; "Bypass"; "-c";
          "$env:CODEX_NON_INTERACTIVE=1; irm \
           https://chatgpt.com/codex/install.ps1 | iex" ] )
  | _ -> ("codex", [])

let get_update_action_plan = `From_current_install_context

(* ---- update_prompt.rs ---- *)

let release_notes_url =
  "https://github.com/openai/codex/releases/latest"

(* No upgrade version or no update action continues
   silently; paste/focus-lost/mouse are ignored, draw-like
   events redraw, stream end breaks. *)
let run_update_prompt_plan ~has_version ~has_action ~event =
  if (not has_version) || not has_action then `Continue
  else
    match event with
    | "Key" -> `Handle_key_base_layout
    | "Paste" | "FocusLost" | "Mouse" -> `Ignore
    | "Draw" | "Resume" | "Resize" | "FocusGained" -> `Redraw
    | _ -> `Break

type update_selection = Update_now | Not_now | Dont_remind

type update_prompt_screen = {
  ups_latest_version : string;
  ups_current_version : string;
  ups_update_action : string;
  ups_highlighted : update_selection;
  ups_selection : update_selection option;
}

(* ---- windows_sandbox.rs ---- *)

type windows_sandbox_config = {
  wsc_mxc_selected : bool;
  wsc_mode : string option;
  wsc_requirements : string list option option;
}

(* MXC selection suppresses the legacy feature fallback;
   otherwise elevated, then experimental, then
   enable-experimental feature flags pick the mode. *)
let windows_sandbox_from_responses_plan ~mxc_selected
    ~configured_mode ~features =
  let mode =
    match configured_mode with
    | Some _ as mode -> mode
    | None ->
        if mxc_selected then None
        else
          List.find_map
            (fun (key, mode) ->
              if List.mem key features then Some mode else None)
            [ ("elevated_windows_sandbox", "Elevated");
              ("experimental_windows_sandbox", "Unelevated");
              ("enable_experimental_windows_sandbox",
               "Unelevated") ]
  in
  (mxc_selected, mode)

(* Elevated is required only when a requirements list was
   actually loaded (Some (Some _)). *)
let windows_sandbox_requires_elevated config =
  config.wsc_mode = Some "Elevated"
  && (match config.wsc_requirements with
      | Some (Some _) -> true
      | _ -> false)

let windows_sandbox_host_from_environments = function
  | None | Some [] -> "Unknown"
  | Some environments ->
      let local = List.mem "local" environments in
      let remote =
        List.exists (fun id -> id <> "local") environments
      in
      (match (local, remote) with
       | true, false -> "Local"
       | true, true -> "Mixed"
       | false, true -> "Remote"
       | false, false -> "Unknown")
