(* Completeness round 33 (2026-12-25), protocol line: cfg-arm
   census + registry.  Method in codex_cfg_arm_surface.ml,
   which homes the arm semantics.  Every non-test #[cfg] attr
   (82) and cfg! macro (28) in the owned crates is registered
   below with crate/file/line/condition; the classification
   function assigns each to its semantic home.  Platform attrs
   are 77 (76 production + 1 test-module gate), not(test) 5.
   ococ overlap registered only; nothing reused. *)

module Surface = Codex_cfg_arm_surface

type cfg_entry = string * string * int * string

let cfg_attrs : cfg_entry list =
  [
    ("app-server-protocol", "app-server-protocol/src/lib.rs", 59, "not(test)");
    ("app-server-protocol", "app-server-protocol/src/lib.rs", 61, "not(test)");
    ("protocol", "protocol/src/error.rs", 57, "target_os = \"linux\"");
    ("protocol", "protocol/src/error.rs", 62, "target_os = \"linux\"");
    ("protocol", "protocol/src/permissions.rs", 49, "target_os = \"macos\"");
    ("protocol", "protocol/src/permissions.rs", 1803, "target_os = \"linux\"");
    ("protocol", "protocol/src/permissions/local_aliases.rs", 12, "target_os = \"macos\"");
    ("protocol", "protocol/src/permissions/local_aliases.rs", 19, "target_os = \"macos\"");
    ("protocol", "protocol/src/permissions/local_aliases.rs", 22, "target_os = \"macos\"");
    ("protocol", "protocol/src/permissions/local_aliases.rs", 24, "target_os = \"macos\"");
    ("protocol", "protocol/src/permissions/local_aliases.rs", 27, "target_os = \"macos\"");
    ("protocol", "protocol/src/permissions/local_aliases.rs", 119, "target_os = \"macos\"");
    ("protocol", "protocol/src/permissions/local_aliases.rs", 176, "target_os = \"macos\"");
    ("protocol", "protocol/src/permissions/local_aliases.rs", 214, "target_os = \"macos\"");
    ("protocol", "protocol/src/permissions/path_access.rs", 151, "target_os = \"linux\"");
    ("protocol", "protocol/src/permissions/protected_targets.rs", 7, "target_os = \"macos\"");
    ("protocol", "protocol/src/permissions/protected_targets.rs", 151, "target_os = \"macos\"");
    ("protocol", "protocol/src/permissions/protected_targets.rs", 158, "target_os = \"macos\"");
    ("protocol", "protocol/src/permissions/protected_targets.rs", 165, "target_os = \"macos\"");
    ("protocol", "protocol/src/permissions/protected_targets.rs", 187, "target_os = \"macos\"");
    ("protocol", "protocol/src/permissions/protected_targets.rs", 325, "target_os = \"macos\"");
    ("protocol", "protocol/src/permissions/protected_targets.rs", 369, "target_os = \"linux\"");
    ("protocol", "protocol/src/shell_environment.rs", 38, "windows");
    ("protocol", "protocol/src/shell_environment.rs", 40, "not(windows)");
    ("protocol", "protocol/src/shell_environment.rs", 126, "not(target_os = \"windows\")");
    ("protocol", "protocol/src/shell_environment.rs", 128, "target_os = \"windows\"");
    ("protocol", "protocol/src/shell_environment.rs", 162, "windows");
    ("protocol", "protocol/src/shell_environment.rs", 184, "not(target_os = \"windows\")");
    ("protocol", "protocol/src/shell_environment.rs", 190, "target_os = \"windows\"");
    ("protocol", "protocol/src/shell_environment.rs", 308, "all(test, not(target_os = \"windows\"))");
    ("rollout", "rollout/src/compression.rs", 10, "unix");
    ("rollout", "rollout/src/compression.rs", 159, "unix");
    ("rollout", "rollout/src/compression.rs", 357, "unix");
    ("rollout", "rollout/src/compression.rs", 990, "unix");
    ("rollout", "rollout/src/compression.rs", 1010, "unix");
    ("rollout", "rollout/src/compression.rs", 1028, "unix");
    ("rollout", "rollout/src/compression/access_metadata.rs", 10, "target_os = \"macos\"");
    ("rollout", "rollout/src/compression/access_metadata.rs", 12, "unix");
    ("rollout", "rollout/src/compression/access_metadata.rs", 16, "target_os = \"macos\"");
    ("rollout", "rollout/src/compression/access_metadata.rs", 33, "unix");
    ("rollout", "rollout/src/compression/access_metadata.rs", 46, "target_os = \"macos\"");
    ("rollout", "rollout/src/metadata.rs", 33, "not(test)");
    ("rollout", "rollout/src/recorder.rs", 1062, "unix");
    ("rollout", "rollout/src/recorder.rs", 1888, "unix");
    ("rollout", "rollout/src/recorder.rs", 1949, "unix");
    ("rollout", "rollout/src/recorder.rs", 1980, "unix");
    ("rollout", "rollout/src/recorder.rs", 2027, "unix");
    ("rollout", "rollout/src/recorder.rs", 2097, "unix");
    ("rollout", "rollout/src/search.rs", 230, "unix");
    ("rollout", "rollout/src/search.rs", 236, "not(unix)");
    ("rollout", "rollout/src/state_db.rs", 33, "not(test)");
    ("rollout", "rollout/src/state_db.rs", 37, "not(test)");
    ("state", "state/src/nfs_migration.rs", 142, "unix");
    ("state", "state/src/nfs_migration.rs", 264, "unix");
    ("state", "state/src/nfs_migration/replacement.rs", 64, "unix");
    ("state", "state/src/nfs_migration/replacement.rs", 194, "unix");
    ("state", "state/src/nfs_migration/replacement.rs", 201, "not(unix)");
    ("state", "state/src/sqlite/nfs.rs", 53, "target_os = \"macos\"");
    ("state", "state/src/sqlite/private.rs", 8, "windows");
    ("state", "state/src/sqlite/private.rs", 13, "unix");
    ("state", "state/src/sqlite/private.rs", 15, "unix");
    ("state", "state/src/sqlite/private.rs", 30, "windows");
    ("state", "state/src/sqlite/private.rs", 39, "windows");
    ("state", "state/src/sqlite/private.rs", 47, "windows");
    ("state", "state/src/sqlite/private.rs", 51, "unix");
    ("state", "state/src/sqlite/private.rs", 63, "target_os = \"macos\"");
    ("state", "state/src/sqlite/private.rs", 69, "windows");
    ("state", "state/src/sqlite/private.rs", 74, "not(windows)");
    ("state", "state/src/sqlite/private.rs", 97, "unix");
    ("state", "state/src/sqlite/private.rs", 101, "target_os = \"macos\"");
    ("state", "state/src/sqlite/private.rs", 103, "windows");
    ("state", "state/src/sqlite/private.rs", 114, "windows");
    ("state", "state/src/sqlite/private.rs", 160, "target_os = \"macos\"");
    ("state", "state/src/sqlite/private.rs", 168, "target_os = \"macos\"");
    ("utils/absolute-path", "utils/absolute-path/src/absolutize.rs", 47, "not(windows)");
    ("utils/absolute-path", "utils/absolute-path/src/absolutize.rs", 56, "windows");
    ("utils/path-uri", "utils/path-uri/src/lib.rs", 219, "unix");
    ("utils/path-uri", "utils/path-uri/src/lib.rs", 224, "windows");
    ("utils/path-uri", "utils/path-uri/src/lib.rs", 690, "unix");
    ("utils/path-uri", "utils/path-uri/src/lib.rs", 697, "windows");
    ("utils/path-uri", "utils/path-uri/src/lib.rs", 1141, "windows");
    ("utils/path-uri", "utils/path-uri/src/lib.rs", 1147, "unix");
  ]

