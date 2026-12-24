(* Statusline provider reader + built-in pet asset pack.
   Upstream: chatwidget/statusline_reader.rs (14 residual
   declarations) and pets/asset_pack.rs (14) non-test bodies at
   52baeae.  Async tasks, HTTP and filesystem are host hooks;
   debounce/refresh/retry timing, failure wording, download
   limits and install fallback order follow upstream.
   ococ overlap: mini footer shape registered only. *)

(* ---- chatwidget/statusline_reader.rs ---- *)

let input_debounce_ms = 300
let refresh_interval_ms = 1000
let read_timeout_ms = 5000
let retry_delays_ms = [ 1000; 2000 ]
let initializing_status_line = "Initializing status line\xe2\x80\xa6"

type provider_id = { server : string; tool : string }

(* ActiveStatuslineRead; drop cancels. *)
type active_statusline_read = {
  token : string;
  thread : string option;
  selection : provider_id;
  provider_from_picker : provider_id option;
  host_cwd : string;
  cancelled : bool;
  snapshot_input : string option;
  snapshot_changed_at_ms : int;
}

type read_failure =
  | Failure_lookup_timed_out
  | Failure_lookup_unavailable
  | Failure_snapshot
  | Failure_read_timed_out
  | Failure_read_transport
  | Failure_read_rejected
  | Failure_read_other

let failure_message = function
  | Failure_lookup_timed_out | Failure_read_timed_out ->
      "Status line timed out"
  | Failure_lookup_unavailable -> "Status line unavailable"
  | Failure_snapshot | Failure_read_transport | Failure_read_rejected
  | Failure_read_other -> "Status line failed"

let failure_metric_kind = function
  | Failure_lookup_timed_out -> "lookup_timed_out"
  | Failure_lookup_unavailable -> "lookup_unavailable"
  | Failure_snapshot -> "snapshot"
  | Failure_read_timed_out -> "read_timed_out"
  | Failure_read_transport -> "read_transport"
  | Failure_read_rejected -> "read_rejected"
  | Failure_read_other -> "read"

(* ReadStep *)
type read_step =
  | Step_start
  | Step_finished of string * (string, read_failure) result
    (* backend id, tree text or failure *)

type statusline_widget = {
  view_focused : bool;
  disconnected : bool;
  read_only_history : bool;
  voice_only : bool;
  custom_enabled : bool;
  configured : [ `Builtin | `Mcp of provider_id ] option;
  thread_id : string option;
  session_cwd : string;
  read : active_statusline_read option;
}

