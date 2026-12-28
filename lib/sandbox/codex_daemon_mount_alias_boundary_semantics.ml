(* Daemon mount-alias boundary semantics, completeness
   deepening round 72 (sandbox line).

   Upstream: linux-sandbox/src/daemon_mounts.rs at 52baeae --
   mount_path octal-escape decoding, check_mounts mountinfo
   parsing, mount-id selection (duplicate / device / btrfs
   verification), covered/hidden branch walk, no-id location
   agreement, ancestor-alias masking vs direct directory/socket
   alias and nested-mount rejection, masked_root (WSLG) filter,
   MountInputs::read fdinfo mnt_id -> statx MNT_ID fallback, and
   has_single_mount_path.  Earlier rounds transcribed the walk
   (round 6), split it into Codex_daemon_mount_alias for the
   bwrap planner (differential fix round 3) and re-embodied the
   inspect/cache layer (round 13); this round re-embodies the
   boundary algebra under upstream names, cross-checking the
   production walk (Codex_daemon_mount_alias, re-exported by
   Codex_linux_helper_mounts) against the round-13 decision
   copy (Codex_daemon_remote_spawn) on shared scenarios.  No
   socket directory is prepared and no mount is made;
   platform_verified = false.

   52 bodies: mount_path decode 8 (space escape, tab/newline/
   backslash escapes, invalid escape, truncated escape,
   relative rejected, empty/space-led rejected, root spellings
   kept, dot components kept literal), parse/selection 8
   (short line, dash last, destination escape wording,
   destination relative wording, non-path root on the socket
   device, optional fields before the dash, missing mount id,
   duplicate mount id), alias/mask 12 (ancestor alias, root
   alias, direct directory alias denied, socket alias denied,
   nested mount denied, nested spelling-equal destination,
   double-slash directory spelling, escaped alias destination,
   masked_root filter, masked_root keeps other aliases,
   component-order mask sort, unrelated namespace mount),
   covered/hidden/stacked 8 (private tmp bind masks backing,
   private tmp ambiguous without id, hidden deeper mount,
   stacked tmp by id, covered open mount, exposed alias after
   cover, ancestor overmount, missing parent ends walk),
   btrfs 8 (both device aliases masked, unverified descriptor
   filesystem, inconsistent mount filesystem, no mount id,
   missing mount id, duplicate mount id, mount-device
   directory alias denied, stat-device socket alias denied),
   fdinfo/single-path 8 (fdinfo parse, hex skipped for later
   line, underscore/negative rejected, plus/leading zeros
   canonicalized, u64 overflow boundary, junk line skipped
   with CR, statx fallback mask gate, has_single_mount_path
   decisions).

   Production fail-open deviations fixed this round:
   (1) strip_prefix in Codex_daemon_mount_alias sliced by
   string length, so a directory spelled /tmp//codex-daemon-1000
   under destination /tmp stripped to "/codex-daemon-1000" and
   Path::join treated that as an absolute replacement, losing
   the backing root and the ancestor-alias mask; stripping is
   component-wise now.  (2) Nested-mount detection compared
   destination and directory as raw strings, so a destination
   spelled /tmp//codex-daemon-1000 counted as nested under the
   directory it component-equals; equality is component-wise
   (PathBuf ==).  (3) No-id location agreement and the mask
   set deduped/sorted by raw string instead of
   BTreeSet<PathBuf> component equality/order, so
   component-equal locations read as ambiguous and /a-b sorted
   before /a/b.  (4) A destination mount_path failure was
   collapsed into the generic isolation wording; upstream
   decodes the destination before the filesystem-type lookup,
   so the specific escape / not-absolute wording wins.
   (5) The live fdinfo_mount_id used int_of_string, accepting
   hex, underscore and negative spellings Rust u64::from_str
   rejects -- inventing a mount id upstream never selects, and
   failing closed on a negative instead of falling back to
   statx; parsing is strict u64 now, canonical decimal out.

   Upstream allowances kept exactly, never tightened: an
   ancestor alias is maskable (only direct directory/socket
   aliases and nested mounts reject), a missing parent mount
   ends the branch walk without error, other-device non-path
   roots (nsfs mnt:[...]) are not decoded, and the btrfs
   device mismatch is authorized only by the verified mount
   id.  platform_verified = false.  ococ overlap registered
   only: ococ has no mountinfo/alias code to reuse. *)