let cfg_macros : cfg_entry list =
  [
    ("protocol", "protocol/src/permission_profile_intersection.rs", 24, "any(target_os = \"linux\", target_os = \"macos\")");
    ("protocol", "protocol/src/permission_profile_intersection.rs", 180, "unix");
    ("protocol", "protocol/src/permission_profile_intersection.rs", 259, "target_os = \"linux\"");
    ("protocol", "protocol/src/permission_profile_intersection.rs", 358, "target_os = \"linux\"");
    ("protocol", "protocol/src/permission_profile_intersection.rs", 420, "target_os = \"macos\"");
    ("protocol", "protocol/src/permission_profile_intersection.rs", 479, "target_os = \"macos\"");
    ("protocol", "protocol/src/permission_profile_intersection.rs", 548, "unix");
    ("protocol", "protocol/src/permissions.rs", 678, "any(target_os = \"linux\", target_os = \"macos\")");
    ("protocol", "protocol/src/permissions.rs", 757, "unix");
    ("protocol", "protocol/src/permissions.rs", 1656, "unix");
    ("protocol", "protocol/src/permissions.rs", 1829, "target_os = \"linux\"");
    ("protocol", "protocol/src/permissions.rs", 1831, "target_os = \"macos\"");
    ("protocol", "protocol/src/permissions.rs", 1931, "any(target_os = \"linux\", target_os = \"macos\")");
    ("protocol", "protocol/src/permissions.rs", 2063, "any(target_os = \"linux\", target_os = \"macos\")");
    ("protocol", "protocol/src/permissions.rs", 2085, "target_os = \"macos\"");
    ("protocol", "protocol/src/permissions.rs", 2413, "unix");
    ("protocol", "protocol/src/permissions.rs", 2731, "unix");
    ("protocol", "protocol/src/permissions/local_aliases.rs", 74, "target_os = \"macos\"");
    ("protocol", "protocol/src/permissions/local_aliases.rs", 158, "target_os = \"macos\"");
    ("protocol", "protocol/src/protocol.rs", 1464, "unix");
    ("protocol", "protocol/src/shell_environment.rs", 93, "target_os = \"windows\"");
    ("state", "state/src/nfs_migration.rs", 115, "unix");
    ("utils/absolute-path", "utils/absolute-path/src/lib.rs", 37, "windows");
    ("utils/absolute-path", "utils/absolute-path/src/lib.rs", 153, "windows");
    ("utils/absolute-path", "utils/absolute-path/src/lib.rs", 264, "windows");
    ("utils/path-uri", "utils/path-uri/src/platform.rs", 28, "target_os = \"linux\"");
    ("utils/path-uri", "utils/path-uri/src/platform.rs", 30, "target_os = \"macos\"");
    ("utils/path-uri", "utils/path-uri/src/platform.rs", 32, "target_os = \"windows\"");
  ]

