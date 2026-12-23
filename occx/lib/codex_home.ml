(* CODEX_HOME resolution, mirroring upstream
   codex-rs/utils/home-dir/src/lib.rs (find_codex_home) at
   baseline 52baeae:

   - CODEX_HOME set (non-empty): must exist and be a directory,
     canonicalized; otherwise an error with upstream wording.
   - CODEX_HOME unset/empty: $HOME/.codex, existence not verified.
   - No home directory: "Could not find home directory". *)

type fs_probe = {
  metadata : string -> [ `Dir | `File | `Missing | `Error of string ];
  canonicalize : string -> (string, string) result;
}

let resolve ~probe ~home_dir ~codex_home_env =
  match codex_home_env with
  | Some val_ when val_ <> "" -> (
      match probe.metadata val_ with
      | `Missing ->
          Error
            (Printf.sprintf
               "CODEX_HOME points to %S, but that path does not exist" val_)
      | `Error err ->
          Error (Printf.sprintf "failed to read CODEX_HOME %S: %s" val_ err)
      | `File ->
          Error
            (Printf.sprintf
               "CODEX_HOME points to %S, but that path is not a directory"
               val_)
      | `Dir -> (
          match probe.canonicalize val_ with
          | Ok canonical -> Ok canonical
          | Error err ->
              Error
                (Printf.sprintf "failed to canonicalize CODEX_HOME %S: %s"
                   val_ err)))
  | _ -> (
      match home_dir with
      | None | Some "" -> Error "Could not find home directory"
      | Some home -> Ok (Filename.concat home ".codex"))

let real_probe =
  {
    metadata =
      (fun path ->
        try
          let st = Unix.stat path in
          if st.Unix.st_kind = Unix.S_DIR then `Dir else `File
        with
        | Unix.Unix_error (Unix.ENOENT, _, _) -> `Missing
        | Unix.Unix_error (err, _, _) -> `Error (Unix.error_message err));
    canonicalize =
      (fun path ->
        try Ok (Unix.realpath path)
        with Unix.Unix_error (err, _, _) -> Error (Unix.error_message err));
  }

let find_codex_home () =
  resolve ~probe:real_probe
    ~home_dir:(Sys.getenv_opt "HOME")
    ~codex_home_env:(Sys.getenv_opt "CODEX_HOME")
