(* Sandbox unit-test second round: daemon_mounts (30 cases incl.
   test_case expansions), managed_tcp DNS names (3), wslg (3) and
   exec_util (1) pinned against production code, semantic 1:1
   only; no upstream test code copied.  lion classification:
   daemon check_mounts / DNS answer / mount_identity are pure
   semantic; wslg duplicate-root and exec_util cloexec are
   mock-IO (temp fs / real fd, no host mutation).  Remaining
   residual registered below, never fake-pinned:
   bwrap_wslg 10 (planner mock-IO), proxy_lifecycle 8 (fd
   handoff mock-IO), linux_run_main extra 4, bwrap extra 2,
   credential_file_env 1, helper_mounts 1, managed_tcp_relay 1,
   proxy_routing live bridge 2, sandboxing manager extra 1;
   sandboxing launch windows tilde 1 is blocked platform.
   platform_verified = false (seatbelt/windows arms unclaimed). *)

let platform_verified = false

let residual_registry =
  [ ("linux-sandbox bwrap_wslg", 10, "mock-io");
    ("linux-sandbox proxy_lifecycle", 8, "mock-io");
    ("linux-sandbox linux_run_main extra", 4, "pure-semantic");
    ("linux-sandbox bwrap extra", 2, "mock-io");
    ("linux-sandbox credential_file_env", 1, "mock-io");
    ("linux-sandbox helper_mounts", 1, "mock-io");
    ("linux-sandbox managed_tcp_relay", 1, "mock-io");
    ("linux-sandbox proxy_routing live bridge", 2, "mock-io");
    ("sandboxing manager extra", 1, "pure-semantic");
    ("sandboxing launch windows tilde", 1, "blocked-platform") ]

module D = Codex_daemon_mount_alias
module R = Codex_linux_managed_proxy_routing
module H = Codex_linux_helper_mounts

type kind = Ok_paths of string list | Permission_denied | Other_error

let classify = function
  | Ok paths -> Ok_paths paths
  | Error msg ->
      if String.length msg >= 11 && String.sub msg 0 11 = "app-server "
      then Permission_denied
      else Other_error

let check ?(filesystem = D.Other_filesystem) ?(masked_root = None)
    ~directory ~device ~mount_id mountinfo =
  classify
    (D.daemon_check_mounts ~directory ~device ~filesystem ~mount_id
       ~mountinfo ~masked_root)

let dir = "/tmp/codex-daemon-1000"
let is_ok = function Ok_paths _ -> true | _ -> false