let configured_statusline_provider w =
  match w.configured with
  | Some (`Mcp id) -> Some id
  | Some `Builtin | None -> None

let selected_statusline_provider w =
  if not w.view_focused || w.disconnected || w.read_only_history
     || w.voice_only || not w.custom_enabled then None
  else configured_statusline_provider w

let read_is_current read w =
  read.thread = w.thread_id
  && (match selected_statusline_provider w with
      | Some id -> read.selection = id
      | None -> false)
  && read.host_cwd = w.session_cwd

type statusline_effect =
  | Cancel_read
  | Set_status_line_enabled of bool
  | Set_status_line_text of string
  | Send_read_start of string
  | Refresh_status_line
  | Record_metric of string * (string * string) list
  | Warn_provider_stopped

let initialize_statusline_reader w selection provider_from_picker ~token =
  let provider_from_picker =
    match provider_from_picker with
    | Some p when p = selection -> Some p
    | _ -> None
  in
  let read =
    { token; thread = w.thread_id; selection; provider_from_picker;
      host_cwd = w.session_cwd; cancelled = false;
      snapshot_input = None; snapshot_changed_at_ms = 0 }
  in
  let effects =
    [ Set_status_line_enabled true;
      Set_status_line_text initializing_status_line ]
    @ (if w.thread_id <> None then [ Send_read_start token ] else [])
  in
  ({ w with read = Some read }, effects)

let reselect_statusline_provider w provider_from_picker ~token =
  let w =
    { w with
      read =
        Option.map (fun r -> { r with cancelled = true }) w.read }
  in
  let w = { w with read = None } in
  match selected_statusline_provider w with
  | Some selection ->
      let w, effects =
        initialize_statusline_reader w selection provider_from_picker ~token
      in
      (w, effects @ [ Refresh_status_line ])
  | None -> (w, [ Refresh_status_line ])

let refresh_provider_footer w ~token =
  match selected_statusline_provider w with
  | None ->
      ( { w with read = None },
        (not w.view_focused) && w.custom_enabled
        && configured_statusline_provider w <> None,
        [] )
  | Some selection ->
      if (match w.read with
          | Some read -> read_is_current read w
          | None -> false)
      then (w, true, [])
      else begin
        let provider_from_picker =
          match w.read with
          | Some read when read.thread = None && read.selection = selection ->
              read.provider_from_picker
          | _ -> None
        in
        let w, effects =
          initialize_statusline_reader w selection provider_from_picker
            ~token
        in
        (w, true, effects)
      end

(* recheck_statusline_input: send_if_modified on snapshot. *)
let recheck_statusline_input w input ~now_ms =
  match w.read with
  | Some read
    when read.thread <> None && not read.cancelled
         && read_is_current read w ->
      if read.snapshot_input = input then (w, false)
      else
        ( { w with
            read =
              Some
                { read with snapshot_input = input;
                            snapshot_changed_at_ms = now_ms } },
          true )
  | _ -> (w, false)

let provider_needs_snapshot w =
  match w.read with
  | Some read when read.cancelled && read_is_current read w -> false
  | _ -> selected_statusline_provider w <> None

let server_ready read server =
  if read.selection.server = server then `Send_startup_replace else `Noop

(* handle_statusline_read dispatch. *)
let handle_statusline_read w event_token step ~backend_id =
  match w.read with
  | Some read when read.token = event_token ->
      if not (read_is_current read w) then (w, [ Refresh_status_line ])
      else
        (match step with
         | Step_start ->
             ( w,
               [ Record_metric ("codex.statusline.provider_started", []) ] )
         | Step_finished (backend, result) ->
             if backend <> backend_id then (w, [])
             else
               (match result with
                | Ok tree -> (w, [ Set_status_line_text tree ])
                | Error failure ->
                    let w =
                      { w with
                        read = Some { read with cancelled = true } }
                    in
                    ( w,
                      [ Record_metric
                          ( "codex.statusline.provider_failed",
                            [ ("kind", failure_metric_kind failure) ] );
                        Cancel_read; Warn_provider_stopped;
                        Set_status_line_text
                          (failure_message failure ^ " \xc2\xb7 /statusline") ]
                    )))
  | _ -> (w, [])

(* Reader loop timing: due = refresh, or min(refresh,
   changed+debounce) when input changed. *)
let next_read_due_ms ~last_input ~latest_input ~completed_at_ms
    ~changed_at_ms =
  let refresh_at = completed_at_ms + refresh_interval_ms in
  if last_input = latest_input then refresh_at
  else min refresh_at (changed_at_ms + input_debounce_ms)

(* Lookup loop outcome classification. *)
type lookup_outcome =
  | Lookup_found | Lookup_timed_out | Lookup_retry_wait
  | Lookup_unavailable

let lookup_step ~result ~ready_changed ~now_ms ~deadline_ms =
  match result with
  | `Found -> Lookup_found
  | `Timed_out -> Lookup_timed_out
  | `None | `Request_error ->
      if not ready_changed || now_ms >= deadline_ms then
        Lookup_unavailable
      else Lookup_retry_wait

(* Read response classification vs deadline. *)
let classify_read_response ~responded_before_deadline ~is_transport
    ~decode_ok =
  if responded_before_deadline then
    if decode_ok then Ok () else Error Failure_read_rejected
  else if is_transport then Error Failure_read_transport
  else Error Failure_read_timed_out

(* Retry only TimedOut/Rejected, delays 1s then 2s. *)
let retry_delay failure delays =
  match (failure, delays) with
  | (Failure_read_timed_out | Failure_read_rejected), d :: rest ->
      Some (d, rest)
  | _ -> None

(* ---- pets/asset_pack.rs ---- *)

let pet_pack_version = "v1"
let pet_pack_dir = "cache/tui-pets"
let pet_cdn_base_url = "https://persistent.oaistatic.com/codex/pets/v1"
let pet_download_timeout_secs = 60
let pet_max_download_bytes = 4 * 1024 * 1024

let pack_dir codex_home =
  codex_home ^ "/" ^ pet_pack_dir ^ "/" ^ pet_pack_version

let builtin_spritesheet_path codex_home file =
  pack_dir codex_home ^ "/assets/" ^ file

let validate_download_url value =
  (* Url::parse + scheme check (host parser supplies scheme). *)
  let scheme =
    match String.index_opt value ':' with
    | Some i -> String.sub value 0 i
    | None -> ""
  in
  if scheme = "" then
    Error ("parse pet asset download URL " ^ value)
  else if scheme <> "https" then
    Error ("unsupported pet asset download URL scheme " ^ scheme)
  else Ok ()

let builtin_pet_url spritesheet_file =
  let url = pet_cdn_base_url ^ "/" ^ spritesheet_file in
  Result.map (fun () -> url) (validate_download_url url)

let append_download_chunk bytes chunk max_bytes url =
  if String.length bytes + String.length chunk > max_bytes then
    Error
      (Printf.sprintf "pet asset download from %s exceeded %d bytes" url
         max_bytes)
  else Ok (bytes ^ chunk)

(* download_bytes_with_limit plan over host response. *)
let download_bytes_with_limit ~url ~final_url ~content_length ~chunks
    max_bytes =
  match validate_download_url url with
  | Error e -> Error e
  | Ok () ->
      (match validate_download_url final_url with
       | Error e -> Error e
       | Ok () ->
           if (match content_length with
               | Some len -> len > max_bytes
               | None -> false)
           then
             Error
               (Printf.sprintf
                  "pet asset download from %s exceeded %d bytes" url
                  max_bytes)
           else
             List.fold_left
               (fun acc chunk ->
                 match acc with
                 | Error e -> Error e
                 | Ok bytes ->
                     append_download_chunk bytes chunk max_bytes url)
               (Ok "") chunks)

let install_downloaded_spritesheet ~rename staging destination =
  match rename staging destination with
  | Ok () -> Ok ()
  | Error _ -> Error ("install " ^ destination)

let validate_cached_spritesheet ~dimensions path ~expected_width
    ~expected_height =
  match dimensions path with
  | Error _ -> Error ("read " ^ path)
  | Ok (width, height) ->
      if width <> expected_width || height <> expected_height then
        Error
          (Printf.sprintf
             "invalid pet spritesheet dimensions for %s: expected %dx%d, \
              got %dx%d"
             path expected_width expected_height width height)
      else Ok ()

type ensure_effect =
  | Create_dir_all of string
  | Write_staging of string
  | Remove_file of string
  | Install_staging

(* ensure_builtin_pet install fallback order:
   cache valid -> done; download; stage+validate (remove on
   error); rename; if rename fails but destination now valid,
   remove staging; else remove destination and rename again. *)
let ensure_builtin_pet_plan ~cache_valid ~staging_valid
    ~first_install_ok ~destination_valid_after ~destination_exists =
  if cache_valid then Ok []
  else if not staging_valid then Error [ Remove_file "staging" ]
  else if first_install_ok then Ok [ Install_staging ]
  else if destination_valid_after then Ok [ Remove_file "staging" ]
  else if destination_exists then
    Ok [ Remove_file "destination"; Install_staging ]
  else Ok [ Install_staging ]

let staging_file_name spritesheet_file uuid =
  "." ^ spritesheet_file ^ ".download-" ^ uuid ^ ".webp"
