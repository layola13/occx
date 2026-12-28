(* Sandbox unit-test fourth round: the residual registry left by
   round 3 (codex_sandbox_unit_test_wslg_lifecycle_semantics),
   pinned against production code, semantic 1:1 only; no upstream
   test code copied.  Pinned here (9 residual cases; 11 checks,
   because the two linux_run_main base cases were already counted
   as selected and only their 4 test_case expansions were
   residual):
   - linux_run_main extra 4: detects_proc_mount_failures second
     destination and ignores_unrelated_mount_errors expansions
     2-4 (both base cases pinned too, against the production
     Codex_bwrap matcher and its Codex_helper_stage_order twin).
   - bwrap extra 2: missing_denials_share_one_visible_mask, both
     test_case arms (shared missing parent, missing protected
     parent) against the production filesystem-plan planner.
   - proxy_routing live bridge 2:
     a_reset_on_either_side_releases_the_bridge_permit and
     upload_failure_drains_the_pending_response, real loopback
     sockets with SO_LINGER-zero resets against the production
     Codex_managed_proxy_bridge copy pump and connection slots.
   - sandboxing manager extra 1:
     self_helper_tracks_gate_changes_after_unlink_without_
     switching_external_launchers, real fd over an unlinked and
     replaced bundle file against the self-helper registry.
   lion classification: proc-mount matching is pure semantic;
   missing-denial masking is mock-IO (temp fs planner, no host
   mutation); bridge reset/drain and self-helper gate tracking
   are mock-IO (loopback listener, temp fs, real fd; no external
   network).  Remaining residual: sandboxing launch windows
   tilde 1 is blocked platform, never fake-pinned.
   platform_verified = false (seatbelt/windows arms unclaimed).

   Production deviation found by pinning (fixed): the bridge copy
   pump was a single select loop that shut both sockets down
   immediately on any copy error and swallowed the error, so an
   upload failure truncated a pending response and callers could
   not observe the failure.  It is now upstream's two
   copy_and_shutdown threads: destination write shutdown, peer
   signal, 1s flush grace on error before both-sides shutdown,
   and the copy error returned (download error wins). *)

let platform_verified = false

let pinned_count = 9

let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform") ]

module B = Codex_bwrap
module Bridge = Codex_managed_proxy_bridge
module Hs = Codex_helper_stage_order
module Lb = Codex_sandbox_launch_boundary_semantics
module R = Codex_linux_managed_proxy_routing

external set_linger_zero : int -> unit = "caml_codex_set_linger_zero"

let fd_of (d : Unix.file_descr) : int = Obj.magic d

let temp_root =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-sandbox-ut4-%d" (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  dir

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_all_descr descr =
  let buffer = Bytes.create 4096 in
  let acc = Buffer.create 64 in
  let rec loop () =
    match Unix.read descr buffer 0 (Bytes.length buffer) with
    | 0 -> Buffer.contents acc
    | n ->
        Buffer.add_subbytes acc buffer 0 n;
        loop ()
  in
  loop ()

(* ---- linux_run_main_tests.rs proc-mount matcher ---- *)

let proc_matchers_agree stderr expected =
  B.is_proc_mount_failure stderr = expected
  && Hs.is_proc_mount_failure stderr = expected

let detects_proc_mount_failures destination =
  List.for_all
    (fun error ->
      proc_matchers_agree
        (Printf.sprintf "bwrap: Can't mount proc on %s: %s\n" destination
           error)
        true)
    [ "Invalid argument"; "Operation not permitted"; "Permission denied" ]

let ignores_unrelated_mount_errors stderr =
  proc_matchers_agree stderr false

(* ---- bwrap_tests.rs missing_denials_share_one_visible_mask ---- *)

let wr root =
  { Codex_sandbox_policy.root;
    read_only_subpaths = [];
    protected_entries = [];
    protected_metadata_names = [] }

let count_window args window =
  let rec take n = function
    | [] -> []
    | x :: rest -> if n = 0 then [] else x :: take (n - 1) rest
  in
  let rec go acc = function
    | [] -> acc
    | (_ :: rest) as args ->
        go
          (if take (List.length window) args = window then acc + 1 else acc)
          rest
  in
  go 0 args

