(* Amazon Bedrock onboarding surface: credential-setup wizard
   state, method list/selection, text-entry confirmation,
   method rendering copy, GovCloud guidance keys and the
   discovery/setup request plans.
   Upstream: onboarding/bedrock.rs non-test residual body
   (20 declarations) at 52baeae.  ProviderInput values are
   opaque strings (value = trimmed nonempty), requests are
   effect records for the host transport.
   ococ overlap: none named; wizard policy is codex. *)

let gov_cloud_guidance_url =
  "https://learn.chatgpt.com/docs/enterprise/govcloud-configuration"

type provider_input = string

let input_value (value : provider_input) =
  let trimmed =
    let n = String.length value in
    let i = ref 0 and j = ref n in
    while !i < n && (value.[!i] = ' ' || value.[!i] = '\t') do incr i done;
    while !j > !i && (value.[!j - 1] = ' ' || value.[!j - 1] = '\t') do
      decr j
    done;
    String.sub value !i (!j - !i)
  in
  if trimmed = "" then None else Some trimmed

type aws_profile = { profile_name : string; profile_region : string option }

type environment_credential = {
  credential_type : string; (* e.g. "bedrock_api_key" *)
  credential_region : string option;
}

type bedrock_credential =
  | Credential_profile of string
  | Credential_environment
  | Credential_access_keys of {
      access_key_id : string;
      secret_access_key : string;
      session_token : string option;
    }
  | Credential_api_key of string

type bedrock_method_list = Method_list_detected | Method_list_all

type bedrock_view =
  | View_discovering of string (* request id *)
  | View_methods of bedrock_method_list
  | View_profile_entry of provider_input
  | View_access_key_entry of {
      values : provider_input list; (* exactly 3 *)
      selected_field : int;
    }
  | View_api_key_entry of provider_input
  | View_region_entry of {
      credential : bedrock_credential;
      value : provider_input;
    }
  | View_environment_instructions
  | View_configuring of string
  | View_gov_cloud_warning of int (* scroll offset *)

type bedrock_state = {
  view : bedrock_view;
  highlighted : int;
  profiles : aws_profile list;
  environment_credentials : environment_credential list;
}

type bedrock_method =
  | Method_profile of int
  | Method_environment
  | Method_other_methods
  | Method_manual_profile
  | Method_access_keys
  | Method_environment_instructions
  | Method_api_key

type bedrock_action =
  | Action_back_to_auth
  | Action_configure of bedrock_credential * string

let guidance_state =
  { view = View_gov_cloud_warning 0; highlighted = 0; profiles = [];
    environment_credentials = [] }

type key = {
  move_up : bool;
  move_down : bool;
  confirm : bool;
  cancel : bool;
  digit : int option;
  is_press : bool;
}

let handle_guidance_key_event state key =
  match state.view with
  | View_gov_cloud_warning offset ->
      let offset =
        if key.move_up then max 0 (offset - 1)
        else if key.move_down then offset + 1
        else offset
      in
      ( { state with view = View_gov_cloud_warning offset },
        key.is_press && key.confirm )
  | _ -> (state, false)

let discovering request_id =
  { view = View_discovering request_id; highlighted = 0; profiles = [];
    environment_credentials = [] }

let discovered profiles environment_credentials =
  { view = View_methods Method_list_detected; highlighted = 0; profiles;
    environment_credentials }

let methods state =
  match state.view with
  | View_environment_instructions -> [ Method_other_methods ]
  | _ ->
      let detected = state.view = View_methods Method_list_detected in
      if detected && state.profiles <> [] then
        List.mapi (fun i _ -> Method_profile i) state.profiles
        @ (if state.environment_credentials <> [] then
             [ Method_environment ]
           else [])
        @ [ Method_other_methods ]
      else if detected && state.environment_credentials <> [] then
        [ Method_environment; Method_other_methods ]
      else
        [ Method_manual_profile; Method_access_keys;
          Method_environment_instructions; Method_api_key ]

let is_text_entry_active state =
  match state.view with
  | View_profile_entry _ | View_access_key_entry _
  | View_api_key_entry _ | View_region_entry _ -> true
  | _ -> false

let is_configuring state id =
  match state.view with View_configuring active -> active = id | _ -> false

let active_input state =
  match state.view with
  | View_profile_entry value | View_api_key_entry value -> Some value
  | View_region_entry { value; _ } -> Some value
  | View_access_key_entry { values; selected_field } ->
      List.nth_opt values selected_field
  | _ -> None

let enter_region state credential value =
  { state with view = View_region_entry { credential; value } }

