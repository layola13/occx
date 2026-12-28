(* Onboarding depth transcription (T7 stub-clearing round).
   Upstream: codex-rs/tui/src/onboarding/{mod,keys,welcome,
   auth,auth/headless_chatgpt_login,bedrock,gcp,gateway,
   gateway_login,provider_setup,directory_trust,
   trust_directory,onboarding_screen}.rs at 52baeae.
   No login flow is exercised; state machines/wording only.
   ococ reuse: lib/tui_dialog.ml picker + lib/tui_input.ml
   editor are engines at wiring; onboarding surface is codex.
   Codex_onboarding_resume_pager holds first-pass welcome/trust rendering. *)

(* ---- mod.rs ---- *)
let setup_connection_lost =
  "Codex lost its connection during setup. Restart Codex to continue."

(* ---- keys.rs: fixed pre-config shortcuts ---- *)
let move_up_keys = [ "up"; "k" ]
let move_down_keys = [ "down"; "j" ]
let select_first_keys = [ "1"; "y" ]
let select_second_keys = [ "2"; "n" ]
let select_third_keys = [ "3" ]
let select_fourth_keys = [ "4" ]
let confirm_keys = [ "enter" ]
let cancel_keys = [ "esc" ]
let copy_link_keys = [ "c" ]
let quit_keys = [ "q"; "ctrl-c"; "ctrl-d" ]
let toggle_animation_keys = [ "ctrl-."; "ctrl-shift-." ]

let onboarding_key_action key =
  if List.mem key move_up_keys then Some `Move_up
  else if List.mem key move_down_keys then Some `Move_down
  else if List.mem key select_first_keys then Some (`Select 0)
  else if List.mem key select_second_keys then Some (`Select 1)
  else if List.mem key select_third_keys then Some (`Select 2)
  else if List.mem key select_fourth_keys then Some (`Select 3)
  else if List.mem key confirm_keys then Some `Confirm
  else if List.mem key cancel_keys then Some `Cancel
  else if List.mem key quit_keys then Some `Quit
  else if List.mem key toggle_animation_keys then
    Some `Toggle_animation
  else None

(* ---- welcome.rs ---- *)
let min_animation_height = 41
let min_animation_width = 64
let animation_width = 60
let animation_height = 21

let welcome_title = "Welcome to Codex, OpenAI's command-line coding agent"

let welcome_shows_animation ~width ~height ~animations_enabled =
  animations_enabled && width >= min_animation_width
  && height >= min_animation_height

type step_state = Step_incomplete | Step_complete

(* ---- provider_setup.rs ---- *)
type field_display =
  | Focused
  | Unfocused
  | Focused_secret
  | Unfocused_secret

type provider_input = { value : string; cursor : int }

let provider_input_new = { value = ""; cursor = 0 }
let provider_input_of text = { value = text; cursor = String.length text }

let provider_input_value i =
  (* provider_setup.rs value: Rust str::trim
     (Unicode White_Space), not OCaml String.trim. *)
  let v = Codex_markdown_table_render.trim_whitespace i.value in
  if v = "" then None else Some v

let provider_input_insert i text =
  let before = String.sub i.value 0 i.cursor in
  let after =
    String.sub i.value i.cursor (String.length i.value - i.cursor)
  in
  {
    value = before ^ text ^ after;
    cursor = i.cursor + String.length text;
  }

let provider_input_backspace i =
  if i.cursor = 0 then i
  else
    {
      value =
        String.sub i.value 0 (i.cursor - 1)
        ^ String.sub i.value i.cursor
            (String.length i.value - i.cursor);
      cursor = i.cursor - 1;
    }

(* Field line: "> label: value" focused, secret masked. *)
let provider_field_line ~label ~placeholder ~display input =
  let shown =
    if input.value = "" then placeholder
    else
      match display with
      | Focused_secret | Unfocused_secret ->
          String.concat "" (List.init ((String.length input.value)) (fun _ -> "•"))
      | Focused | Unfocused -> input.value
  in
  let marker =
    match display with Focused | Focused_secret -> "> " | _ -> "  "
  in
  marker ^ label ^ shown

(* move_provider_field: Tab/Down next, Shift-Tab/Up prev,
   wrapping over count fields. *)
let move_provider_field key ~selected ~count =
  if count <= 0 then (selected, false)
  else
    match key with
    | "tab" | "down" -> ((selected + 1) mod count, true)
    | "shift-tab" | "up" ->
        ((selected - 1 + count) mod count, true)
    | _ -> (selected, false)