let is_platform_cond cond =
  let contains needle =
    let n = String.length cond and m = String.length needle in
    let rec go i =
      i + m <= n && (String.sub cond i m = needle || go (i + 1))
    in
    go 0
  in
  contains "unix" || contains "windows" || contains "target_os"

(* Semantic home per arm, by owning file. *)
let arm_home (_, file, _, cond) =
  if cond = "not(test)" then "not_test_arm"
  else if file = "protocol/src/shell_environment.rs" then "shell_environment"
  else if file = "protocol/src/error.rs" then "seccomp_variants"
  else if file = "protocol/src/permissions.rs" then "permissions_decisions"
  else if file = "protocol/src/permissions/local_aliases.rs" then
    "macos_local_aliases"
  else if file = "protocol/src/permissions/protected_targets.rs" then
    "protected_targets"
  else if file = "protocol/src/permissions/path_access.rs" then
    "linux_allows_reopening"
  else if file = "protocol/src/permission_profile_intersection.rs" then
    "intersection_decisions"
  else if file = "protocol/src/protocol.rs" then "slash_tmp_root"
  else if file = "rollout/src/compression.rs" then "compression_file_state"
  else if file = "rollout/src/compression/access_metadata.rs" then
    "access_metadata_copy"
  else if file = "rollout/src/recorder.rs" then "directories_to_sync"
  else if file = "rollout/src/search.rs" then "path_from_rg_bytes"
  else if file = "state/src/sqlite/private.rs" then "private_db"
  else if file = "state/src/sqlite/nfs.rs" then "nfs_macos_access_check"
  else if file = "state/src/nfs_migration.rs" then "nfs_migration"
  else if file = "state/src/nfs_migration/replacement.rs" then
    "nfs_replacement"
  else if file = "utils/path-uri/src/lib.rs" then "opaque_path_bytes"
  else if file = "utils/path-uri/src/platform.rs" then "platform_identity"
  else if file = "utils/absolute-path/src/absolutize.rs" then "path_with_base"
  else if file = "utils/absolute-path/src/lib.rs" then "home_expansion"
  else "unclassified"