let select_method state method_ =
  let state = { state with highlighted = 0 } in
  match method_ with
  | Method_profile index -> (
      match List.nth_opt state.profiles index with
      | None -> (state, None)
      | Some profile ->
          let credential = Credential_profile profile.profile_name in
          (match profile.profile_region with
           | Some region ->
               (state, Some (Action_configure (credential, region)))
           | None -> (enter_region state credential "", None)))
  | Method_environment ->
      let credential = Credential_environment in
      (match
         List.find_map
           (fun c -> c.credential_region)
           state.environment_credentials
       with
       | Some region -> (state, Some (Action_configure (credential, region)))
       | None -> (enter_region state credential "", None))
  | Method_other_methods ->
      ({ state with view = View_methods Method_list_all }, None)
  | Method_manual_profile ->
      ({ state with view = View_profile_entry "" }, None)
  | Method_access_keys ->
      ( { state with
          view =
            View_access_key_entry { values = [ ""; ""; "" ];
                                    selected_field = 0 } },
        None )
  | Method_environment_instructions ->
      ({ state with view = View_environment_instructions }, None)
  | Method_api_key -> ({ state with view = View_api_key_entry "" }, None)

let confirm_input state =
  let credential_result =
    match state.view with
    | View_profile_entry value ->
        Option.map (fun v -> `Credential (Credential_profile v))
          (input_value value)
    | View_api_key_entry value ->
        Option.map (fun v -> `Credential (Credential_api_key v))
          (input_value value)
    | View_region_entry { credential; value } ->
        Option.map
          (fun v -> `Action (Action_configure (credential, v)))
          (input_value value)
    | View_access_key_entry { values; selected_field } ->
        if selected_field < 2 then
          let advance =
            match List.nth_opt values selected_field with
            | Some v -> input_value v <> None
            | None -> false
          in
          Some
            (`State
               { state with
                 view =
                   View_access_key_entry
                     { values;
                       selected_field =
                         (if advance then selected_field + 1
                          else selected_field) } })
        else
          let nth i =
            Option.bind (List.nth_opt values i) input_value
          in
          (match nth 0 with
           | None ->
               Some
                 (`State
                    { state with
                      view =
                        View_access_key_entry
                          { values; selected_field = 0 } })
           | Some access_key_id -> (
               match nth 1 with
               | None ->
                   Some
                     (`State
                        { state with
                          view =
                            View_access_key_entry
                              { values; selected_field = 1 } })
               | Some secret_access_key ->
                   Some
                     (`Credential
                        (Credential_access_keys
                           { access_key_id; secret_access_key;
                             session_token = nth 2 }))))
    | _ -> None
  in
  match credential_result with
  | None -> (state, None)
  | Some (`State state) -> (state, None)
  | Some (`Action action) -> (state, Some action)
  | Some (`Credential credential) -> (
      let discovered_region =
        match credential with
        | Credential_profile profile ->
            List.find_map
              (fun discovered ->
                if discovered.profile_name = profile then
                  discovered.profile_region
                else None)
              state.profiles
        | _ -> None
      in
      match discovered_region with
      | Some region -> (state, Some (Action_configure (credential, region)))
      | None -> (enter_region state credential "", None))

(* Full key routing (handle_key_event, name-present upstream)
   needed by handle_bedrock_key_event. *)
let handle_key_event state key ~move_provider_field ~apply_input =
  if key.cancel then
    let leave_wizard =
      match state.view with
      | View_discovering _ | View_methods Method_list_detected -> true
      | _ -> false
    in
    if leave_wizard then (state, Some Action_back_to_auth)
    else
      ( { state with view = View_methods Method_list_detected;
                     highlighted = 0 },
        None )
  else
    match state.view with
    | View_configuring _ -> (state, None)
    | View_methods _ | View_environment_instructions ->
        let ms = methods state in
        let len = List.length ms in
        if len = 0 then (state, None)
        else if key.move_up then
          ( { state with
              highlighted = (state.highlighted + len - 1) mod len },
            None )
        else if key.move_down then
          ({ state with highlighted = (state.highlighted + 1) mod len }, None)
        else if key.confirm then
          (match List.nth_opt ms state.highlighted with
           | Some m -> select_method state m
           | None -> (state, None))
        else
          (match key.digit with
           | Some d when d >= 1 && d <= 9 -> (
               match List.nth_opt ms (d - 1) with
               | Some m -> select_method state m
               | None -> (state, None))
           | _ -> (state, None))
    | _ ->
        let moved, state =
          match state.view with
          | View_access_key_entry { values; selected_field } ->
              (match move_provider_field selected_field (List.length values) with
               | Some new_field ->
                   ( true,
                     { state with
                       view =
                         View_access_key_entry
                           { values; selected_field = new_field } } )
               | None -> (false, state))
          | _ -> (false, state)
        in
        if moved then (state, None)
        else if key.confirm then confirm_input state
        else
          let state =
            match active_input state with
            | None -> state
            | Some value ->
                let value = apply_input value in
                let view =
                  match state.view with
                  | View_profile_entry _ -> View_profile_entry value
                  | View_api_key_entry _ -> View_api_key_entry value
                  | View_region_entry { credential; _ } ->
                      View_region_entry { credential; value }
                  | View_access_key_entry { values; selected_field } ->
                      View_access_key_entry
                        { values =
                            List.mapi
                              (fun i v -> if i = selected_field then value else v)
                              values;
                          selected_field }
                  | view -> view
                in
                { state with view }
          in
          (state, None)

let render_methods state =
  let in_environment_instructions =
    state.view = View_environment_instructions
  in
  let detected = state.view = View_methods Method_list_detected in
  List.mapi
    (fun index method_ ->
      let title, description =
        match method_ with
        | Method_profile profile_index ->
            let profile = List.nth state.profiles profile_index in
            if List.length state.profiles = 1 then
              ( "Continue with " ^ profile.profile_name,
                "Use your existing AWS credentials" )
            else
              ( profile.profile_name,
                Option.value profile.profile_region ~default:"" )
        | Method_environment ->
            let description =
              if
                List.exists
                  (fun c -> c.credential_type = "bedrock_api_key")
                  state.environment_credentials
              then
                "Use the Bedrock API key from the server environment"
              else "Use AWS access keys from the server environment"
            in
            ("Continue with detected credentials", description)
        | Method_other_methods ->
            ( (if in_environment_instructions then
                 "Choose another sign-in method"
               else "Other AWS sign-in methods"),
              if in_environment_instructions then ""
              else
                "Use another profile, access keys, environment variables, or a Bedrock API key" )
        | Method_manual_profile ->
            ("AWS profile", "Use AWS SSO or a named profile")
        | Method_access_keys ->
            ( "AWS access keys",
              "Enter an access key ID and secret access key" )
        | Method_environment_instructions ->
            ( "Environment variables",
              "Use AWS credentials exported in your shell" )
        | Method_api_key ->
            ("Bedrock API key", "Enter a Bedrock API key")
      in
      let selected = index = state.highlighted in
      let marker = if selected then ">" else " " in
      let title_line =
        Printf.sprintf "%s %d. %s" marker (index + 1) title
      in
      let show_description =
        description <> ""
        && ((not detected) || state.profiles <> []
            || state.environment_credentials = [])
      in
      [ title_line ]
      @ (if show_description then [ "     " ^ description ] else [])
      @ [ "" ])
    (methods state)
  |> List.concat

(* GovCloud check: 15s timeout, any error/timeout is false. *)
let check_gov_cloud_timeout_secs = 15
let check_gov_cloud_result = function
  | Ok (Ok is_gov_cloud) -> is_gov_cloud
  | Ok (Error _) | Error _ -> false

type discovery_effect =
  | Set_discovering of string
  | Clear_error
  | Schedule_frame
  | Spawn_discover_request of string

let start_bedrock_discovery request_id =
  [ Set_discovering request_id; Clear_error; Schedule_frame;
    Spawn_discover_request request_id ]

(* Discovery completion: ignored unless still discovering the
   same request; error falls back to empty discovery + message. *)
let discovery_completion state request_id result =
  let still_discovering =
    match state.view with
    | View_discovering active -> active = request_id
    | _ -> false
  in
  if not still_discovering then None
  else
    match result with
    | Ok (profiles, environment_credentials) ->
        Some (discovered profiles environment_credentials, None)
    | Error err ->
        Some
          ( discovered [] [],
            Some ("Unable to check AWS credentials: " ^ err) )

type bedrock_key_outcome =
  | Key_not_bedrock
  | Key_back_to_auth
  | Key_configure of bedrock_credential * string * bedrock_state
  | Key_stay of bedrock_state

let handle_bedrock_key_event state_opt key ~move_provider_field
    ~apply_input =
  match state_opt with
  | None -> Key_not_bedrock
  | Some state -> (
      let state, action =
        handle_key_event state key ~move_provider_field ~apply_input
      in
      match action with
      | Some Action_back_to_auth -> Key_back_to_auth
      | Some (Action_configure (credential, region)) ->
          Key_configure (credential, region, state)
      | None -> Key_stay state)

type setup_request =
  | Setup_login_api_key of { region : string }
  | Setup_profile of { profile : string; region : string }
  | Setup_environment of { region : string }
  | Setup_login_access_keys of { region : string }

let provider_id = "amazon_bedrock_runtime"

let start_bedrock_setup fallback credential region request_id =
  let fallback = enter_region fallback credential region in
  let configuring =
    { fallback with view = View_configuring request_id }
  in
  let request =
    match credential with
    | Credential_api_key _ -> Setup_login_api_key { region }
    | Credential_profile profile -> Setup_profile { profile; region }
    | Credential_environment -> Setup_environment { region }
    | Credential_access_keys _ -> Setup_login_access_keys { region }
  in
  (configuring, fallback, request)

let setup_result_error = function
  | Ok () -> None
  | Error err -> Some ("Unable to set up Amazon Bedrock: " ^ err)

let unexpected_login_response response_debug =
  "Unexpected account/login/start response: " ^ response_debug
