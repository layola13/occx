(* Browser egress policy: a 1:1 semantic port of opencode v2.6.6
   packages/plugin-browser/src/egress-policy.ts.

   One policy belongs to one desktop attachment (created only when the
   stream tunnel experiment is enabled; the legacy tunnel then also
   runs under it). It grants explicit private preview host/ports,
   resolves a tunnel target once on the server, validates EVERY
   resolved address (single uniform class, sticky process-wide class
   pins), and connects only to the verified IPs.

   Approximations, where the original leans on Node:
   - DNS is [Unix.getaddrinfo] (the system resolver, as Node's
     dns.lookup) instead of Node's verbatim lookup; result order and
     duplicates follow the system.
   - Connect tries the verified addresses in order under one shared
     deadline instead of Node's autoSelectFamily happy-eyeballs.
   - The hosts-file cache keys on (dev, ino, mtime, ctime, size) at
     second granularity (Unix.stat has no ns timestamps). *)

type address_class = Public | Loopback | Private | Metadata | Reserved

let address_class_to_string = function
  | Public -> "public"
  | Loopback -> "loopback"
  | Private -> "private"
  | Metadata -> "metadata"
  | Reserved -> "reserved"

(* Hard caps on sticky hostname pins; a full table fails closed on new
   hosts without evicting history. Public and local capacities are
   separate so public-name exhaustion cannot starve local previews. *)
let default_max_public_pins = 65_536
let default_max_local_pins = 4_096

(* Maximum OS hosts file size parsed for automatic loopback alias
   authorization (1 MiB). *)
let max_hosts_file_bytes = 1024 * 1024

type pin_store = {
  public_pins : (string, unit) Hashtbl.t;
  local_pins : (string, address_class) Hashtbl.t;
  max_public_pins : int;
  max_local_pins : int;
  pin_mutex : Mutex.t;
}

let create_pin_store ?(max_public_pins = default_max_public_pins)
    ?(max_local_pins = default_max_local_pins) () =
  {
    public_pins = Hashtbl.create 64;
    local_pins = Hashtbl.create 64;
    max_public_pins;
    max_local_pins;
    pin_mutex = Mutex.create ();
  }

type resolved_address = { address : string; family : int }

type resolver = string -> (resolved_address list, string) result

type decision =
  | Allowed of address_class
  | Denied of { address_class : address_class; reason : string }

(* EgressDeniedError: [denied] distinguishes policy refusals (the mux
   maps them to POLICY_DENIED) from plain connect/resolve failures. *)
type error = { message : string; denied : bool }

let denied message = { message; denied = true }
let plain message = { message; denied = false }

(* Non-HTTP infrastructure and management ports refused on loopback
   and private targets so a loaded page cannot reach local SSH, mail,
   SMB, Docker, or Kubernetes control planes. *)
let blocked_management_ports =
  [ 22; 23; 25; 111; 135; 137; 138; 139; 445; 2375; 2376; 6443; 10250 ]

let metadata_hosts =
  [
    "metadata";
    "metadata.google.internal";
    "metadata.goog";
    "instance-data";
    "instance-data.ec2.internal";
    "metadata.azure.internal";
    "metadata.packet.net";
    "metadata.platformequinix.com";
  ]

let read_allow_private_lan_env ?(getenv = Sys.getenv_opt) () =
  match getenv "OPENCODE_BROWSER_ALLOW_PRIVATE_LAN" with
  | None -> false
  | Some value -> (
      match String.lowercase_ascii (String.trim value) with
      | "1" | "true" | "yes" -> true
      | _ -> false)

(* --- host / IP parsing (egress-policy.ts helpers) --- *)

let normalize_host host =
  let host = String.trim host in
  let host =
    (* replace(/^\[|\]$/g, ""): a leading [ and a trailing ] each go. *)
    let host =
      if String.length host > 0 && host.[0] = '[' then
        String.sub host 1 (String.length host - 1)
      else host
    in
    if String.length host > 0 && host.[String.length host - 1] = ']' then
      String.sub host 0 (String.length host - 1)
    else host
  in
  let length = ref (String.length host) in
  while !length > 0 && host.[!length - 1] = '.' do
    decr length
  done;
  String.lowercase_ascii (String.sub host 0 !length)

let is_metadata_host host =
  let normalized = normalize_host host in
  List.mem normalized metadata_hosts
  || String.ends_with ~suffix:".metadata.google.internal" normalized

