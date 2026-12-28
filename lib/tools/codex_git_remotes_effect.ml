(* Live git remote-url collection effect (fix round 11 /
   pass 12).  Upstream: git-utils/src/info/remotes.rs
   get_git_remote_urls / _assume_git_repo /
   observe_git_remote_urls / git_resets_empty_fetch_url,
   executed against the real git binary through
   Codex_git_process_effect's spawn (process group,
   kill-tree timeout, non-inheritable env scrub).
   Decision shapes (config entry parse, disposition,
   pending order, ls-remote parse, reset probe) are
   Codex_git_utils_body's, reused unchanged; the
   sanitizer is Codex_sanitized_git_url (protocol
   sanitized_git_url.rs transcription).  No remote is
   contacted: config is read NUL-delimited and
   ls-remote --get-url only expands locally.  Raw
   configured URLs (which may embed credentials) are
   never logged or returned unsanitized.
   ococ overlap: ococ lib/repository.ml remote handling
   is opencode-shaped; registered, not replaced. *)

module Body = Codex_git_utils_body
module Git = Codex_git_process_effect
module Sanitized = Codex_sanitized_git_url

let env_without names env =
  Array.to_list env
  |> List.filter (fun entry ->
         match String.index_opt entry '=' with
         | Some eq ->
             not (List.mem (String.sub entry 0 eq) names)
         | None -> true)
  |> Array.of_list

(* local_git_command (info.rs): safe-bare + hooksPath +
   fsmonitor prefixes, GIT_OPTIONAL_LOCKS=0, caller env
   edits on top of the scrubbed environment. *)
let run_local_git ~cwd ~deadline ?(env_set = []) ?(env_remove = [])
    args =
  let remaining = deadline -. Unix.gettimeofday () in
  if remaining <= 0.0 then None
  else
    let argv =
      Body.local_git_argv ~windows:false
        ~fsmonitor:Body.Fsmonitor_disabled args
    in
    let env =
      Git.scrubbed_env (Body.local_git_env @ env_set)
      |> env_without env_remove
    in
    let timeout_secs = max 1 (int_of_float (ceil remaining)) in
    Git.spawn_git ~cwd ~env argv ~timeout_secs

let run_local_git_stdout ~cwd ~deadline ?env_set ?env_remove args =
  match
    run_local_git ~cwd ~deadline ?env_set ?env_remove args
  with
  | Some { Git.status_code = Some 0; stdout; _ } -> Some stdout
  | _ -> None

let fresh_deadline () =
  Unix.gettimeofday ()
  +. float_of_int Body.git_command_timeout_secs

(* git_resets_empty_fetch_url: synthetic remote with
   url=before-reset then url= under --git-dir /dev/null,
   global config nulled, nosystem, GIT_CONFIG_COUNT=0,
   parameters/common/worktree env removed.  Lets the
   installed git decide whether a trailing empty URL
   resets the fetch list (newer) or the first configured
   URL wins (older). *)
let git_resets_empty_fetch_url ~cwd =
  let env_set, env_remove = Body.reset_probe_env ~windows:false in
  match
    run_local_git_stdout ~cwd ~deadline:(fresh_deadline ())
      ~env_set ~env_remove
      (Body.reset_probe_argv ~windows:false)
  with
  | Some stdout -> Body.parse_reset_probe stdout
  | None -> None

(* get_git_remote_urls_with_progress.  [publish] receives
   the verified map so far: first the immediately
   publishable remotes (only when non-empty), then each
   natively resolved remote as a singleton update, in
   pending-resolution order (origin, known, ambiguous).
   Upstream resolves up to 8 concurrently under the same
   deadline; the final map and publish contents are the
   same, only interleaving can differ. *)