(* ---- auth.rs ---- *)
let api_key_disabled_message = "API key login is disabled."

type sign_in_option =
  | Opt_chatgpt
  | Opt_device_code
  | Opt_other_methods
  | Opt_api_key
  | Opt_bedrock
  | Opt_gcp
  | Opt_gateway

let sign_in_option_is_alternative = function
  | Opt_chatgpt | Opt_device_code -> false
  | _ -> true

let sign_in_option_label = function
  | Opt_chatgpt -> "Sign in with ChatGPT"
  | Opt_device_code -> "Sign in with Device Code"
  | Opt_other_methods -> "Sign in another way"
  | Opt_api_key -> "Use an API key"
  | Opt_bedrock -> "Use Amazon Bedrock"
  | Opt_gcp -> "Use Google Cloud Vertex AI"
  | Opt_gateway -> "Use a custom provider or gateway"

let sign_in_option_description = function
  | Opt_chatgpt ->
      "Usage included with Plus, Pro, Business, and Enterprise plans"
  | Opt_device_code ->
      "Sign in from another device with a one-time code"
  | Opt_other_methods -> "Use an API key or another provider"
  | Opt_api_key -> "Pay for what you use"
  | Opt_bedrock -> "Connect using your AWS credentials"
  | Opt_gcp -> "Connect using your Google Cloud credentials"
  | Opt_gateway -> "Choose a saved configuration or create a new one"

type api_key_input = {
  key_value : string;
  prepopulated_from_env : bool;
}

type continue_in_browser = { login_id : string; auth_url : string }

type continue_with_device_code = {
  request_id : string;
  device_login_id : string option;
  verification_url : string option;
  user_code : string option;
}

type sign_in_state =
  | Pick_mode
  | Chatgpt_continue_in_browser of continue_in_browser
  | Chatgpt_device_code of continue_with_device_code
  | Chatgpt_success_message
  | Chatgpt_success
  | Api_key_entry of api_key_input
  | Api_key_configured
  | Bedrock_setup
  | Bedrock_configured
  | Gcp_setup
  | Gcp_configured
  | Gateway_selected of string
  | Gateway_oauth
  | Gateway_oauth_failed
  | Gateway_configured

let sign_in_is_text_entry = function
  | Api_key_entry _ | Bedrock_setup | Gcp_setup -> true
  | _ -> false

let sign_in_is_complete = function
  | Chatgpt_success | Api_key_configured | Bedrock_configured
  | Gcp_configured | Gateway_configured -> true
  | _ -> false

(* displayed_sign_in_options: primary list vs alternatives,
   gated by allowed login methods + enabled setups. *)
let displayed_sign_in_options ~chatgpt_allowed ~api_allowed
    ~bedrock_enabled ~gcp_enabled ~gateway_enabled ~alternatives =
  if not alternatives then
    (if chatgpt_allowed then [ Opt_chatgpt; Opt_device_code ] else [])
    @ [ Opt_other_methods ]
  else
    (if api_allowed then [ Opt_api_key ] else [])
    @ (if bedrock_enabled then [ Opt_bedrock ] else [])
    @ (if gcp_enabled then [ Opt_gcp ] else [])
    @ if gateway_enabled then [ Opt_gateway ] else []

let pick_mode_lines options highlighted =
  "  Sign in another way"
  :: "  Choose how you want to use Codex."
  :: List.mapi
       (fun i opt ->
         Printf.sprintf "%s%d. %s\n      %s"
           (if i = highlighted then "> " else "  ")
           (i + 1) (sign_in_option_label opt)
           (sign_in_option_description opt))
       options

let move_highlight ~highlighted ~delta ~count =
  if count <= 0 then 0
  else (highlighted + delta + count) mod count

let api_key_entry_lines state =
  [
    "  Enter your API key below.";
    "";
    "  API key: "
    ^ (if state.key_value = "" then "Type your API key"
       else String.concat "" (List.init ((String.length state.key_value)) (fun _ -> "•")));
  ]

let continue_in_browser_lines state =
  [
    "  Finish signing in via your browser";
    "  If the link doesn't open automatically, press c to copy it:";
    "  " ^ state.auth_url;
  ]

(* ---- auth/headless_chatgpt_login.rs ---- *)
let device_code_pending request_id =
  {
    request_id;
    device_login_id = None;
    verification_url = None;
    user_code = None;
  }

let device_code_attempt_matches state request_id =
  match state with
  | Chatgpt_device_code d -> d.request_id = request_id
  | _ -> false