let is_reserved_localhost_domain normalized =
  normalized = "localhost"
  || String.ends_with ~suffix:".localhost" normalized

(* Strict dotted-quad (Node isIP === 4): four decimal parts, no
   leading zeros unless the part is exactly "0", each 0..255. *)
let parse_ipv4_strict text =
  match String.split_on_char '.' text with
  | [ a; b; c; d ] ->
      let part text =
        let length = String.length text in
        if length = 0 || length > 3 then None
        else if length > 1 && text.[0] = '0' then None
        else if
          String.for_all (fun c -> c >= '0' && c <= '9') text
        then
          let value = int_of_string text in
          if value <= 255 then Some value else None
        else None
      in
      (match (part a, part b, part c, part d) with
      | Some a, Some b, Some c, Some d ->
          Some ((a lsl 24) lor (b lsl 16) lor (c lsl 8) lor d)
      | _ -> None)
  | _ -> None

(* IPv6 groups (parseIpv6): embedded IPv4 suffix, one "::", hex
   groups. Node isIP === 6 also rejects bad groups; parseInt in the
   original would accept some, but isIP gates every caller. *)
let parse_ipv6 text =
  let hex_group group =
    let length = String.length group in
    if length = 0 || length > 4 then None
    else if
      String.for_all
        (fun c ->
          (c >= '0' && c <= '9')
          || (c >= 'a' && c <= 'f')
          || (c >= 'A' && c <= 'F'))
        group
    then Some (int_of_string ("0x" ^ group))
    else None
  in
  let normalized =
    match String.rindex_opt text ':' with
    | Some index
      when String.contains
             (String.sub text (index + 1) (String.length text - index - 1))
             '.' -> (
        let ipv4_text =
          String.sub text (index + 1) (String.length text - index - 1)
        in
        match parse_ipv4_strict ipv4_text with
        | None -> None
        | Some v4 ->
            Some
              (Printf.sprintf "%s:%x:%x"
                 (String.sub text 0 index)
                 ((v4 lsr 16) land 0xffff)
                 (v4 land 0xffff)))
    | _ -> Some text
  in
  match normalized with
  | None -> None
  | Some normalized -> (
      (* split("::") *)
      let halves =
        let rec find from =
          if from + 1 >= String.length normalized then None
          else if normalized.[from] = ':' && normalized.[from + 1] = ':' then
            Some from
          else find (from + 1)
        in
        match find 0 with
        | None -> [ normalized ]
        | Some index ->
            let left = String.sub normalized 0 index in
            let right =
              String.sub normalized (index + 2)
                (String.length normalized - index - 2)
            in
            if String.contains right ':' && false then [ left; right ]
            else [ left; right ]
      in
      let groups_of text =
        if text = "" then Some []
        else
          let parts = String.split_on_char ':' text in
          let rec loop acc = function
            | [] -> Some (List.rev acc)
            | part :: rest -> (
                match hex_group part with
                | Some value -> loop (value :: acc) rest
                | None -> None)
          in
          loop [] parts
      in
      match halves with
      | [ single ] -> (
          match groups_of single with
          | Some groups when List.length groups = 8 -> Some (Array.of_list groups)
          | _ -> None)
      | [ left; right ] -> (
          (* A second "::" makes the original's split longer than 2. *)
          let rec has_double from =
            from + 1 < String.length right
            && ((right.[from] = ':' && right.[from + 1] = ':')
               || has_double (from + 1))
          in
          if has_double 0 then None
          else
            match (groups_of left, groups_of right) with
            | Some left, Some right
              when List.length left + List.length right <= 7 ->
                let out = Array.make 8 0 in
                List.iteri (fun i value -> out.(i) <- value) left;
                let offset = 8 - List.length right in
                List.iteri (fun i value -> out.(offset + i) <- value) right;
                Some out
            | _ -> None)
      | _ -> None)

let is_ip text =
  if parse_ipv4_strict text <> None then 4
  else if String.contains text ':' && parse_ipv6 text <> None then 6
  else 0

(** Strict direct-loopback check used for positive authorization
    (`.localhost` and OS hosts-file entries): ONLY 127.0.0.0/8, ::1,
    and ::ffff:127.0.0.0/8. *)
let is_direct_loopback_address input =
  let trimmed = String.lowercase_ascii (String.trim input) in
  if trimmed = "" || String.contains trimmed '%' then false
  else
    match is_ip trimmed with
    | 4 -> (
        match parse_ipv4_strict trimmed with
        | Some ip -> ip lsr 24 = 127
        | None -> false)
    | 6 -> (
        match parse_ipv6 trimmed with
        | None -> false
        | Some groups ->
            let hi0 =
              groups.(0) lor groups.(1) lor groups.(2) lor groups.(3)
              lor groups.(4) lor groups.(5) lor groups.(6)
            in
            if hi0 = 0 && groups.(7) = 1 then true
            else if
              groups.(0) = 0 && groups.(1) = 0 && groups.(2) = 0
              && groups.(3) = 0 && groups.(4) = 0 && groups.(5) = 0xffff
            then groups.(6) lsr 8 = 127
            else false)
    | _ -> false

(* WHATWG URL IPv4 canonicalization for nonstandard forms (decimal,
   octal, hex, shorthand): 2130706433, 0x7f000001, 0177.0.0.1, 127.1.
   Returns the canonical dotted quad. *)
let parse_ipv4_whatwg text =
  let number part =
    if part = "" then None
    else
      let radix, digits =
        if
          String.length part >= 2
          && part.[0] = '0'
          && (part.[1] = 'x' || part.[1] = 'X')
        then (16, String.sub part 2 (String.length part - 2))
        else if String.length part >= 2 && part.[0] = '0' then
          (8, String.sub part 1 (String.length part - 1))
        else (10, part)
      in
      if digits = "" then Some 0
      else
        let digit c =
          match c with
          | '0' .. '9' -> Char.code c - Char.code '0'
          | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
          | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
          | _ -> -1
        in
        let rec loop index acc =
          if index >= String.length digits then Some acc
          else
            let value = digit digits.[index] in
            if value < 0 || value >= radix then None
            else
              let acc = (acc * radix) + value in
              if acc > 0xffffffff then None else loop (index + 1) acc
        in
        loop 0 0
  in
  let parts = String.split_on_char '.' text in
  let parts =
    match List.rev parts with
    | "" :: rest when List.length parts > 1 -> List.rev rest
    | _ -> parts
  in
  if parts = [] || List.length parts > 4 then None
  else
    let rec numbers acc = function
      | [] -> Some (List.rev acc)
      | part :: rest -> (
          match number part with
          | Some value -> numbers (value :: acc) rest
          | None -> None)
    in
    match numbers [] parts with
    | None -> None
    | Some numbers ->
        let count = List.length numbers in
        let rec check index = function
          | [] -> true
          | [ last ] ->
              last < 1 lsl (8 * (5 - count))
          | value :: rest -> value <= 255 && check (index + 1) rest
        in
        if not (check 0 numbers) then None
        else
          let ipv4 =
            List.fold_left
              (fun acc (index, value) ->
                if index = count - 1 then acc + value
                else acc + (value lsl (8 * (3 - index))))
              0
              (List.mapi (fun index value -> (index, value)) numbers)
          in
          Some
            (Printf.sprintf "%d.%d.%d.%d"
               ((ipv4 lsr 24) land 0xff)
               ((ipv4 lsr 16) land 0xff)
               ((ipv4 lsr 8) land 0xff)
               (ipv4 land 0xff))

(** Parses IPv4 (including nonstandard forms via WHATWG
    canonicalization) and IPv6 literals (zone IDs stripped). *)
let parse_ip_literal host =
  let normalized = normalize_host host in
  if normalized = "" then None
  else
    let bare =
      match String.index_opt normalized '%' with
      | Some index -> String.sub normalized 0 index
      | None -> normalized
    in
    match is_ip bare with
    | 4 -> Some { address = bare; family = 4 }
    | 6 -> Some { address = bare; family = 6 }
    | _ ->
        if
          (not (String.contains bare ':'))
          && String.length bare > 0
          && String.for_all
               (fun c ->
                 (c >= '0' && c <= '9')
                 || (c >= 'a' && c <= 'f')
                 || (c >= 'A' && c <= 'F')
                 || c = 'x' || c = 'X' || c = '.')
               bare
        then
          match parse_ipv4_whatwg bare with
          | Some address -> Some { address; family = 4 }
          | None -> None
        else None

let is_loopback_host_name host =
  let normalized = normalize_host host in
  if is_reserved_localhost_domain normalized then true
  else
    match parse_ip_literal normalized with
    | Some literal -> is_direct_loopback_address literal.address
    | None -> false

let classify_ipv4 ip =
  let a = (ip lsr 24) land 0xff in
  let b = (ip lsr 16) land 0xff in
  let c = (ip lsr 8) land 0xff in
  let d = ip land 0xff in
  (* 0.0.0.0/8 and 240.0.0.0/4 + 224.0.0.0/4 multicast *)
  if a = 0 || a >= 224 then Reserved
  else if a = 127 then Loopback
  else if a = 169 && b = 254 then Metadata
  else if a = 100 && b = 100 && c = 100 && d = 200 then Metadata
  else if a = 10 then Private
  else if a = 172 && b >= 16 && b <= 31 then Private
  else if a = 192 && b = 168 then Private
  else if a = 100 && b >= 64 && b <= 127 then Private
  else Public

let classify_ipv6 groups =
  match groups with
  | None -> Reserved
  | Some groups ->
      if Array.for_all (fun group -> group = 0) groups then Reserved
      else if
        groups.(0) = 0 && groups.(1) = 0 && groups.(2) = 0 && groups.(3) = 0
        && groups.(4) = 0 && groups.(5) = 0 && groups.(6) = 0
        && groups.(7) = 1
      then Loopback
      else if groups.(0) land 0xff00 = 0xff00 then Reserved
      else if
        groups.(0) = 0x0100 && groups.(1) = 0 && groups.(2) = 0
        && groups.(3) = 0
      then Reserved
      else if groups.(0) = 0x0064 && groups.(1) = 0xff9b && groups.(2) = 1
      then Reserved
      else if
        groups.(0) land 0xffc0 = 0xfe80 || groups.(0) land 0xffc0 = 0xfec0
      then Metadata
      else if
        groups.(0) = 0xfd00 && groups.(1) = 0x0ec2 && groups.(2) = 0
        && groups.(3) = 0 && groups.(4) = 0 && groups.(5) = 0
        && groups.(6) = 0 && groups.(7) = 0x0254
      then Metadata
      else
        let is_mapped =
          groups.(0) = 0 && groups.(1) = 0 && groups.(2) = 0
          && groups.(3) = 0
          && ((groups.(4) = 0 && groups.(5) = 0xffff)
             || (groups.(4) = 0xffff && groups.(5) = 0))
        in
        let is_nat64 =
          groups.(0) = 0x0064 && groups.(1) = 0xff9b && groups.(2) = 0
          && groups.(3) = 0 && groups.(4) = 0 && groups.(5) = 0
        in
        if is_mapped || is_nat64 then
          classify_ipv4 ((groups.(6) lsl 16) lor groups.(7))
        else if groups.(0) = 0x2002 then
          classify_ipv4 ((groups.(1) lsl 16) lor groups.(2))
        else if groups.(0) land 0xfe00 = 0xfc00 then Private
        else Public

let classify_ip input =
  let address =
    let bare =
      match String.index_opt input '%' with
      | Some index -> String.sub input 0 index
      | None -> input
    in
    String.lowercase_ascii (String.trim bare)
  in
  match is_ip address with
  | 4 -> (
      match parse_ipv4_strict address with
      | Some ip -> classify_ipv4 ip
      | None -> Reserved)
  | 6 -> classify_ipv6 (parse_ipv6 address)
  | _ -> Reserved

(* --- OS hosts file loopback aliases --- *)

let default_hosts_file_path () =
  if Platform.is_windows then
    let root =
      match Sys.getenv_opt "SystemRoot" with
      | Some root -> root
      | None -> (
          match Sys.getenv_opt "windir" with
          | Some root -> root
          | None -> "C:\\Windows")
    in
    Filename.concat
      (Filename.concat (Filename.concat root "System32") "drivers")
      (Filename.concat "etc" "hosts")
  else "/etc/hosts"

(** Hostnames UNAMBIGUOUSLY mapped to direct loopback addresses in a
    hosts file; a hostname also appearing with a non-loopback IP
    anywhere is excluded. *)
let parse_hosts_loopback_entries content =
  let content =
    (* Strip a UTF-8 BOM (the original strips U+FEFF after decoding). *)
    if
      String.length content >= 3
      && content.[0] = '\xef' && content.[1] = '\xbb' && content.[2] = '\xbf'
    then String.sub content 3 (String.length content - 3)
    else content
  in
  let loopback_hosts = Hashtbl.create 16 in
  let non_loopback_hosts = Hashtbl.create 16 in
  List.iter
    (fun raw_line ->
      let line =
        match String.index_opt raw_line '#' with
        | Some index -> String.sub raw_line 0 index
        | None -> raw_line
      in
      let tokens =
        String.split_on_char ' ' (String.trim line)
        |> List.concat_map (String.split_on_char '\t')
        |> List.filter (fun token -> token <> "")
      in
      match tokens with
      | [] | [ _ ] -> ()
      | address :: aliases ->
          let is_loopback = is_direct_loopback_address address in
          List.iter
            (fun alias ->
              let alias = normalize_host alias in
              if
                alias <> "" && not (is_metadata_host alias)
                && parse_ip_literal alias = None
              then
                if is_loopback then
                  Hashtbl.replace loopback_hosts alias ()
                else Hashtbl.replace non_loopback_hosts alias ())
            aliases)
    (String.split_on_char '\n' content);
  Hashtbl.iter (fun host () -> Hashtbl.remove loopback_hosts host)
    non_loopback_hosts;
  loopback_hosts

type hosts_cache_entry = {
  dev : int;
  ino : int;
  mtime : float;
  ctime : float;
  size : int;
  hosts : (string, unit) Hashtbl.t;
}

let hosts_cache : (string, hosts_cache_entry) Hashtbl.t = Hashtbl.create 4
let hosts_cache_mutex = Mutex.create ()

(** Opens the hosts file once, validates it via fstat on the open
    descriptor (regular file, <= 1 MiB), reads at most 1 MiB + 1
    bytes, caches by file identity + timestamps. *)
let load_hosts_loopback_set ?(path = default_hosts_file_path ()) () =
  let empty = Hashtbl.create 1 in
  let fd =
    try
      Some
        (Unix.openfile path
           [ Unix.O_RDONLY; Unix.O_NONBLOCK; Unix.O_CLOEXEC ]
           0)
    with Unix.Unix_error _ ->
      Mutex.lock hosts_cache_mutex;
      Hashtbl.remove hosts_cache path;
      Mutex.unlock hosts_cache_mutex;
      None
  in
  match fd with
  | None -> empty
  | Some fd -> (
      let close () = try Unix.close fd with Unix.Unix_error _ -> () in
      try
        let info = Unix.fstat fd in
        if
          info.Unix.st_kind <> Unix.S_REG
          || info.Unix.st_size > max_hosts_file_bytes
        then begin
          Mutex.lock hosts_cache_mutex;
          Hashtbl.remove hosts_cache path;
          Mutex.unlock hosts_cache_mutex;
          close ();
          empty
        end
        else
          let cached =
            Mutex.lock hosts_cache_mutex;
            let cached = Hashtbl.find_opt hosts_cache path in
            Mutex.unlock hosts_cache_mutex;
            cached
          in
          match cached with
          | Some entry
            when entry.dev = info.Unix.st_dev
                 && entry.ino = info.Unix.st_ino
                 && entry.mtime = info.Unix.st_mtime
                 && entry.ctime = info.Unix.st_ctime
                 && entry.size = info.Unix.st_size ->
              close ();
              entry.hosts
          | _ ->
              let buffer = Bytes.create (max_hosts_file_bytes + 1) in
              let rec read_all offset =
                if offset >= Bytes.length buffer then offset
                else
                  match
                    Unix.read fd buffer offset (Bytes.length buffer - offset)
                  with
                  | 0 -> offset
                  | count -> read_all (offset + count)
                  | exception Unix.Unix_error (Unix.EAGAIN, _, _) -> offset
              in
              let total = read_all 0 in
              close ();
              if total > max_hosts_file_bytes then begin
                Mutex.lock hosts_cache_mutex;
                Hashtbl.remove hosts_cache path;
                Mutex.unlock hosts_cache_mutex;
                empty
              end
              else
                let hosts =
                  parse_hosts_loopback_entries (Bytes.sub_string buffer 0 total)
                in
                Mutex.lock hosts_cache_mutex;
                if Hashtbl.length hosts_cache >= 16 then
                  Hashtbl.clear hosts_cache;
                Hashtbl.replace hosts_cache path
                  {
                    dev = info.Unix.st_dev;
                    ino = info.Unix.st_ino;
                    mtime = info.Unix.st_mtime;
                    ctime = info.Unix.st_ctime;
                    size = info.Unix.st_size;
                    hosts;
                  };
                Mutex.unlock hosts_cache_mutex;
                hosts
      with Unix.Unix_error _ ->
        close ();
        empty)

(* --- the attachment policy --- *)

type policy = {
  granted : (string, int list) Hashtbl.t;
  granted_mutex : Mutex.t;
  allow_private_lan : bool;
  reserved_local_ports : unit -> int list;
  pin_store : pin_store;
  hosts_file_path : string;
  resolve : resolver option;
}

let default_resolve host =
  try
    let infos =
      Unix.getaddrinfo host "0" [ Unix.AI_SOCKTYPE Unix.SOCK_STREAM ]
    in
    Ok
      (List.filter_map
         (fun info ->
           match info.Unix.ai_addr with
           | Unix.ADDR_INET (address, _) ->
               Some
                 {
                   address = Unix.string_of_inet_addr address;
                   family =
                     (if String.contains (Unix.string_of_inet_addr address) ':'
                      then 6
                      else 4);
                 }
           | Unix.ADDR_UNIX _ -> None)
         infos)
  with
  | Unix.Unix_error (error, _, _) ->
      Error
        (Printf.sprintf "getaddrinfo %s %s" (Unix.error_message error) host)
  | Not_found -> Error (Printf.sprintf "getaddrinfo ENOTFOUND %s" host)

let make_policy ?reserved_local_ports ?allow_private_lan ?pin_store
    ?hosts_file_path ?resolve () =
  {
    granted = Hashtbl.create 8;
    granted_mutex = Mutex.create ();
    allow_private_lan =
      (match allow_private_lan with
      | Some value -> value
      | None -> read_allow_private_lan_env ());
    reserved_local_ports =
      Option.value reserved_local_ports ~default:(fun () -> []);
    pin_store = Option.value pin_store ~default:(create_pin_store ());
    hosts_file_path =
      Option.value hosts_file_path ~default:(default_hosts_file_path ());
    resolve;
  }

let is_reserved_port policy port =
  List.mem port blocked_management_ports
  || List.mem port (policy.reserved_local_ports ())

let is_granted policy host port =
  Mutex.lock policy.granted_mutex;
  let granted =
    match Hashtbl.find_opt policy.granted (normalize_host host) with
    | Some ports -> List.mem port ports
    | None -> false
  in
  Mutex.unlock policy.granted_mutex;
  granted

(** Grants one attachment access to an explicit private preview
    host/port (and optional HMR ports). Refuses reserved metadata
    hostnames/IPs and management or server-owned ports. *)
let grant policy ~host ~port ?(extra_ports = []) () =
  let normalized = normalize_host host in
  if normalized = "" || is_metadata_host normalized then
    Error (denied (Printf.sprintf "Cannot grant reserved metadata host: %s" host))
  else
    let literal_denied =
      match parse_ip_literal normalized with
      | Some literal -> (
          match classify_ip literal.address with
          | Metadata | Reserved -> true
          | Public | Loopback | Private -> false)
      | None -> false
    in
    if literal_denied then
      Error (denied (Printf.sprintf "Cannot grant reserved address: %s" host))
    else
      let ports = port :: extra_ports in
      let rec check = function
        | [] -> None
        | candidate :: rest ->
            if candidate < 1 || candidate > 65_535 then
              Some (denied (Printf.sprintf "Invalid port in grant: %d" candidate))
            else if is_reserved_port policy candidate then
              Some
                (denied
                   (Printf.sprintf "Cannot grant protected management port %d."
                      candidate))
            else check rest
      in
      match check ports with
      | Some error -> Error error
      | None ->
          Mutex.lock policy.granted_mutex;
          let existing =
            Option.value (Hashtbl.find_opt policy.granted normalized)
              ~default:[]
          in
          Hashtbl.replace policy.granted normalized
            (List.fold_left
               (fun acc port ->
                 if List.mem port acc then acc else port :: acc)
               existing ports);
          Mutex.unlock policy.granted_mutex;
          Ok ()

let evaluate_address_internal policy ~host ~port ~address ?hosts_loopback () =
  let normalized = normalize_host host in
  if normalized = "" || is_metadata_host normalized then
    Denied
      {
        address_class = Metadata;
        reason = "Target blocked by egress policy: metadata target.";
      }
  else
    let cls = classify_ip address in
    if cls = Metadata || cls = Reserved then
      Denied
        {
          address_class = cls;
          reason = "Target blocked by egress policy: reserved target address.";
        }
    else if
      (* RFC 6761 strictly, before grants or private-LAN opt-in:
         .localhost may ONLY resolve to direct loopback. *)
      is_reserved_localhost_domain normalized
      && not (is_direct_loopback_address address)
    then
      Denied
        {
          address_class = cls;
          reason =
            "Target blocked by egress policy: .localhost must resolve to \
             loopback.";
        }
    else
      match cls with
      | Loopback ->
          if is_reserved_port policy port then
            Denied
              {
                address_class = cls;
                reason =
                  "Target blocked by egress policy: protected local port.";
              }
          else
            let hosts_authorized =
              is_direct_loopback_address address
              &&
              match hosts_loopback with
              | Some hosts -> Hashtbl.mem hosts normalized
              | None -> false
            in
            if
              is_loopback_host_name normalized
              || is_granted policy normalized port
              || hosts_authorized
            then Allowed cls
            else
              Denied
                {
                  address_class = cls;
                  reason =
                    "Target blocked by egress policy: loopback target is \
                     not authorized.";
                }
      | Private ->
          if is_reserved_port policy port then
            Denied
              {
                address_class = cls;
                reason =
                  "Target blocked by egress policy: protected private port.";
              }
          else if policy.allow_private_lan || is_granted policy normalized port
          then Allowed cls
          else
            Denied
              {
                address_class = cls;
                reason =
                  "Target blocked by egress policy: private network target \
                   is not authorized.";
              }
      | Public -> Allowed Public
      | Metadata | Reserved -> assert false

let evaluate_address policy ~host ~port ~address =
  evaluate_address_internal policy ~host ~port ~address ()

let cancelled_error = plain "Browser tunnel connection was cancelled."

(** Resolves [host] once, validates EVERY resolved address against
    policy, enforces single-class answers and sticky process-wide
    class pins, and returns the complete verified list. *)
let resolve_target policy ~host ~port ?(cancelled = fun () -> false) () =
  let normalized = normalize_host host in
  if normalized = "" then
    Error (denied "Target blocked by egress policy: empty target host.")
  else if is_metadata_host normalized then
    Error (denied "Target blocked by egress policy: metadata target.")
  else
    let literal = parse_ip_literal normalized in
    let resolved =
      match literal with
      | Some literal -> Ok [ literal ]
      | None -> (
          match policy.resolve with
          | Some resolve -> resolve normalized
          | None -> default_resolve normalized)
    in
    match resolved with
    | Error message -> Error (plain message)
    | Ok resolved ->
        if cancelled () then Error cancelled_error
        else if resolved = [] then
          Error
            (plain (Printf.sprintf "Could not resolve target host: %s" normalized))
        else
          let needs_hosts_check =
            literal = None
            && not (is_loopback_host_name normalized)
            && List.exists
                 (fun candidate -> is_direct_loopback_address candidate.address)
                 resolved
          in
          let hosts_loopback =
            if needs_hosts_check then
              Some (load_hosts_loopback_set ~path:policy.hosts_file_path ())
            else None
          in
          if cancelled () then Error cancelled_error
          else
            (* Every address must pass AND share one uniform class. *)
            let rec validate uniform = function
              | [] -> Ok uniform
              | candidate :: rest -> (
                  match
                    evaluate_address_internal policy ~host:normalized ~port
                      ~address:candidate.address ?hosts_loopback ()
                  with
                  | Denied { reason; _ } -> Error (denied reason)
                  | Allowed cls -> (
                      match cls with
                      | Metadata | Reserved ->
                          Error
                            (denied
                               "Target blocked by egress policy: reserved \
                                target address.")
                      | Public | Loopback | Private -> (
                          match uniform with
                          | None -> validate (Some cls) rest
                          | Some uniform when uniform = cls ->
                              validate (Some cls) rest
                          | Some _ ->
                              Error
                                (denied
                                   "Target blocked by egress policy: mixed \
                                    address classes."))))
            in
            (match validate None resolved with
            | Error _ as error -> error
            | Ok None ->
                Error
                  (denied
                     "Target blocked by egress policy: unclassified target.")
            | Ok (Some uniform_class) ->
                (* Sticky pin for every non-literal, non-*.localhost
                   hostname; never admit a host without recording it. *)
                if literal <> None || is_loopback_host_name normalized then
                  Ok resolved
                else
                  let store = policy.pin_store in
                  Mutex.lock store.pin_mutex;
                  let pinned =
                    if Hashtbl.mem store.public_pins normalized then
                      Some Public
                    else Hashtbl.find_opt store.local_pins normalized
                  in
                  let outcome =
                    match pinned with
                    | Some pinned when pinned <> uniform_class ->
                        Error
                          (denied
                             "Target blocked by egress policy: DNS address \
                              class changed.")
                    | Some _ -> Ok resolved
                    | None ->
                        if uniform_class = Public then
                          if
                            Hashtbl.length store.public_pins
                            >= store.max_public_pins
                          then
                            Error
                              (denied
                                 "Target blocked by egress policy: DNS pin \
                                  capacity exceeded.")
                          else begin
                            Hashtbl.replace store.public_pins normalized ();
                            Ok resolved
                          end
                        else if
                          Hashtbl.length store.local_pins
                          >= store.max_local_pins
                        then
                          Error
                            (denied
                               "Target blocked by egress policy: local DNS \
                                pin capacity exceeded.")
                        else begin
                          Hashtbl.replace store.local_pins normalized
                            uniform_class;
                          Ok resolved
                        end
                  in
                  Mutex.unlock store.pin_mutex;
                  outcome)

(* --- connect to verified IPs only --- *)

let sockaddr_of_resolved (resolved : resolved_address) port =
  try
    Some
      (Unix.ADDR_INET
         (Unix.inet_addr_of_string resolved.address, port))
  with Failure _ -> None

let connect_one sockaddr ~deadline ~cancelled =
  let fd = Unix.socket (Unix.domain_of_sockaddr sockaddr) Unix.SOCK_STREAM 0 in
  Unix.set_close_on_exec fd;
  let fail error =
    (try Unix.close fd with Unix.Unix_error _ -> ());
    Error error
  in
  try
    Unix.set_nonblock fd;
    (try Unix.connect fd sockaddr
     with Unix.Unix_error (Unix.EINPROGRESS, _, _) ->
       let rec wait () =
         if cancelled () then raise Exit;
         let remaining = deadline -. Unix.gettimeofday () in
         if remaining <= 0. then
           raise (Unix.Unix_error (Unix.ETIMEDOUT, "connect", ""));
         let slice = min remaining 0.05 in
         let _, writable, _ = Platform.Process.select [] [ fd ] [] slice in
         if writable = [] then wait ()
         else
           match Unix.getsockopt_error fd with
           | Some error -> raise (Unix.Unix_error (error, "connect", ""))
           | None -> ()
       in
       wait ());
    Unix.clear_nonblock fd;
    (try Unix.setsockopt fd Unix.TCP_NODELAY true with Unix.Unix_error _ -> ());
    Ok fd
  with
  | Exit -> fail cancelled_error
  | Unix.Unix_error (Unix.ETIMEDOUT, _, _) ->
      fail (plain "Browser tunnel target connection timed out.")
  | Unix.Unix_error (error, _, _) ->
      fail
        (plain
           (Printf.sprintf "connect %s" (Unix.error_message error)))

(** Connects only to verified IPs (resolveAndConnect). The returned
    fd is blocking, TCP_NODELAY, half-open capable. *)
let resolve_and_connect policy ~host ~port ?(cancelled = fun () -> false)
    ?(timeout_ms = 10_000) () =
  if cancelled () then Error cancelled_error
  else
    match resolve_target policy ~host ~port ~cancelled () with
    | Error _ as error -> error
    | Ok verified ->
        if cancelled () then Error cancelled_error
        else
          let deadline =
            Unix.gettimeofday () +. (float_of_int timeout_ms /. 1000.)
          in
          let rec try_each last_error = function
            | [] ->
                Error
                  (Option.value last_error
                     ~default:
                       (plain "Browser tunnel closed while connecting."))
            | (resolved : resolved_address) :: rest -> (
                match sockaddr_of_resolved resolved port with
                | None ->
                    try_each
                      (Some
                         (plain
                            (Printf.sprintf "Invalid target address: %s"
                               resolved.address)))
                      rest
                | Some sockaddr -> (
                    match connect_one sockaddr ~deadline ~cancelled with
                    | Ok fd -> Ok fd
                    | Error error ->
                        if
                          error.message
                          = "Browser tunnel target connection timed out."
                          || error = cancelled_error
                        then Error error
                        else
                          (* Node's error names the target; keep the
                             connect wording with host:port appended by
                             the caller-visible message. *)
                          try_each
                            (Some
                               {
                                 error with
                                 message =
                                   Printf.sprintf "%s %s:%d" error.message
                                     host port;
                               })
                            rest))
          in
          try_each None verified