let get_git_remote_urls_with_progress ~cwd ~publish =
  let deadline = fresh_deadline () in
  (* `git remote` ignores GIT_CONFIG, but `git config`
     treats it as an explicit file; clear it so the
     machine-readable query observes the same config. *)
  match
    run_local_git_stdout ~cwd ~deadline
      ~env_remove:[ "GIT_CONFIG" ]
      [ "config"; "--null"; "--get-regexp"; "^(remote\\.|url\\.)" ]
  with
  | None -> None
  | Some config -> (
      let configured = ref [] in
      let rewrite_prefixes = ref [] in
      let aborted = ref false in
      List.iter
        (fun entry ->
          if entry <> "" && not !aborted then
            match Body.parse_remote_config_entry entry with
            | Body.Remote_url (name, value) ->
                if Git.utf8_valid name then
                  configured :=
                    (match List.assoc_opt name !configured with
                     | Some values ->
                         (name, values @ [ value ])
                         :: List.remove_assoc name !configured
                     | None -> (name, [ value ]) :: !configured)
            | Body.Rewrite_prefix prefix ->
                rewrite_prefixes := prefix :: !rewrite_prefixes
            | Body.Malformed_entry ->
                (* upstream: value.strip_prefix(b"\n")? aborts
                   the whole collection on a valueless
                   remote.*/url.* entry *)
                aborted := true
            | Body.Ignored_entry -> ())
        (String.split_on_char '\000' config);
      if !aborted then None
      else
        let rewrite_prefixes = List.rev !rewrite_prefixes in
        let remotes = ref [] in
        let pending = ref [] in
        (* BTreeMap iteration order upstream: by name *)
        let configured =
          List.sort
            (fun (a, _) (b, _) -> String.compare a b)
            !configured
        in
        List.iter
          (fun (name, values) ->
            match
              Body.remote_disposition ~values ~rewrite_prefixes
                ~sanitize_ok:(fun raw ->
                  Git.utf8_valid raw && Sanitized.is_ok raw)
            with
            | Body.Publish_now raw -> (
                match Sanitized.try_from raw with
                | Ok url -> remotes := (name, url) :: !remotes
                | Error _ -> ())
            | Body.Pending_native last_empty ->
                pending := (name, last_empty) :: !pending
            | Body.Drop_remote -> ())
          configured;
        let sorted_remotes () =
          List.sort
            (fun (a, _) (b, _) -> String.compare a b)
            !remotes
        in
        if !remotes <> [] then publish (sorted_remotes ());
        let pending =
          Body.pending_resolution_order (List.rev !pending)
        in
        let resets = lazy (git_resets_empty_fetch_url ~cwd) in
        List.iter
          (fun (name, last_empty) ->
            let decision =
              if last_empty then
                Body.ambiguous_pending_decision ~last_empty
                  ~resets:(Lazy.force resets)
              else `Resolve
            in
            match decision with
            | `Drop -> ()
            | `Resolve -> (
                match
                  run_local_git_stdout ~cwd ~deadline
                    (Body.ls_remote_get_url_argv name)
                with
                | None -> ()
                | Some stdout ->
                    if Git.utf8_valid stdout then
                      match Body.parse_ls_remote_url stdout with
                      | None -> ()
                      | Some raw -> (
                          match Sanitized.try_from raw with
                          | Ok url ->
                              remotes := (name, url) :: !remotes;
                              publish [ (name, url) ]
                          | Error _ -> ())))
          pending;
        match sorted_remotes () with
        | [] -> None
        | remotes -> Some remotes)

let get_git_remote_urls_assume_git_repo ~cwd =
  get_git_remote_urls_with_progress ~cwd ~publish:(fun _ -> ())

let get_git_remote_urls ~cwd =
  match
    run_local_git ~cwd ~deadline:(fresh_deadline ())
      [ "rev-parse"; "--git-dir" ]
  with
  | Some { Git.status_code = Some 0; _ } ->
      get_git_remote_urls_assume_git_repo ~cwd
  | _ -> None

(* observe_git_remote_urls: publish merges into the watch
   value (extend, never removes previously resolved). *)
let observe_git_remote_urls ~cwd ~publish =
  let known = ref [] in
  ignore
    (get_git_remote_urls_with_progress ~cwd
       ~publish:(fun update ->
         List.iter
           (fun (name, url) ->
             known :=
               (name, url) :: List.remove_assoc name !known)
           update;
         publish
           (List.sort
              (fun (a, _) (b, _) -> String.compare a b)
              !known)))