let device_code_lines d =
  "  Finish signing in via your browser"
  :: (match (d.verification_url, d.user_code) with
      | Some url, Some code ->
          [
            "   1. Open this link in your browser and sign in";
            "   " ^ url;
            "   2. Enter this one-time code after you are signed in (expires in 15 minutes)";
            "   " ^ code;
          ]
      | _ -> [ "  Preparing device code login" ])

(* ---- bedrock.rs ---- *)
let gov_cloud_guidance_url =
  "https://learn.chatgpt.com/docs/enterprise/govcloud-configuration"

type bedrock_view =
  | Bedrock_discovering of string
  | Bedrock_methods of [ `Detected | `All ]
  | Bedrock_profile_entry of provider_input
  | Bedrock_access_key_entry
  | Bedrock_api_key_entry of provider_input
  | Bedrock_region_entry
  | Bedrock_environment_instructions
  | Bedrock_configuring of string
  | Bedrock_gov_cloud_warning

type bedrock_credential =
  | Cred_profile of string
  | Cred_environment
  | Cred_access_keys
  | Cred_api_key of string

type bedrock_method =
  | Method_profile of int
  | Method_environment
  | Method_other
  | Method_manual_profile
  | Method_access_keys
  | Method_environment_instructions
  | Method_api_key

type bedrock_action =
  | Bedrock_back_to_auth
  | Bedrock_configure of bedrock_credential * string

type bedrock_state = {
  view : bedrock_view;
  highlighted : int;
  profiles : string list;
  environment_credentials : string list;
}

let bedrock_is_text_entry s =
  match s.view with
  | Bedrock_profile_entry _ | Bedrock_access_key_entry
  | Bedrock_api_key_entry _ | Bedrock_region_entry -> true
  | _ -> false

let bedrock_is_configuring s id =
  match s.view with
  | Bedrock_configuring rid -> rid = id
  | _ -> false

let bedrock_methods s =
  match s.view with
  | Bedrock_methods `Detected ->
      List.mapi (fun i _ -> Method_profile i) s.profiles
      @ (if s.environment_credentials <> [] then
           [ Method_environment ]
         else [])
      @ [ Method_other ]
  | Bedrock_methods `All ->
      [
        Method_manual_profile;
        Method_access_keys;
        Method_environment_instructions;
        Method_api_key;
      ]
  | _ -> []

let bedrock_method_label s = function
  | Method_profile i ->
      "AWS profile detected: "
      ^ Option.value (List.nth_opt s.profiles i) ~default:""
  | Method_environment ->
      "AWS credentials detected in the server environment."
  | Method_other -> "Other methods"
  | Method_manual_profile -> "Enter an AWS profile name"
  | Method_access_keys -> "Enter AWS access keys"
  | Method_environment_instructions ->
      "Use environment credentials"
  | Method_api_key -> "Enter an Amazon Bedrock API key"

let bedrock_lines s =
  "> Set up Amazon Bedrock"
  :: (match s.view with
      | Bedrock_discovering _ ->
          [ "  Checking for existing AWS credentials..." ]
      | Bedrock_configuring _ ->
          [ "  Setting up Amazon Bedrock..." ]
      | Bedrock_methods _ ->
          (if s.profiles = [] && s.environment_credentials = [] then
             [ "  No AWS credentials found." ]
           else [])
          @ [ "  Choose how you authenticate with AWS." ]
          @ List.map
              (fun m -> "  " ^ bedrock_method_label s m)
              (bedrock_methods s)
      | Bedrock_profile_entry input ->
          [
            "  Enter the name of your AWS profile.";
            provider_field_line ~label:"Profile: "
              ~placeholder:"default" ~display:Focused input;
          ]
      | Bedrock_api_key_entry input ->
          [
            "  Enter your Amazon Bedrock API key.";
            provider_field_line ~label:"API key: " ~placeholder:""
              ~display:Focused_secret input;
          ]
      | Bedrock_region_entry ->
          [ "  Enter the AWS Region to use with Amazon Bedrock." ]
      | Bedrock_access_key_entry ->
          [ "  Enter your AWS access keys." ]
      | Bedrock_environment_instructions ->
          [
            "  Export AWS credentials, then run `codex --no-daemon` in that shell.";
          ]
      | Bedrock_gov_cloud_warning ->
          [
            "  Using Codex with AWS GovCloud";
            "  See " ^ gov_cloud_guidance_url ^ " before proceeding.";
            "> Acknowledge";
          ])

(* ---- gcp.rs ---- *)
type gcp_view =
  | Gcp_project
  | Gcp_location
  | Gcp_credentials
  | Gcp_configuring of string