let count_where pred entries = List.length (List.filter pred entries)

let checks =
  [
    ( "cfg registry totals",
      List.length cfg_attrs = 82
      && List.length cfg_macros = 28
      && count_where (fun (_, _, _, cond) -> is_platform_cond cond) cfg_attrs
         = 77
      && count_where (fun (_, _, _, cond) -> cond = "not(test)") cfg_attrs
         = 5 );
    ( "platform cond distribution",
      count_where (fun (_, _, _, cond) -> cond = "unix") cfg_attrs = 26
      && count_where
           (fun (_, _, _, cond) -> cond = "target_os = \"macos\"")
           cfg_attrs
         = 23
      && count_where (fun (_, _, _, cond) -> cond = "windows") cfg_attrs = 13
      && count_where
           (fun (_, _, _, cond) -> cond = "target_os = \"linux\"")
           cfg_attrs
         = 5
      && count_where (fun (_, _, _, cond) -> cond = "not(windows)") cfg_attrs
         = 3
      && count_where (fun (_, _, _, cond) -> cond = "not(unix)") cfg_attrs
         = 2 );
    ( "platform attrs by crate",
      count_where
        (fun (crate, _, _, cond) -> crate = "protocol" && is_platform_cond cond)
        cfg_attrs
      = 28
      && count_where
           (fun (crate, _, _, cond) -> crate = "state" && is_platform_cond cond)
           cfg_attrs
         = 22
      && count_where
           (fun (crate, _, _, cond) ->
             crate = "rollout" && is_platform_cond cond)
           cfg_attrs
         = 19
      && count_where
           (fun (crate, _, _, cond) ->
             crate = "utils/path-uri" && is_platform_cond cond)
           cfg_attrs
         = 6
      && count_where
           (fun (crate, _, _, cond) ->
             crate = "utils/absolute-path" && is_platform_cond cond)
           cfg_attrs
         = 2 );
    ( "every arm classified",
      List.for_all
        (fun e -> arm_home e <> "unclassified")
        (cfg_attrs @ cfg_macros) );
    ( "every registered cond evaluates on every platform",
      List.for_all
        (fun (_, _, _, cond) ->
          List.for_all
            (fun platform ->
              match Surface.eval_cfg ~test:false platform cond with
              | _ -> true
              | exception Invalid_argument _ -> false)
            [ Surface.Linux; Surface.Macos; Surface.Windows; Surface.Unknown ])
        (cfg_attrs @ cfg_macros) );
    ( "native linux arm selection",
      count_where
        (fun (_, _, _, cond) -> Surface.cfg_platform cond Surface.Linux)
        cfg_attrs
      = 41
      && count_where
           (fun (_, _, _, cond) -> Surface.cfg_platform cond Surface.Windows)
           cfg_attrs
         = 22
      && count_where
           (fun (_, _, _, cond) -> Surface.cfg_platform cond Surface.Macos)
           cfg_attrs
         = 59 );
  ]

let check_count = List.length checks
