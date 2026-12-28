(* --clean-codex (opencode-fast addition): back up legacy codex
   plugin state that older versions left behind. The codex-skin
   plugin is skin-only now; a persisted prompt toggle from an
   older install must not linger. Only codex-named paths are
   touched, by rename to a timestamped backup, never deletion;
   other plugins and config are left alone. *)

let timestamp () =
  let t = Unix.localtime (Unix.gettimeofday ()) in
  Printf.sprintf "%04d%02d%02d-%02d%02d%02d" (t.Unix.tm_year + 1900)
    (t.Unix.tm_mon + 1) t.Unix.tm_mday t.Unix.tm_hour t.Unix.tm_min
    t.Unix.tm_sec

let backup_path path stamp =
  let rec go n =
    let candidate =
      if n = 0 then path ^ ".bak-" ^ stamp
      else Printf.sprintf "%s.bak-%s-%d" path stamp n
    in
    if Sys.file_exists candidate then go (n + 1) else candidate
  in
  go 0

let targets ~config ~cwd =
  [
    Filename.concat config "codex-skin.json";
    Filename.concat (Filename.concat config "plugin") "codex-skin";
    Filename.concat (Filename.concat cwd ".opencode") "codex-skin.json";
    Filename.concat
      (Filename.concat (Filename.concat cwd ".opencode") "plugin")
      "codex-skin";
  ]

(* Returns the lines to print. *)
let run ?config ?cwd () =
  let config =
    match config with
    | Some config -> config
    | None -> (Platform.Paths.current ()).Platform.Paths.config
  in
  let cwd = Option.value cwd ~default:(Sys.getcwd ()) in
  let stamp = timestamp () in
  let seen = Hashtbl.create 8 in
  let lines = ref [] in
  List.iter
    (fun path ->
      if not (Hashtbl.mem seen path) then begin
        Hashtbl.add seen path ();
        if Sys.file_exists path then begin
          let backup = backup_path path stamp in
          try
            Unix.rename path backup;
            lines :=
              Printf.sprintf "cleaned %s -> %s" path backup :: !lines
          with Unix.Unix_error (error, _, _) ->
            lines :=
              Printf.sprintf "failed %s: %s" path
                (Unix.error_message error)
              :: !lines
        end
      end)
    (targets ~config ~cwd);
  match List.rev !lines with
  | [] -> [ "no legacy codex state found" ]
  | lines -> lines