let daemon_checks =
  [ ( "unit daemon btrfs_bind_mount_masks_aliases_for_both_device_numbers",
      check ~filesystem:D.Btrfs ~directory:dir ~device:"0:2"
        ~mount_id:(Some "2")
        "1 0 0:1 / / rw - btrfs disk rw\n\
         2 1 0:1 /var/lib/system-tmp /tmp rw shared:1 - btrfs disk rw\n\
         3 1 0:1 /var/lib/system-tmp /mount-device-alias rw - btrfs disk rw\n\
         4 1 0:2 /var/lib/system-tmp /stat-device-alias rw - btrfs disk rw\n\
         5 1 0:3 mnt:[1234] /run/example.mnt rw - nsfs nsfs rw\n"
      = Ok_paths
          [ "/mount-device-alias/codex-daemon-1000";
            "/stat-device-alias/codex-daemon-1000";
            "/tmp/codex-daemon-1000";
            "/var/lib/system-tmp/codex-daemon-1000" ] ) ]
  @ List.map
      (fun (name, filesystem, mount_fs, mount_id) ->
        ( "unit daemon device_mismatch_requires_verified_btrfs_mount " ^ name,
          check ~filesystem ~directory:dir ~device:"0:2" ~mount_id
            (Printf.sprintf "1 0 0:1 / / rw - %s disk rw\n" mount_fs)
          = Other_error ))
      [ ("unverified descriptor filesystem", D.Other_filesystem, "btrfs", Some "1");
        ("inconsistent mount filesystem", D.Btrfs, "ext4", Some "1");
        ("unavailable mount id", D.Btrfs, "btrfs", None);
        ("missing mount id", D.Btrfs, "btrfs", Some "missing") ]
  @ List.map
      (fun (name, device, root, destination) ->
        ( "unit daemon btrfs_device_mismatch_still_rejects_unsafe_mounts "
          ^ name,
          check ~filesystem:D.Btrfs ~directory:dir ~device:"0:2"
            ~mount_id:(Some "1")
            (Printf.sprintf
               "1 0 0:1 /@ / rw - btrfs disk rw\n\
                2 1 %s %s %s rw - btrfs disk rw\n"
               device root destination)
          = Permission_denied ))
      [ ("mount device directory alias", "0:1", "/@/tmp/codex-daemon-1000", "/alias");
        ("stat device socket alias", "0:2", "/@/tmp/codex-daemon-1000/rpc.sock", "/alias.sock") ]
  @ [ ( "unit daemon btrfs_device_mismatch_rejects_duplicate_mount_id",
        check ~filesystem:D.Btrfs ~directory:dir ~device:"0:2"
          ~mount_id:(Some "1")
          "1 0 0:1 /@ / rw - btrfs disk rw\n1 0 0:1 /@ / rw - btrfs disk rw\n"
        = Other_error ) ]
  @ List.map
      (fun (name, root, destination, allowed) ->
        let mounts =
          Printf.sprintf
            "1 0 0:1 / / rw - ext4 disk rw\n2 1 0:1 %s %s rw - ext4 disk rw\n"
            root destination
        in
        let visible = if destination = "/tmp" then "2" else "1" in
        ( "unit daemon accepts_only_mounts_that_can_keep_the_directory_masked "
          ^ name,
          List.for_all
            (fun mount_id ->
              is_ok (check ~directory:dir ~device:"0:1" ~mount_id mounts)
              = allowed)
            [ Some visible; None ] ))
      [ ("ancestor alias", "/tmp", "/host-tmp", true);
        ("directory alias", "/tmp/codex-daemon-1000", "/alias", false);
        ("socket alias", "/tmp/codex-daemon-1000/rpc.sock", "/alias.sock", false);
        ("root alias", "/", "/host", true);
        ("unrelated project bind", "/workspace", "/project", true);
        ("same location", "/tmp", "/tmp", true);
        ("escaped alias", "/tmp", "/host\\040tmp", true);
        ("nested mount", "/other", "/tmp/codex-daemon-1000/nested", false) ]
  @ List.map
      (fun (name, device, root, destination, expected) ->
        let mounts =
          Printf.sprintf
            "1 0 0:1 / / rw - ext4 disk rw\n2 1 %s %s %s rw - nsfs nsfs rw\n"
            device root destination
        in
        ( "unit daemon validates_namespace_mounts_by_device_and_destination "
          ^ name,
          List.for_all
            (fun mount_id ->
              match
                ( check ~directory:dir ~device:"0:1" ~mount_id mounts,
                  expected )
              with
              | Ok_paths _, `Ok -> true
              | Permission_denied, `Permission -> true
              | Other_error, `Other -> true
              | _ -> false)
            [ Some "1"; None ] ))
      [ ("unrelated mount namespace", "0:2", "mnt:[4026532835]", "/run/snapd/ns/example.mnt", `Ok);
        ("unrelated network namespace", "0:2", "net:[4026531840]", "/run/netns/example", `Ok);
        ("nested namespace mount", "0:2", "mnt:[4026532835]", "/tmp/codex-daemon-1000/ns", `Permission);
        ("non-path root on socket filesystem", "0:1", "mnt:[4026532835]", "/run/snapd/ns/example.mnt", `Other);
        ("relative destination", "0:2", "mnt:[4026532835]", "relative/ns", `Other);
        ("invalid destination escape", "0:2", "mnt:[4026532835]", "/run/snapd/ns/\\invalid", `Other) ]
  @ [ ( "unit daemon unrelated_namespace_mount_does_not_hide_a_socket_alias",
        List.for_all
          (fun mount_id ->
            check ~directory:dir ~device:"0:1" ~mount_id
              "1 0 0:1 / / rw - ext4 disk rw\n\
               2 1 0:2 net:[4026531840] /run/netns/example rw - nsfs nsfs rw\n\
               3 1 0:1 /tmp/codex-daemon-1000 /alias rw - ext4 disk rw\n"
            = Permission_denied)
          [ Some "1"; None ] );
      ( "unit daemon masks_alias_when_tmp_is_itself_a_bind_mount",
        let mounts =
          "1 0 0:1 / / rw - ext4 disk rw\n2 1 0:1 /backing/tmp /tmp rw - ext4 disk rw\n"
        in
        let expected =
          Ok_paths [ "/backing/tmp/codex-daemon-1000"; "/tmp/codex-daemon-1000" ]
        in
        check ~directory:dir ~device:"0:1" ~mount_id:(Some "2") mounts
        = expected
        && check ~directory:dir ~device:"0:1" ~mount_id:(Some "2")
             (mounts
              ^ "3 1 0:1 /tmp/codex-daemon-1000 /tmp/codex-daemon-1000 rw - ext4 disk rw\n")
           = expected );
      ( "unit daemon accepts_private_tmp_filesystem_and_resolves_stacked_mounts",
        let mounts =
          "1 0 0:1 / / rw - ext4 disk rw\n2 1 0:2 / /tmp rw - tmpfs tmpfs rw\n"
        in
        is_ok (check ~directory:dir ~device:"0:2" ~mount_id:(Some "2") mounts)
        && is_ok (check ~directory:dir ~device:"0:2" ~mount_id:None mounts)
        && not (is_ok (check ~directory:dir ~device:"0:2" ~mount_id:(Some "missing") mounts))
        && not (is_ok (check ~directory:dir ~device:"0:2" ~mount_id:(Some "1") mounts))
        && not (is_ok (check ~directory:dir ~device:"0:3" ~mount_id:None mounts))
        && (let stacked = mounts ^ "3 2 0:2 /other /tmp rw - tmpfs tmpfs rw\n" in
            is_ok (check ~directory:dir ~device:"0:2" ~mount_id:(Some "3") stacked)
            && not (is_ok (check ~directory:dir ~device:"0:2" ~mount_id:None stacked))) );
      ( "unit daemon rejects_open_mount_that_has_been_covered",
        let mounts =
          "1 0 0:1 / / rw - ext4 disk rw\n\
           2 1 0:1 /tmp/private-old/tmp /tmp rw - ext4 disk rw\n\
           3 2 0:1 /tmp/private-new/tmp /tmp rw - ext4 disk rw\n"
        in
        not (is_ok (check ~directory:dir ~device:"0:1" ~mount_id:(Some "2") mounts))
        && is_ok (check ~directory:dir ~device:"0:1" ~mount_id:(Some "3") mounts)
        && (let exposed =
              mounts
              ^ "4 1 0:1 /tmp/private-new/tmp/codex-daemon-1000 /outside rw - ext4 disk rw\n"
            in
            List.for_all
              (fun mount_id ->
                not (is_ok (check ~directory:dir ~device:"0:1" ~mount_id exposed)))
              [ Some "2"; Some "3"; None ]) );
      ( "unit daemon rejects_mount_hidden_by_an_ancestor_overmount",
        let directory = "/tmp/private/codex-daemon-1000" in
        let mounts =
          "1 0 0:1 / / rw - ext4 disk rw\n\
           2 1 0:2 / /tmp rw - tmpfs tmpfs rw\n\
           3 2 0:3 / /tmp/private rw - tmpfs tmpfs rw\n"
        in
        is_ok (check ~directory ~device:"0:3" ~mount_id:(Some "3") mounts)
        && (let covered = mounts ^ "4 2 0:2 /other /tmp rw - tmpfs tmpfs rw\n" in
            not (is_ok (check ~directory ~device:"0:3" ~mount_id:(Some "3") covered))
            && is_ok (check ~directory ~device:"0:2" ~mount_id:(Some "4") covered)) ) ]
  @ List.map
      (fun (name, root, parent) ->
        let mounts =
          Printf.sprintf
            "1 0 0:1 / %s rw - ext4 disk rw\n2 1 0:1 %s /tmp rw - ext4 disk rw\n"
            parent root
        in
        ( "unit daemon accepts_private_tmp_bind_and_maskable_aliases " ^ name,
          is_ok (check ~directory:dir ~device:"0:1" ~mount_id:(Some "2") mounts)
          && not (is_ok (check ~directory:dir ~device:"0:1" ~mount_id:None mounts))
          && List.for_all
               (fun (alias_root, destination, can_mask) ->
                 is_ok
                   (check ~directory:dir ~device:"0:1" ~mount_id:(Some "2")
                      (mounts
                       ^ Printf.sprintf
                           "3 2 0:1 %s %s rw - ext4 disk rw\n" alias_root
                           destination))
                 = can_mask)
               [ (root, "/tmp/exposed", true);
                 (root ^ "/codex-daemon-1000/rpc.sock", "/tmp/alias.sock", false);
                 ("/", "/host", true) ] ))
      [ ("tmp on root filesystem", "/tmp/systemd-private-service/tmp", "/");
        ("tmp on separate filesystem", "/systemd-private-service/tmp", "/tmp") ]
  @ [ ( "unit daemon masked_wslg_alias_does_not_skip_other_socket_masks",
        let mounts =
          "1 0 0:1 / / rw - ext4 disk rw\n2 1 0:1 / /mnt/wslg/distro rw - ext4 disk rw\n"
        in
        List.for_all
          (fun mount_id ->
            check ~directory:dir ~device:"0:1" ~mount_id mounts
            = Ok_paths [ "/mnt/wslg/distro/tmp/codex-daemon-1000"; dir ]
            && check ~masked_root:(Some "/mnt/wslg/distro") ~directory:dir
                 ~device:"0:1" ~mount_id mounts
               = Ok_paths [ dir ]
            && check ~masked_root:(Some "/mnt/wslg/distro") ~directory:dir
                 ~device:"0:1" ~mount_id
                 (mounts ^ "3 1 0:1 /tmp /host-tmp rw - ext4 disk rw\n")
               = Ok_paths [ "/host-tmp/codex-daemon-1000"; dir ])
          [ Some "1"; None ] ) ]

(* ---- managed_tcp DNS names ---- *)

let dns_query name qtype =
  let buf = Buffer.create 64 in
  let add_u16 v =
    Buffer.add_char buf (Char.chr ((v lsr 8) land 0xff));
    Buffer.add_char buf (Char.chr (v land 0xff))
  in
  add_u16 1; add_u16 0x0100; add_u16 1; add_u16 0; add_u16 0; add_u16 0;
  List.iter
    (fun label ->
      Buffer.add_char buf (Char.chr (String.length label));
      Buffer.add_string buf label)
    (String.split_on_char '.' name);
  Buffer.add_char buf '\000';
  add_u16 qtype; add_u16 1;
  Buffer.contents buf

let last_bytes s n = String.sub s (String.length s - n) n

let dns_checks =
  [ ( "unit managed_tcp both_families_retain_the_original_name_and_literal_ips_are_separate",
      let names = R.dns_names_new () in
      match
        ( R.dns_answer names (dns_query "Db.Example" 1),
          R.dns_answer names (dns_query "db.example" 28) )
      with
      | Some a, Some aaaa ->
          let ip4 =
            let b = last_bytes a 4 in
            Printf.sprintf "%d.%d.%d.%d" (Char.code b.[0]) (Char.code b.[1])
              (Char.code b.[2]) (Char.code b.[3])
          in
          let id6 =
            let b = last_bytes aaaa 16 in
            (Char.code b.[14] lsl 8) lor Char.code b.[15]
          in
          R.dns_lookup_v4 names ip4 = Ok (Some "db.example")
          && R.dns_lookup_v6_id names id6 = Ok (Some "db.example")
          && R.dns_lookup_v4 names "203.0.113.19" = Ok None
      | _ -> false );
    ( "unit managed_tcp capacity_exhaustion_never_reassigns_an_existing_address",
      let names = R.dns_names_new () in
      match R.dns_answer names (dns_query "first.example" 1) with
      | None -> false
      | Some first ->
          for n = 1 to R.dns_max_names - 1 do
            ignore
              (R.dns_answer names
                 (dns_query (Printf.sprintf "n%d.example" n) 1))
          done;
          (match R.dns_answer names (dns_query "new.example" 1) with
           | Some reply -> Char.code reply.[3] land 15 = 2
           | None -> false)
          && R.dns_answer names (dns_query "first.example" 1) = Some first );
    ( "unit managed_tcp malformed_and_unsupported_questions_cannot_allocate_an_alias",
      let names = R.dns_names_new () in
      let packet = Bytes.of_string (dns_query "valid.example" 1) in
      Bytes.set packet 12 '\xc0';
      let counts = Bytes.of_string (dns_query "valid.example" 1) in
      for i = 6 to 11 do Bytes.set counts i '\xff' done;
      R.dns_answer names (String.make 11 '\000') = None
      && R.dns_answer names (Bytes.to_string packet) = None
      && R.dns_answer names (Bytes.to_string counts) = None
      && (match R.dns_answer names (dns_query "valid.example" 15) with
          | Some reply -> Char.code reply.[7] = 0
          | None -> false)
      && names.R.names = [] ) ]

(* ---- wslg ---- *)

let wslg_checks =
  [ ( "unit wslg ordinary_paths_do_not_identify_a_duplicate_root",
      let base =
        Filename.concat (Filename.get_temp_dir_name ())
          (Printf.sprintf "occx-wslg-%d" (Unix.getpid ()))
      in
      (try Unix.mkdir base 0o755 with Unix.Unix_error _ -> ());
      let file = Filename.concat base "file" in
      let oc = open_out_bin file in
      output_string oc "fixture";
      close_out oc;
      let link = Filename.concat base "link" in
      (try Unix.symlink "/" link with Unix.Unix_error _ -> ());
      List.for_all
        (fun path -> H.wslg_is_duplicate_root path = Ok false)
        [ base; file; link; Filename.concat base "missing";
          Filename.concat file "child" ]
      && H.wslg_is_duplicate_root "/" = Ok true );
    ( "unit wslg mount_identity_distinguishes_roots_on_the_same_device",
      let mounts =
        "36 25 8:16 / / rw - ext4 /dev/sdb rw\n\
         39 25 8:16 / /mnt/wslg/distro rw - ext4 /dev/sdb rw\n\
         40 25 8:16 /other /unrelated rw - ext4 /dev/sdb rw\n\
         41 25 0:45 / /different-device rw - tmpfs tmpfs rw\n"
      in
      H.mount_identity mounts "/" = H.mount_identity mounts "/mnt/wslg/distro"
      && H.mount_identity mounts "/" <> H.mount_identity mounts "/unrelated"
      && H.mount_identity mounts "/"
         <> H.mount_identity mounts "/different-device"
      && H.mount_identity mounts "/missing" = Ok None );
    ( "unit wslg conflicting_stacked_mounts_are_ambiguous",
      match
        H.mount_identity
          "36 25 8:16 / / rw - ext4 /dev/sdb rw\n\
           39 25 8:16 / /mnt/wslg/distro rw - ext4 /dev/sdb rw\n\
           40 39 0:45 / /mnt/wslg/distro rw - tmpfs tmpfs rw\n"
          "/mnt/wslg/distro"
      with
      | Error _ -> true
      | Ok _ -> false ) ]

(* ---- exec_util: preserved files are made inheritable ---- *)

let exec_util_checks =
  [ ( "unit exec_util preserved_files_are_made_inheritable",
      let r, w = Unix.pipe () in
      Unix.set_close_on_exec r;
      Unix.set_close_on_exec w;
      let rfd = Obj.magic r and wfd = Obj.magic w in
      H.make_files_inheritable [ rfd ];
      let cleared = H.fcntl_getfd rfd land H.fd_cloexec = 0 in
      let untouched = H.fcntl_getfd wfd land H.fd_cloexec <> 0 in
      Unix.close r;
      Unix.close w;
      cleared && untouched ) ]

let checks = daemon_checks @ dns_checks @ wslg_checks @ exec_util_checks
let pinned_count = List.length checks