let missing_denials_share_one_visible_mask parent denied =
  let workspace = Filename.concat temp_root "ws" in
  (try Unix.mkdir workspace 0o755
   with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  let plan =
    { B.read_roots = None;
      writable_roots = [ wr workspace ];
      unreadable_paths =
        List.map (Filename.concat workspace) denied }
  in
  let parent_path = Filename.concat workspace parent in
  match
    B.create_bwrap_command_args ~command:[ "/bin/true" ]
      ~policy:Codex_sandbox_policy.new_read_only_policy
      ~sandbox_policy_cwd:workspace ~command_cwd:workspace
      { B.default_bwrap_options with filesystem_plan = Some plan }
  with
  | Error _ -> false
  | Ok args ->
      (* Exactly one synthetic target under the parent: the parent
         itself, masked as an empty directory mounted read-only;
         no denied child gets its own mask, and planning does not
         materialize the missing parent on the host. *)
      count_window args
        [ "--perms"; "555"; "--tmpfs"; parent_path; "--remount-ro";
          parent_path ]
      = 1
      && List.for_all
           (fun child ->
             not (List.mem (Filename.concat workspace child) args))
           denied
      && not (Sys.file_exists parent_path)

(* ---- proxy_routing_tests.rs live bridge ---- *)

let loopback_listener () =
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 4;
  listener

let connect_pair listener =
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> 0
  in
  let peer = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.connect peer (Unix.ADDR_INET (Unix.inet_addr_loopback, port));
  let accepted, _ = Unix.accept listener in
  (peer, accepted)

let reset_peer peer =
  set_linger_zero (fd_of peer);
  Unix.close peer

let a_reset_on_either_side_releases_the_bridge_permit () =
  let listener = loopback_listener () in
  let one_arm reset_upstream =
    let reset_peer_sock, reset_socket = connect_pair listener in
    let idle_peer, idle_socket = connect_pair listener in
    let slots =
      { Bridge.slots = { R.available = 1 };
        Bridge.slots_mutex = Mutex.create () }
    in
    let upstream, client =
      if reset_upstream then (reset_socket, idle_socket)
      else (idle_socket, reset_socket)
    in
    let acquired =
      Bridge.slots_acquire slots ~transparent_tcp:false
    in
    let result = ref (Ok ()) in
    let worker =
      Thread.create
        (fun () ->
          result := Bridge.proxy_bidirectional upstream client;
          Bridge.slots_release slots)
        ()
    in
    reset_peer reset_peer_sock;
    (* The permit must come back within 5s while the idle peer is
       still open: the error direction shuts both sockets down
       after its 1s flush grace instead of waiting for the idle
       direction's EOF. *)
    let deadline = Unix.gettimeofday () +. 5.0 in
    let rec wait_permit () =
      if Bridge.slots_acquire slots ~transparent_tcp:false then true
      else if Unix.gettimeofday () >= deadline then false
      else begin
        Thread.delay 0.01;
        wait_permit ()
      end
    in
    let permit_back = acquired && wait_permit () in
    Thread.join worker;
    let is_error = match !result with Error _ -> true | Ok () -> false in
    Unix.close idle_peer;
    Unix.close upstream;
    Unix.close client;
    permit_back && is_error
  in
  let passed = one_arm false && one_arm true in
  Unix.close listener;
  passed

let upload_failure_drains_the_pending_response () =
  let listener = loopback_listener () in
  let server, upstream = connect_pair listener in
  let peer, client = connect_pair listener in
  ignore (Unix.write server (Bytes.of_string "response") 0 8);
  let peeked =
    Unix.recv upstream (Bytes.create 1) 0 1 [ Unix.MSG_PEEK ]
  in
  reset_peer server;
  ignore (Unix.write peer (Bytes.of_string "upload") 0 6);
  Unix.shutdown peer Unix.SHUTDOWN_SEND;
  let result = Bridge.proxy_bidirectional upstream client in
  let response = read_all_descr peer in
  Unix.close peer;
  Unix.close upstream;
  Unix.close client;
  Unix.close listener;
  peeked > 0
  && (match result with Error _ -> true | Ok () -> false)
  && response = "response"

(* ---- manager_tests.rs self-helper gate tracking ---- *)

let self_helper_tracks_gate_changes () =
  let package = Filename.concat temp_root "package" in
  (try Unix.mkdir package 0o755
   with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  let exe = Filename.concat package "codex" in
  let alias = Filename.concat package "codex-linux-sandbox" in
  let bundle = Filename.concat package "bwrap" in
  write_file bundle "A";
  let file = Unix.openfile bundle [ Unix.O_RDONLY ] 0 in
  Unix.set_close_on_exec file;
  let fd = fd_of file in
  let external_exe =
    Filename.concat (Filename.concat package "external")
      "codex-linux-sandbox"
  in
  let registry = Lb.self_helper_registry_new () in
  let attempts = ref 0 in
  let registered =
    Lb.register_self_helper registry ~exe ~alias:(Some alias)
  in
  (* The bundle path is unlinked and replaced after registration;
     the sealed fd must still name the original contents. *)
  Unix.unlink bundle;
  write_file bundle "B";
  let enabled = ref false in
  let seal () =
    incr attempts;
    if !attempts = 1 then Error `Other else Ok (Some fd)
  in
  let prepare program =
    let exec =
      { Lb.pinned_command = [ program; "--sandbox-policy-cwd"; package ];
        Lb.pinned_native_program = Some program;
        Lb.pinned_attached_fds = [] }
    in
    let outcome =
      Lb.pinned_prepare registry ~exe:program
        ~gate_enabled:(fun () -> !enabled)
        ~seal ~otel_present:false
        ~open_route_report:(fun () -> Error "none")
        exec
    in
    (outcome, exec)
  in
  let head = function x :: _ -> x | [] -> "" in
  let _, original = prepare alias in
  let gate_off_untouched =
    original.Lb.pinned_command
    = [ alias; "--sandbox-policy-cwd"; package ]
    && original.Lb.pinned_attached_fds = [] && !attempts = 0
  in
  enabled := true;
  let _, external_exec = prepare external_exe in
  let external_untouched =
    head external_exec.Lb.pinned_command = external_exe && !attempts = 0
  in
  let _, retry = prepare alias in
  let first_attempt_pending =
    head retry.Lb.pinned_command = "/proc/self/exe"
    && retry.Lb.pinned_attached_fds = [] && !attempts = 1
  in
  let sealed_ok =
    List.for_all
      (fun program ->
        let _, exec = prepare program in
        head exec.Lb.pinned_command = "/proc/self/exe"
        && exec.Lb.pinned_attached_fds = [ fd ])
      [ alias; exe ]
    && !attempts = 2
  in
  let fd_path = Printf.sprintf "/proc/self/fd/%d" fd in
  let contents =
    let descr = Unix.openfile fd_path [ Unix.O_RDONLY ] 0 in
    let data = read_all_descr descr in
    Unix.close descr;
    data
  in
  let child_status =
    Unix.system
      (Printf.sprintf "/bin/sh -c 'test ! -e \"$1\"' sh %s"
         (Filename.quote fd_path))
  in
  enabled := false;
  let _, gate_off_again = prepare alias in
  registered && gate_off_untouched && external_untouched
  && first_attempt_pending && sealed_ok && contents = "A"
  && child_status = Unix.WEXITED 0
  && gate_off_again.Lb.pinned_command = original.Lb.pinned_command

let checks =
  [ ( "unit linux_run_main detects_proc_mount_failures older bubblewrap",
      detects_proc_mount_failures "/newroot/proc" );
    ( "unit linux_run_main detects_proc_mount_failures bubblewrap 0.12",
      detects_proc_mount_failures "/proc" );
    ( "unit linux_run_main ignores_unrelated_mount_errors non proc mount",
      ignores_unrelated_mount_errors
        "bwrap: Can't bind mount /dev/null: Operation not permitted" );
    ( "unit linux_run_main ignores_unrelated_mount_errors different destination",
      ignores_unrelated_mount_errors
        "bwrap: Can't mount proc on /proc-other: Operation not permitted" );
    ( "unit linux_run_main ignores_unrelated_mount_errors unhandled mount error",
      ignores_unrelated_mount_errors
        "bwrap: Can't mount proc on /proc: Limit exceeded (ENOSPC)" );
    ( "unit linux_run_main ignores_unrelated_mount_errors unrelated error on a different line",
      ignores_unrelated_mount_errors
        "bwrap: Can't mount proc on /newroot/proc: Limit exceeded (ENOSPC)\n\
         bwrap: Permission denied" );
    ( "unit bwrap missing_denials_share_one_visible_mask shared missing parent",
      missing_denials_share_one_visible_mask "settings"
        [ "settings/one"; "settings/two" ] );
    ( "unit bwrap missing_denials_share_one_visible_mask missing protected parent",
      missing_denials_share_one_visible_mask ".aws"
        [ ".aws/credentials-dir" ] );
    ( "unit proxy_routing a_reset_on_either_side_releases_the_bridge_permit",
      a_reset_on_either_side_releases_the_bridge_permit () );
    ( "unit proxy_routing upload_failure_drains_the_pending_response",
      upload_failure_drains_the_pending_response () );
    ( "unit manager self_helper_tracks_gate_changes_after_unlink",
      self_helper_tracks_gate_changes () ) ]
