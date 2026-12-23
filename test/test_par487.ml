(* par487: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (read as text only: cli-rs dialogs/{worktrees,open,
   palette,model,free_models,settings,experiments,export,
   update,pair,debug,error_details,mcp,skill,stash,rename,
   usage,usage_model,highlights,agent,variant,theme_list,
   status,session_list,working_directory,worktree_name}.rs,
   dialogs/integration/{mod,form}.rs,
   dialogs/automations/format.rs, ui/path.rs, util/path.rs
   Flavor::of/relative).

   Gap fixed: the worktrees/open dialogs' path reads in
   Worktree.contains / Worktree.abbreviate_home compared raw
   strings bytewise (abbreviate) or through normalize_path
   (contains). dialogs/worktrees.rs contains() is
   Flavor::NATIVE relative (Windows compares segments without
   case: its own test has C:\a\b holding c:\A\b/c, and C:\
   holding C:\a; Posix splits on / only), and ui/path.rs
   abbreviate_home is Flavor::of(home).relative (drive/UNC
   home reads Windows on any host, an empty home abbreviates
   nothing, the tail keeps the path's casing with /
   separators). A case-variant Windows path, or a home with a
   trailing separator, fell outside its own root/home here,
   an empty home abbreviated every path, and a Posix
   backslash in a name read as a separator, while
   Tui_util.abbreviate_home already read the case/separator
   shapes right. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par487: " ^ name)

(* --- dialogs/worktrees.rs contains() / contains_in --- *)

let () =
  check "contains equal" (Worktree.contains ~root:"/a/b" ~directory:"/a/b");
  check "contains child"
    (Worktree.contains ~root:"/a/b" ~directory:"/a/b/c/d");
  check "contains sibling prefix is not a child"
    (not (Worktree.contains ~root:"/a/b" ~directory:"/a/bc"));
  check "contains parent is not a child"
    (not (Worktree.contains ~root:"/a/b" ~directory:"/a"));
  check "contains root holds everything"
    (Worktree.contains ~root:"/" ~directory:"/a");
  (* contains is Flavor::NATIVE: the Windows shapes below hold
     only on a Windows host, Posix reads them as one segment *)
  check "contains follows the native flavor"
    (Worktree.contains ~root:"C:\\a\\b" ~directory:"c:\\A\\b/c"
     = Platform.is_windows);
  (* the Rust test's Windows cases, through contains_in *)
  let w root directory =
    Worktree.contains_in ~windows:true ~root ~directory
  in
  check "contains windows case and separator variants"
    (w "C:\\a\\b" "c:\\A\\b/c");
  check "contains windows sibling prefix"
    (not (w "C:\\a\\b" "C:\\a\\bc"));
  check "contains windows other drive" (not (w "C:\\a" "D:\\a\\b"));
  check "contains windows drive root" (w "C:\\" "C:\\a");
  (* relative() of a case-variant equal path is "", so contains
     stays false unless the strings are identical *)
  check "contains windows equal modulo case is not containment"
    (not (w "C:\\a\\b" "c:\\A\\B"));
  check "contains windows unc share is the root"
    (w "\\\\srv\\share\\a" "//SRV/Share/a/b"
     && not (w "\\\\srv\\share\\a" "\\\\srv\\other\\a\\b"));
  check "contains trailing separator root still holds child"
    (Worktree.contains ~root:"/a/b/" ~directory:"/a/b/c");
  check "contains posix stays case sensitive"
    (not
       (Worktree.contains_in ~windows:false ~root:"/a/B"
          ~directory:"/a/b/c"));
  check "contains posix backslash is not a separator"
    (not
       (Worktree.contains_in ~windows:false ~root:"/a\\b"
          ~directory:"/a/b/c"));
  (* relative() across roots gives the target: an absolute
     target reads outside, an empty one resolves to "." and
     does not *)
  check "contains relative root does not hold absolute directory"
    (not (Worktree.contains ~root:"a/b" ~directory:"/a/b/c"));
  check "contains root holds the empty directory"
    (Worktree.contains ~root:"/" ~directory:"");
  check "contains empty root holds nothing else"
    (not (Worktree.contains ~root:"" ~directory:"a"))

(* --- ui/path.rs abbreviate_home --- *)

let () =
  check "abbreviate empty home abbreviates nothing"
    (Worktree.abbreviate_home ~home:"" "/home/u/proj" = "/home/u/proj"
    && Worktree.abbreviate_home ~home:"" "" = "");
  check "abbreviate home itself"
    (Worktree.abbreviate_home ~home:"/home/u" "/home/u" = "~"
    && Worktree.abbreviate_home ~home:"/home/u" "/home/u/" = "~"
    && Worktree.abbreviate_home ~home:"/home/u/" "/home/u" = "~");
  check "abbreviate child"
    (Worktree.abbreviate_home ~home:"/home/u" "/home/u/proj"
     = "~/proj");
  check "abbreviate trailing separator home keeps child"
    (Worktree.abbreviate_home ~home:"/home/u/" "/home/u/proj"
     = "~/proj");
  check "abbreviate sibling prefix stays whole"
    (Worktree.abbreviate_home ~home:"/home/u" "/home/u2/proj"
     = "/home/u2/proj");
  check "abbreviate root home"
    (Worktree.abbreviate_home ~home:"/" "/a/b" = "~/a/b"
    && Worktree.abbreviate_home ~home:"/" "/" = "~");
  (* relative(home, "") resolves the empty target to ".",
     which outside() does not reject, so it abbreviates *)
  check "abbreviate empty path reads as dot"
    (Worktree.abbreviate_home ~home:"/home/u" "" = "~/."
    && Worktree.abbreviate_home ~home:"/" "" = "~/.");
  check "abbreviate posix backslash stays in the tail"
    (Worktree.abbreviate_home ~home:"/home/u" "/home/u/a\\b"
     = "~/a\\b");
  check "abbreviate windows case variants keep tail casing"
    (Worktree.abbreviate_home ~home:"C:\\Users\\Me"
       "c:\\users\\me\\Proj\\Sub"
     = "~/Proj/Sub");
  check "abbreviate windows home itself modulo case"
    (Worktree.abbreviate_home ~home:"C:\\Users\\Me" "c:\\users\\me"
     = "~");
  check "abbreviate windows other drive stays whole"
    (Worktree.abbreviate_home ~home:"C:\\Users\\Me"
       "D:\\Users\\Me\\proj"
     = "D:\\Users\\Me\\proj");
  check "abbreviate unc home reads windows"
    (Worktree.abbreviate_home ~home:"\\\\server\\share\\me"
       "\\\\SERVER\\share\\me\\Proj"
     = "~/Proj");
  check "abbreviate posix stays case sensitive"
    (Worktree.abbreviate_home ~home:"/home/U" "/home/u/proj"
     = "/home/u/proj")
