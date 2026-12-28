(* System skills installation (skills/src/lib.rs
   install_system_skills), copy-style reuse of the appserver
   track installer: embedded samples are written to
   CODEX_HOME/skills/.system, cleared and rewritten when the
   .codex-system-skills.marker fingerprint differs. Upstream
   fingerprints with SipHash (DefaultHasher) over salt "v1" +
   sorted (path, contents-hash) items; this port fingerprints
   with sha256 over the same item list, so the marker value
   differs from upstream while the skip/rewrite behavior is
   identical (and identical to the appserver copy, so either
   track's install satisfies the other's marker). Asset
   bytes are 1:1 from skills/src/assets/samples (52baeae) in
   the per-skill codex_system_skill_*_assets modules.
   Upstream ensure_system_skills_installed runs inside the
   host skills service load path (ext/skills host_service),
   so codex_skills_catalog discovery calls this before
   scanning; install failure is logged upstream and loading
   continues, mirrored here by swallowing IO errors.
   Overlap registered: appserver track carries the same
   installer/assets for its surface; nothing replaced. *)

module U = Codex_encoding_utilities

let all_files =
  Codex_system_skill_create_statusline_assets.files
  @ Codex_system_skill_imagegen_assets.files
  @ Codex_system_skill_match_settings_to_the_task_assets.files
  @ Codex_system_skill_openai_docs_assets.files
  @ Codex_system_skill_review_agent_assets.files
  @ Codex_system_skill_skill_creator_assets.files
  @ Codex_system_skill_skill_installer_assets.files

let base64_decode input =
  let value_of = function
    | 'A' .. 'Z' as c -> Char.code c - Char.code 'A'
    | 'a' .. 'z' as c -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' as c -> Char.code c - Char.code '0' + 52
    | '+' -> 62
    | '/' -> 63
    | _ -> -1
  in
  let buf = Buffer.create (String.length input * 3 / 4) in
  let acc = ref 0 and bits = ref 0 in
  String.iter
    (fun c ->
      let value = value_of c in
      if value >= 0 then begin
        acc := (!acc lsl 6) lor value;
        bits := !bits + 6;
        if !bits >= 8 then begin
          bits := !bits - 8;
          Buffer.add_char buf
            (Char.chr ((!acc lsr !bits) land 0xff))
        end
      end)
    input;
  Buffer.contents buf

let sha256_hex contents =
  let digest = U.sha256 contents in
  let buf = Buffer.create 64 in
  String.iter
    (fun c ->
      Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    digest;
  Buffer.contents buf

let fingerprint =
  lazy
    (let items =
       all_files
       |> List.map (fun (path, contents) ->
              path ^ "\000" ^ sha256_hex contents)
       |> List.sort String.compare
     in
     sha256_hex ("v1" ^ String.concat "\000" items))

let rec mkdir_p path =
  if path <> "" && path <> "." && not (Sys.file_exists path) then begin
    mkdir_p (Filename.dirname path);
    try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
  end

let rec remove_tree path =
  match Unix.lstat path with
  | { Unix.st_kind = Unix.S_DIR; _ } ->
      Array.iter
        (fun entry -> remove_tree (Filename.concat path entry))
        (Sys.readdir path);
      (try Unix.rmdir path with Unix.Unix_error _ -> ())
  | _ -> (try Unix.unlink path with Unix.Unix_error _ -> ())
  | exception Unix.Unix_error _ -> ()

let read_marker path =
  try
    let ic = open_in_bin path in
    let text = really_input_string ic (in_channel_length ic) in
    close_in ic;
    Some (String.trim text)
  with _ -> None

(* install_system_skills: no-op when the marker matches. *)
let install_system_skills ~codex_home =
  try
    let skills_root = Filename.concat codex_home "skills" in
    mkdir_p skills_root;
    let dest = Filename.concat skills_root ".system" in
    let marker =
      Filename.concat dest ".codex-system-skills.marker"
    in
    let expected = Lazy.force fingerprint in
    if
      Sys.file_exists dest && Sys.is_directory dest
      && read_marker marker = Some expected
    then ()
    else begin
      if Sys.file_exists dest then remove_tree dest;
      mkdir_p dest;
      List.iter
        (fun (relative, encoded) ->
          let target =
            List.fold_left Filename.concat dest
              (String.split_on_char '/' relative)
          in
          mkdir_p (Filename.dirname target);
          let oc = open_out_bin target in
          output_string oc (base64_decode encoded);
          close_out oc)
        all_files;
      let oc = open_out_bin marker in
      output_string oc (expected ^ "\n");
      close_out oc
    end
  with Sys_error _ | Unix.Unix_error _ -> ()