let platform_verified = false

let deepened_count = 52

module A = Codex_daemon_mount_alias
module H = Codex_linux_helper_mounts
module R = Codex_daemon_remote_spawn

type probe = { probe_name : string; probe_passed : bool }

let probe probe_name probe_passed = { probe_name; probe_passed }

let directory = "/tmp/codex-daemon-1000"

let check ?(dir = directory) ?(device = "0:1")
    ?(filesystem = A.Other_filesystem) ?mount_id ?masked_root mountinfo =
  A.daemon_check_mounts ~directory:dir ~device ~filesystem ~mount_id
    ~mountinfo ~masked_root

let root_mount = "1 0 0:1 / / rw - ext4 disk rw\n"

let is_error = function Error _ -> true | Ok _ -> false

let negative_probes =
  [ (* ---- mount_path decode (8) ---- *)
    probe "space escape decoded"
      (A.mount_path "/host\\040tmp" = Ok "/host tmp"
       && H.mount_path "/host\\040tmp" = Ok "/host tmp");
    probe "tab newline backslash escapes decoded"
      (A.mount_path "/a\\011b\\012c\\134d" = Ok "/a\tb\nc\\d");
    probe "invalid escape rejected"
      (A.mount_path "/run/\\invalid"
       = Error "invalid mountinfo path escape");
    probe "truncated escape rejected"
      (A.mount_path "/a\\04" = Error "invalid mountinfo path escape"
       && A.mount_path "/a\\" = Error "invalid mountinfo path escape");
    probe "relative path rejected"
      (A.mount_path "relative/ns"
       = Error "mountinfo path is not absolute");
    probe "empty and space-led rejected"
      (A.mount_path "" = Error "mountinfo path is not absolute"
       && A.mount_path "\\040/x"
          = Error "mountinfo path is not absolute");
    probe "root spellings kept"
      (A.mount_path "/" = Ok "/" && A.mount_path "//" = Ok "//");
    probe "dot components kept literal"
      (A.mount_path "/a/./b/../c" = Ok "/a/./b/../c");
    (* ---- parse / selection (8) ---- *)
    probe "short line invalid"
      (check "1 0 0:1 /\n" = Error A.daemon_mounts_invalid);
    probe "dash last invalid"
      (check "1 0 0:1 / / rw -\n" = Error A.daemon_mounts_invalid);
    probe "destination escape wording wins"
      (check
         (root_mount
          ^ "2 1 0:2 mnt:[1234] /run/\\invalid rw - nsfs nsfs rw\n")
       = Error "invalid mountinfo path escape");
    probe "destination relative wording wins"
      (check
         (root_mount
          ^ "2 1 0:2 mnt:[1234] relative/ns rw - nsfs nsfs rw\n")
       = Error "mountinfo path is not absolute");
    probe "non-path root on socket device rejected"
      (check
         (root_mount
          ^ "2 1 0:1 mnt:[1234] /run/example.mnt rw - nsfs nsfs rw\n")
       = Error "mountinfo path is not absolute");
    probe "optional fields before dash"
      (check "1 0 0:1 / / rw shared:1 master:2 - ext4 disk rw\n"
       = Ok [ directory ]);
    probe "missing mount id invalid"
      (check ~mount_id:"missing" root_mount
       = Error A.daemon_mounts_invalid);
    probe "duplicate mount id invalid"
      (check ~mount_id:"1" (root_mount ^ root_mount)
       = Error A.daemon_mounts_invalid);
    (* ---- alias / mask (12) ---- *)
    probe "ancestor alias masked"
      (check
         (root_mount ^ "2 1 0:1 /tmp /host-tmp rw - ext4 disk rw\n")
       = Ok [ "/host-tmp/codex-daemon-1000"; directory ]);
    probe "root alias masked"
      (check (root_mount ^ "2 1 0:1 / /host rw - ext4 disk rw\n")
       = Ok [ "/host/tmp/codex-daemon-1000"; directory ]);
    probe "direct directory alias denied"
      (match
         check
           (root_mount
            ^ "2 1 0:1 /tmp/codex-daemon-1000 /alias rw - ext4 disk rw\n")
       with
       | Error msg ->
           msg
           = "app-server socket directory has an unsupported host mount \
              at /alias; remove the bind-mount alias or nested mount \
              before starting the sandbox"
       | Ok _ -> false);
    probe "socket alias denied"
      (is_error
         (check
            (root_mount
             ^ "2 1 0:1 /tmp/codex-daemon-1000/rpc.sock /alias.sock rw \
                - ext4 disk rw\n")));
    probe "nested mount denied"
      (is_error
         (check
            (root_mount
             ^ "2 1 0:1 /other /tmp/codex-daemon-1000/nested rw - ext4 \
                disk rw\n")));
    probe "nested spelling-equal destination allowed"
      (check ~mount_id:"2"
         (root_mount
          ^ "2 1 0:1 /other /tmp//codex-daemon-1000 rw - ext4 disk rw\n")
       = Ok [ "/other"; directory ]);
    probe "double-slash directory spelling keeps backing root"
      (check ~dir:"/tmp//codex-daemon-1000" ~mount_id:"1"
         (root_mount ^ "2 1 0:1 /tmp /host-tmp rw - ext4 disk rw\n")
       = Ok [ "/host-tmp/codex-daemon-1000"; "/tmp//codex-daemon-1000" ]);
    probe "escaped alias destination masked"
      (check
         (root_mount ^ "2 1 0:1 /tmp /host\\040tmp rw - ext4 disk rw\n")
       = Ok [ "/host tmp/codex-daemon-1000"; directory ]);
    probe "masked root filter"
      (let mounts =
         root_mount ^ "2 1 0:1 / /mnt/wslg/distro rw - ext4 disk rw\n"
       in
       check mounts
       = Ok [ "/mnt/wslg/distro/tmp/codex-daemon-1000"; directory ]
       && check ~masked_root:"/mnt/wslg/distro" mounts = Ok [ directory ]);
    probe "masked root keeps other aliases"
      (check ~masked_root:"/mnt/wslg/distro"
         (root_mount
          ^ "2 1 0:1 / /mnt/wslg/distro rw - ext4 disk rw\n"
          ^ "3 1 0:1 /tmp /host-tmp rw - ext4 disk rw\n")
       = Ok [ "/host-tmp/codex-daemon-1000"; directory ]);
    probe "component-order mask sort"
      (check
         (root_mount
          ^ "2 1 0:1 /tmp /a-b rw - ext4 disk rw\n"
          ^ "3 1 0:1 /tmp /a rw - ext4 disk rw\n")
       = Ok
           [ "/a/codex-daemon-1000"; "/a-b/codex-daemon-1000"; directory ]);
    probe "unrelated namespace mount ignored"
      (check
         (root_mount
          ^ "2 1 0:2 mnt:[4026532835] /run/snapd/ns/example.mnt rw - \
             nsfs nsfs rw\n")
       = Ok [ directory ]);
    (* ---- covered / hidden / stacked (8) ---- *)
    probe "private tmp bind masks backing"
      (check ~mount_id:"2"
         (root_mount ^ "2 1 0:1 /backing/tmp /tmp rw - ext4 disk rw\n")
       = Ok [ "/backing/tmp/codex-daemon-1000"; directory ]);
    probe "private tmp ambiguous without id"
      (is_error
         (check
            ("1 0 0:1 / /tmp rw - ext4 disk rw\n"
             ^ "2 1 0:1 /systemd-private-service/tmp /tmp rw - ext4 disk \
                rw\n")));
    probe "hidden deeper mount does not override backing"
      (check ~mount_id:"2"
         (root_mount
          ^ "2 1 0:1 /backing/tmp /tmp rw - ext4 disk rw\n"
          ^ "3 1 0:1 /tmp/codex-daemon-1000 /tmp/codex-daemon-1000 rw \
             - ext4 disk rw\n")
       = Ok [ "/backing/tmp/codex-daemon-1000"; directory ]);
    probe "stacked tmp resolved by id only"
      (let mounts =
         "1 0 0:1 / / rw - ext4 disk rw\n"
         ^ "2 1 0:2 / /tmp rw - tmpfs tmpfs rw\n"
         ^ "3 2 0:2 /other /tmp rw - tmpfs tmpfs rw\n"
       in
       check ~device:"0:2" ~mount_id:"3" mounts = Ok [ directory ]
       && is_error (check ~device:"0:2" mounts));
    probe "covered open mount rejected"
      (let mounts =
         root_mount
         ^ "2 1 0:1 /tmp/private-old/tmp /tmp rw - ext4 disk rw\n"
         ^ "3 2 0:1 /tmp/private-new/tmp /tmp rw - ext4 disk rw\n"
       in
       is_error (check ~mount_id:"2" mounts)
       && check ~mount_id:"3" mounts
          = Ok [ directory ]);
    probe "exposed alias after cover rejected"
      (let mounts =
         root_mount
         ^ "2 1 0:1 /tmp/private-old/tmp /tmp rw - ext4 disk rw\n"
         ^ "3 2 0:1 /tmp/private-new/tmp /tmp rw - ext4 disk rw\n"
         ^ "4 1 0:1 /tmp/private-new/tmp/codex-daemon-1000 /outside rw \
            - ext4 disk rw\n"
       in
       is_error (check ~mount_id:"2" mounts)
       && is_error (check ~mount_id:"3" mounts)
       && is_error (check mounts));
    probe "ancestor overmount covers selected branch"
      (let mounts =
         root_mount
         ^ "2 1 0:2 / /tmp rw - tmpfs tmpfs rw\n"
         ^ "3 2 0:3 / /tmp/private rw - tmpfs tmpfs rw\n"
       in
       let covered =
         mounts ^ "4 2 0:2 /other /tmp rw - tmpfs tmpfs rw\n"
       in
       check ~dir:"/tmp/private/codex-daemon-1000" ~device:"0:3"
         ~mount_id:"3" mounts
       = Ok [ "/tmp/private/codex-daemon-1000" ]
       && is_error
            (check ~dir:"/tmp/private/codex-daemon-1000" ~device:"0:3"
               ~mount_id:"3" covered)
       && check ~dir:"/tmp/private/codex-daemon-1000" ~device:"0:2"
            ~mount_id:"4" covered
          = Ok [ "/tmp/private/codex-daemon-1000" ]);
    probe "missing parent ends walk"
      (check ~mount_id:"2"
         (root_mount
          ^ "2 99 0:1 /backing/tmp /tmp rw - ext4 disk rw\n")
       = Ok [ "/backing/tmp/codex-daemon-1000"; directory ]);
    (* ---- btrfs (8) ---- *)
    probe "btrfs both device aliases masked"
      (check ~device:"0:2" ~filesystem:A.Btrfs ~mount_id:"2"
         ("1 0 0:1 / / rw - btrfs disk rw\n"
          ^ "2 1 0:1 /var/lib/system-tmp /tmp rw shared:1 - btrfs disk \
             rw\n"
          ^ "3 1 0:1 /var/lib/system-tmp /mount-device-alias rw - btrfs \
             disk rw\n"
          ^ "4 1 0:2 /var/lib/system-tmp /stat-device-alias rw - btrfs \
             disk rw\n"
          ^ "5 1 0:3 mnt:[1234] /run/example.mnt rw - nsfs nsfs rw\n")
       = Ok
           [ "/mount-device-alias/codex-daemon-1000";
             "/stat-device-alias/codex-daemon-1000";
             "/tmp/codex-daemon-1000";
             "/var/lib/system-tmp/codex-daemon-1000" ]);
    probe "btrfs unverified descriptor filesystem"
      (check ~device:"0:2" ~mount_id:"1"
         "1 0 0:1 / / rw - btrfs disk rw\n"
       = Error A.daemon_mounts_invalid);
    probe "btrfs inconsistent mount filesystem"
      (check ~device:"0:2" ~filesystem:A.Btrfs ~mount_id:"1"
         "1 0 0:1 / / rw - ext4 disk rw\n"
       = Error A.daemon_mounts_invalid);
    probe "btrfs mismatch without mount id"
      (is_error
         (check ~device:"0:2" ~filesystem:A.Btrfs
            "1 0 0:1 / / rw - btrfs disk rw\n"));
    probe "btrfs missing mount id"
      (check ~device:"0:2" ~filesystem:A.Btrfs ~mount_id:"missing"
         "1 0 0:1 / / rw - btrfs disk rw\n"
       = Error A.daemon_mounts_invalid);
    probe "btrfs duplicate mount id"
      (check ~device:"0:2" ~filesystem:A.Btrfs ~mount_id:"1"
         ("1 0 0:1 /@ / rw - btrfs disk rw\n"
          ^ "1 0 0:1 /@ / rw - btrfs disk rw\n")
       = Error A.daemon_mounts_invalid);
    probe "btrfs mount-device directory alias denied"
      (is_error
         (check ~device:"0:2" ~filesystem:A.Btrfs ~mount_id:"1"
            ("1 0 0:1 /@ / rw - btrfs disk rw\n"
             ^ "2 1 0:1 /@/tmp/codex-daemon-1000 /alias rw - btrfs disk \
                rw\n")));
    probe "btrfs stat-device socket alias denied"
      (is_error
         (check ~device:"0:2" ~filesystem:A.Btrfs ~mount_id:"1"
            ("1 0 0:1 /@ / rw - btrfs disk rw\n"
             ^ "2 1 0:2 /@/tmp/codex-daemon-1000/rpc.sock /alias.sock rw \
                - btrfs disk rw\n")));
    (* ---- fdinfo / single-path (8) ---- *)
    probe "fdinfo mnt id parsed"
      (A.fdinfo_mount_id_of_text "pos:\t0\nmnt_id:\t42\n" = Some "42"
       && R.fdinfo_mount_id_of_text "pos:\t0\nmnt_id:\t42\n" = Some 42L);
    probe "fdinfo hex skipped for later line"
      (A.fdinfo_mount_id_of_text "mnt_id: 0x10\nmnt_id: 7\n" = Some "7");
    probe "fdinfo underscore and negative rejected"
      (A.fdinfo_mount_id_of_text "mnt_id: 1_000\nmnt_id: -1\n" = None);
    probe "fdinfo plus and leading zeros canonicalized"
      (A.fdinfo_mount_id_of_text "mnt_id: +0042\n" = Some "42");
    probe "fdinfo u64 overflow boundary"
      (A.fdinfo_mount_id_of_text "mnt_id: 18446744073709551615\n"
       = Some "18446744073709551615"
       && A.fdinfo_mount_id_of_text "mnt_id: 18446744073709551616\n"
          = None);
    probe "fdinfo junk line skipped with cr"
      (A.fdinfo_mount_id_of_text "mnt_id: junk\r\nmnt_id: 9\r\n"
       = Some "9");
    probe "statx fallback mask gate"
      (R.mount_id_of_sources
         { R.mis_fdinfo = None; mis_statx = Some (0x1000, 5L) }
       = Some "5"
       && R.mount_id_of_sources
            { R.mis_fdinfo = None; mis_statx = Some (0, 5L) }
          = None
       && R.mount_id_of_sources
            { R.mis_fdinfo = Some "mnt_id: 3\n";
              mis_statx = Some (0x1000, 5L) }
          = Some "3");
    probe "has single mount path decisions"
      (let inputs mount_id mountinfo : R.mount_inputs =
         { R.mi_path = directory;
           mi_device = "0:1";
           mi_filesystem = H.Other_filesystem;
           mi_mount_id = mount_id;
           mi_mountinfo = mountinfo;
           mi_masked_root = None }
       in
       R.has_single_mount_path_decision
         ~inputs:(inputs (Some "1") root_mount)
       = Ok true
       && R.has_single_mount_path_decision
            ~inputs:
              (inputs (Some "1")
                 (root_mount
                  ^ "2 1 0:1 /tmp /host-tmp rw - ext4 disk rw\n"))
          = Ok false
       && R.has_single_mount_path_decision
            ~inputs:(inputs None root_mount)
          = Error "cannot identify file mount") ]

let negative_probes_pass =
  List.length negative_probes = deepened_count
  && List.for_all (fun p -> p.probe_passed) negative_probes
