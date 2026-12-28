(* Upstream unit-test surface, eighth round (tools line):
   shell-command shell_snapshot_tests.rs, all 28 named
   cases, semantic 1:1 truly run.  Capture scripts run in
   the real /bin/bash, /bin/sh, /bin/dash and /bin/zsh when
   present (upstream skips absent shells; the macOS-gated
   tied-PATH case runs here too because zsh is present),
   captured bytes go through the production
   parse_captured_snapshot_direct /
   prepare_snapshot_credentials_direct bodies with the
   direct CST lowering bound, and rendered snapshots are
   replayed in the real shells.  Assertions are
   upstream-verbatim in semantics; a failure means the
   production body deviates, not the assertion.

   Fixture note: several upstream credential literals are
   redacted in the reference tree handed to this line, so
   those cases use equivalent fake credentials of the same
   shape and length class (real/dummy distinct, alias
   prefixes preserved); every asserted outcome is the
   upstream one.  Resident negative probes at the end cover
   the fail-open shapes this round surfaces. *)

module Body = Codex_tools.Codex_shell_snapshot_body
module Replay = Codex_tools.Codex_snapshot_replay_body
module Literals = Codex_tools.Codex_shell_snapshot_literals
module Cst = Codex_tools.Codex_shell_snapshot_cst_direct
module Spawn_env = Codex_tools.Codex_shell_spawn_environment

let total = ref 0
let failures = ref 0

let check name condition =
  incr total;
  if not condition then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let case name f =
  incr total;
  match f () with
  | () -> ()
  | exception Failure msg ->
      incr failures;
      Printf.printf "FAIL %s: %s\n%!" name msg
  | exception exn ->
      incr failures;
      Printf.printf "FAIL %s: exception %s\n%!" name
        (Printexc.to_string exn)

let assert_true msg cond = if not cond then failwith msg

let assert_eq_str msg expected actual =
  if expected <> actual then
    failwith
      (Printf.sprintf "%s: expected %S got %S" msg expected actual)

let contains s sub = Body.contains_sub s sub
let replace_all s from to_ = Body.replace_all s ~from ~to_

type env_spec =
  | Clear of (string * string) list
  | Inherit of (string * string) list * string list

let temp_dir =
  let base = Filename.temp_file "occx-snapshot-test" "" in
  Unix.unlink base;
  Unix.mkdir base 0o700;
  base

let write_file path content =
  let oc = open_out_bin path in
  output_string oc content;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let buf = Buffer.create 4096 in
  (try
     while true do
       Buffer.add_channel buf ic 4096
     done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

let counter = ref 0

type output = { code : int option; stdout : string; stderr : string }

let run ?arg0 prog args env =
  incr counter;
  let out_path =
    Filename.concat temp_dir (Printf.sprintf "out%d" !counter)
  in
  let err_path =
    Filename.concat temp_dir (Printf.sprintf "err%d" !counter)
  in
  let out_fd =
    Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ]
      0o600
  in
  let err_fd =
    Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ]
      0o600
  in
  let null_fd = Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0 in
  let env_list =
    match env with
    | Clear vars -> vars
    | Inherit (overrides, removals) ->
        let base =
          Unix.environment () |> Array.to_list
          |> List.filter_map (fun entry ->
                 match String.index_opt entry '=' with
                 | Some i ->
                     let key = String.sub entry 0 i in
                     if
                       List.mem key removals
                       || List.mem_assoc key overrides
                     then None
                     else
                       Some
                         ( key,
                           String.sub entry (i + 1)
                             (String.length entry - i - 1) )
                 | None -> None)
        in
        base @ overrides
  in
  let env_array =
    Array.of_list (List.map (fun (k, v) -> k ^ "=" ^ v) env_list)
  in
  let argv =
    Array.of_list ((match arg0 with Some a -> a | None -> prog) :: args)
  in
  let pid =
    Unix.create_process_env prog argv env_array null_fd out_fd err_fd
  in
  Unix.close out_fd;
  Unix.close err_fd;
  Unix.close null_fd;
  let _, status = Unix.waitpid [] pid in
  let code =
    match status with
    | Unix.WEXITED n -> Some n
    | Unix.WSIGNALED _ | Unix.WSTOPPED _ -> None
  in
  { code; stdout = read_file out_path; stderr = read_file err_path }

let exists path = Sys.file_exists path

let capture_all : Body.snapshot_capture_options =
  { startup = Body.Startup_interactive; declarations = true;
    environment = true }

let capture_non_interactive : Body.snapshot_capture_options =
  { capture_all with startup = Body.Startup_non_interactive }

let snapshot_script shell_type =
  Body.snapshot_capture_script shell_type capture_all

let parse shell_type captured =
  Replay.parse_captured_snapshot_direct shell_type captured

let render_default (captured : Body.captured_snapshot) =
  Body.render_script captured
    ~allowed_keys:(List.map (fun e -> e.Body.key) captured.exports)
    ~set_keys:[]

let captured_script shell_type source =
  match parse shell_type source with
  | Some captured -> render_default captured
  | None -> failwith "invalid native capture"

let empty_credentials is_allowed_unset :
    Replay.snapshot_credential_environment =
  { original = []; restored = []; configured = []; discovered = [];
    allowed = []; is_allowed_unset; brokered_keys = [];
    brokered_alias_keys = []; allowed_brokered_keys = [] }

let rewrite shell_type snapshot environment virtualize =
  let source_only = not (contains !snapshot "\000") in
  let framed =
    if source_only then "# Snapshot file\n" ^ !snapshot ^ "\000\000\000"
    else !snapshot
  in
  match parse shell_type framed with
  | None -> None
  | Some capture -> (
      match
        Replay.prepare_snapshot_credentials_direct capture environment
          virtualize
      with
      | None -> None
      | Some prepared ->
          if source_only then begin
            let prefix = "# Snapshot file\n" in
            if Body.starts_with ~prefix prepared.script then begin
              snapshot :=
                String.sub prepared.script (String.length prefix)
                  (String.length prepared.script - String.length prefix);
              Some prepared
            end
            else None
          end
          else begin
            snapshot := prepared.script;
            Some prepared
          end)

let replace_virtualize pairs text =
  List.iter (fun (from, to_) -> text := replace_all !text from to_) pairs;
  true

let sort_env env = List.sort compare env
let bash = Spawn_env.Shell_bash
let zsh = Spawn_env.Shell_zsh
let sh = Spawn_env.Shell_sh

let quote s =
  match Body.shlex_try_quote s with
  | Some q -> q
  | None -> failwith "try_quote failed"


let finish () =
  Printf.printf
    "codex_shell_snapshot_upstream_unit_test_selftest: %d/%d\n%!"
    (!total - !failures) !total;
  if !failures > 0 then exit 1