type gcp_state = {
  gcp_view : gcp_view;
  project_id : provider_input;
  location : provider_input;
  credential_file : provider_input;
}

let gcp_is_text_entry s =
  match s.gcp_view with Gcp_configuring _ -> false | _ -> true

let gcp_is_configuring s id =
  match s.gcp_view with Gcp_configuring rid -> rid = id | _ -> false

(* Empty location defaults to global (gcp.rs prompt). *)
let gcp_location_value s =
  Option.value (provider_input_value s.location) ~default:"global"

let gcp_validate s =
  match provider_input_value s.project_id with
  | None -> Error "Enter a Google Cloud project ID."
  | Some _ -> Ok ()

let gcp_lines s =
  "> Set up Google Cloud Vertex AI"
  :: (match s.gcp_view with
      | Gcp_project ->
          [
            "  Enter the Google Cloud project ID to use with Vertex AI.";
            provider_field_line ~label:"Project ID: "
              ~placeholder:"my-project" ~display:Focused s.project_id;
          ]
      | Gcp_location ->
          [
            "  Press Enter to use global, or enter a Vertex AI location.";
            provider_field_line ~label:"Location (optional): "
              ~placeholder:"global" ~display:Focused s.location;
          ]
      | Gcp_credentials ->
          [
            "  Run `gcloud auth application-default login` to set up credentials,";
            "  or enter a credential file path.";
            provider_field_line ~label:"Credential file: "
              ~placeholder:"" ~display:Focused s.credential_file;
          ]
      | Gcp_configuring _ ->
          [ "  Setting up Google Cloud Vertex AI..." ])

(* ---- gateway.rs / gateway_login.rs ---- *)
let use_custom_provider_label = "Use a custom provider or gateway"

type gateway_step =
  | Gateway_loading
  | Gateway_load_error of string
  | Gateway_picking of string list
  | Gateway_editing
  | Gateway_saving
  | Gateway_selecting

let gateway_is_text_entry = function
  | Gateway_editing -> true
  | _ -> false

let gateway_lines = function
  | Gateway_loading -> [ "  Loading gateways…" ]
  | Gateway_saving -> [ "  Saving gateway settings…" ]
  | Gateway_load_error msg -> [ "  " ^ msg ]
  | Gateway_picking names ->
      ("  " ^ use_custom_provider_label)
      :: List.map (fun n -> "  " ^ n) names
  | Gateway_editing -> [ "  Edit gateway" ]
  | Gateway_selecting -> [ "  Selecting gateway…" ]

let gateway_policy_note =
  "The default provider is set by configuration policy or a launch override."

type gateway_login_kind = Login_primary | Login_gateway_oauth

let gateway_login_unavailable =
  "The gateway login screen is unavailable."

let gateway_changed_during_sign_in =
  "The selected gateway changed during sign-in."

(* ---- directory_trust.rs / trust_directory.rs ---- *)
type trust_cancel_action =
  | Trust_quit
  | Trust_back
  | Trust_keep_current

type directory_trust_options = {
  resumed_thread : string option;
  cancel : trust_cancel_action option;
  defer_resume : string option;
}

let folder_trust_changed_message =
  "Folder trust changed. Reopen the destination with its restricted settings."

type trust_choice =
  | Trust_and_continue
  | Open_existing_task
  | Open_restricted
  | Trust_quit_choice
  | Trust_back_choice
  | Keep_current_directory

let trust_choice_label = function
  | Trust_and_continue -> "Trust and continue"
  | Open_existing_task -> "Open existing task"
  | Open_restricted -> "Open restricted"
  | Trust_quit_choice -> "Quit"
  | Trust_back_choice -> "Back to Agent Command Center"
  | Keep_current_directory -> "Keep current directory"

let trust_lines ~path ~restricted choices highlighted =
  "  Folder access"
  :: ("  " ^ path)
  :: List.mapi
       (fun i choice ->
         Printf.sprintf "%s%d. %s%s"
           (if i = highlighted then "> " else "  ")
           (i + 1) (trust_choice_label choice)
           (if restricted && choice = Trust_and_continue then
              " and create sandbox"
            else ""))
       choices

(* ---- onboarding_screen.rs ---- *)
type onboarding_step =
  | Step_welcome
  | Step_auth
  | Step_trust
  | Step_done

type onboarding_result =
  | Onboarding_complete
  | Onboarding_quit
  | Onboarding_restricted

let onboarding_next_step = function
  | Step_welcome -> Step_auth
  | Step_auth -> Step_trust
  | Step_trust -> Step_done
  | Step_done -> Step_done
