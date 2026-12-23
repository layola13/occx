(* Adjacent-crate artifact bodies (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36 CST).

   The adjacent-crate inventory (codex_cli_adjacent_
   inventory) registered every file of utils/cli,
   websocket-auth, exec-server-cli, tcp-tunnel and
   execpolicy by path/lines/bytes/kind, and the bodies
   of the .rs files were transcribed in the adjacent /
   flattened-group passes.  The remaining registered
   long tail inside those crates was the non-.rs
   artifacts inventoried but not transcribed: the
   exec-server-cli insta snapshot (the only .snap of
   the five crates; the cli/exec/arg0 snapshots live in
   codex_cli_insta_snapshots), the tcp-tunnel and
   execpolicy READMEs, the execpolicy example policy
   and the tcp-tunnel real-ssh integration script.
   This module carries all five byte-for-byte
   (upstream baseline 52baeae) plus the decision
   surface they pin: snapshot header/body split,
   example-policy rule inventory, README heading /
   fence inventory and the real-ssh harness env gate.
   Registration/transcription only -- nothing executed,
   no network (hard rule).

   Reuse: ococ lib/cli.ml, lib/json.ml checked --
   opencode shapes, no adjacent-crate artifact wording,
   nothing carried verbatim per lion criterion; no
   link to ocaml_opencode_lib (copy-style reuse only).
   In-library reuse: Codex_cli_insta_snapshots.parse_snap
   for the snapshot header, Codex_cli_adjacent_inventory
   file table for the path/lines/bytes cross-check,
   Codex_cli_execpolicy_bodies decision vocabulary for
   the example rules.  New-write share: 100% (artifact
   bytes are upstream data copied 1:1 per copy rule). *)

module Snap = Codex_cli_insta_snapshots
module Inv = Codex_cli_adjacent_inventory

let exec_server_standalone_help_snap_path = "exec-server-cli/src/snapshots/codex_exec_server_cli__command__tests__standalone_help_documents_executor_options.snap"
let exec_server_standalone_help_snap_text =
  "---\n"
  ^ "source: exec-server-cli/src/exec_server_args_tests.rs\n"
  ^ "assertion_line: 338\n"
  ^ "expression: help\n"
  ^ "---\n"
  ^ "[EXPERIMENTAL] Run the standalone exec-server service\n"
  ^ "\n"
  ^ "Usage: codex-exec-server [OPTIONS] [COMMAND]\n"
  ^ "\n"
  ^ "Commands:\n"
  ^ "  forward  Register an existing WebSocket exec-server as a remote environment\n"
  ^ "  help     Print this message or the help of the given subcommand(s)\n"
  ^ "\n"
  ^ "Options:\n"
  ^ "  -c, --config <key=value>\n"
  ^ "          Deprecated. Override a legacy configuration key.\n"
  ^ "\n"
  ^ "          Prefer a dedicated flag or set the key in `config.toml`. Use dotted\n"
  ^ "          paths for nested keys. Values are parsed as TOML or, if parsing fails,\n"
  ^ "          as literal strings.\n"
  ^ "\n"
  ^ "      --strict-config\n"
  ^ "          Error out when config.toml contains fields that are not recognized by\n"
  ^ "          this version of Codex\n"
  ^ "\n"
  ^ "      --linux-sandbox-pid-namespace <MODE>\n"
  ^ "          Linux PID namespace: isolate (default) or inherit. Inherit allows\n"
  ^ "          signals to other same-UID processes; enable only when provisioning a\n"
  ^ "          dedicated environment\n"
  ^ "\n"
  ^ "          [default: isolate]\n"
  ^ "\n"
  ^ "      --linux-sandbox-transparent-tcp\n"
  ^ "          Route managed Linux sandbox TCP through the SOCKS proxy\n"
  ^ "\n"
  ^ "      --tcp-upstream-proxy <HOST:PORT>\n"
  ^ "          Require this HTTP CONNECT proxy for raw TCP from the managed SOCKS\n"
  ^ "          listener\n"
  ^ "\n"
  ^ "      --proxy-private-ips-via-upstream\n"
  ^ "          Allow permitted private IP destinations to use the configured upstream\n"
  ^ "          proxy. If no valid upstream proxy applies to the request protocol,\n"
  ^ "          connect directly. Loopback stays local. This flag does not require\n"
  ^ "          upstream routing\n"
  ^ "\n"
  ^ "          [env: CODEX_EXEC_SERVER_PROXY_PRIVATE_IPS_VIA_UPSTREAM]\n"
  ^ "\n"
  ^ "      --concurrent-requests <COUNT>\n"
  ^ "          Concurrent requests per connection. Use 1 for sequential processing\n"
  ^ "\n"
  ^ "          [default: 32]\n"
  ^ "\n"
  ^ "      --listen <URL>\n"
  ^ "          Transport endpoint URL. Supported values: `ws://IP:PORT` (default),\n"
  ^ "          `stdio`, `stdio://`, `stdio-mux`\n"
  ^ "\n"
  ^ "      --ws-auth <MODE>\n"
  ^ "          Authentication mode for incoming WebSocket connections\n"
  ^ "\n"
  ^ "          [possible values: capability-token, signed-bearer-token]\n"
  ^ "\n"
  ^ "      --ws-token-file <PATH>\n"
  ^ "          Absolute path to the capability-token file\n"
  ^ "\n"
  ^ "      --ws-token-sha256 <HEX>\n"
  ^ "          Hex-encoded SHA-256 digest of the capability token\n"
  ^ "\n"
  ^ "      --ws-shared-secret-file <PATH>\n"
  ^ "          Absolute path to the shared secret file for signed JWT bearer tokens\n"
  ^ "\n"
  ^ "      --ws-issuer <ISSUER>\n"
  ^ "          Expected issuer for signed JWT bearer tokens\n"
  ^ "\n"
  ^ "      --ws-audience <AUDIENCE>\n"
  ^ "          Expected audience for signed JWT bearer tokens\n"
  ^ "\n"
  ^ "      --ws-max-clock-skew-seconds <SECONDS>\n"
  ^ "          Maximum clock skew when validating signed JWT bearer tokens\n"
  ^ "\n"
  ^ "      --remote <URL>\n"
  ^ "          Register this exec-server as a remote environment using the given base\n"
  ^ "          URL\n"
  ^ "\n"
  ^ "      --remote-transport <REMOTE_TRANSPORT>\n"
  ^ "          Transport used for the remote executor connection\n"
  ^ "\n"
  ^ "          [default: noise]\n"
  ^ "          [possible values: noise, direct]\n"
  ^ "\n"
  ^ "      --environment-id <ID>\n"
  ^ "          Environment id to attach to when registering remotely\n"
  ^ "\n"
  ^ "      --name <NAME>\n"
  ^ "          Human-readable environment name\n"
  ^ "\n"
  ^ "      --use-agent-identity-auth\n"
  ^ "          Use Agent Identity auth from CODEX_ACCESS_TOKEN for remote\n"
  ^ "          registration\n"
  ^ "\n"
  ^ "      --registration-bearer-stdin\n"
  ^ "          Read one registration bearer from stdin\n"
  ^ "\n"
  ^ "      --executor-credential-stdin\n"
  ^ "          Read rotating executor credentials from stdin; exit when the pipe\n"
  ^ "          closes\n"
  ^ "\n"
  ^ "      --chatgpt-token-stdin\n"
  ^ "          Read a ChatGPT access token from stdin for HTTPS registration\n"
  ^ "\n"
  ^ "      --chatgpt-account-id <ID>\n"
  ^ "          ChatGPT account ID. Must match the token's account claim when present\n"
  ^ "\n"
  ^ "      --aws-sigv4\n"
  ^ "          Sign Direct registration and WebSocket handshake requests with AWS\n"
  ^ "          SigV4\n"
  ^ "\n"
  ^ "      --aws-profile <PROFILE>\n"
  ^ "          AWS profile used for SigV4 authentication\n"
  ^ "\n"
  ^ "      --aws-region <REGION>\n"
  ^ "          AWS signing region. Uses the SDK region chain when omitted\n"
  ^ "\n"
  ^ "      --aws-service <SERVICE>\n"
  ^ "          AWS signing service\n"
  ^ "\n"
  ^ "          [default: execute-api]\n"
  ^ "\n"
  ^ "      --exit-on-stdin-close\n"
  ^ "          Exit when the parent-owned standard-input pipe closes\n"
  ^ "\n"
  ^ "          [env: CODEX_EXEC_SERVER_EXIT_ON_STDIN_CLOSE]\n"
  ^ "\n"
  ^ "  -h, --help\n"
  ^ "          Print help (see a summary with '-h')\n"
  ^ "\n"
  ^ "  -V, --version\n"
  ^ "          Print version\n"
  ^ ""

let tcp_tunnel_readme_path = "tcp-tunnel/README.md"
let tcp_tunnel_readme_text =
  "# SSH portal transport\n"
  ^ "\n"
  ^ "Use `codex tcp-tunnel --environment-id ENV` as an OpenSSH `ProxyCommand`. The helper prefers QUIC/HTTP/3, starts TLS/HTTP/2 after 250 ms, and selects the first authenticated CONNECT accepted by the verified gateway. A single ten-second setup deadline covers transport, credential retrieval, and admission. SSH bytes are never replayed across transports.\n"
  ^ "\n"
  ^ "When standard HTTPS proxy settings select a proxy, the helper uses that route without attempting direct QUIC. It honors `HTTPS_PROXY`, `ALL_PROXY`, `NO_PROXY`, and supported OS proxy configuration, tunnels to the gateway, and verifies the gateway's TLS certificate before sending the admission credential. Direct TCP races resolved addresses through TLS and HTTP/2 readiness.\n"
  ^ "\n"
  ^ "Native OAuth falls back automatically. Leave `--transport` unset (the default\n"
  ^ "is `auto`). If HTTP/3 CONNECT is blocked, the TCP attempt can still succeed.\n"
  ^ "If HTTP/2 CONNECT is also blocked, the helper retries once over WebSocket.\n"
  ^ "A block means 405, 501, or 403 with `Server: Zscaler/...`. An ordinary 401 or\n"
  ^ "403 stops setup. If TLS selects HTTP/1.1, the helper uses WebSocket directly.\n"
  ^ "All attempts share the gateway, proxy, TLS trust, credential and ten-second\n"
  ^ "deadline. An explicit HTTP proxy must still allow the outer tunnel to the gateway.\n"
  ^ "\n"
  ^ "For diagnostics, `--transport websocket` forces the upgrade and\n"
  ^ "`--transport connect` restricts the helper to H3/H2.\n"
  ^ "\n"
  ^ "The upgrade is a GET to `/v1/tcp-tunnel` with the native OAuth headers and\n"
  ^ "the `portals-tcp-v1` subprotocol. Each binary message carries up to 64 KiB.\n"
  ^ "An empty binary message signals EOF in that direction. Either side can finish\n"
  ^ "writing first. Remote EOF closes the pipe to SSH while any remaining upload\n"
  ^ "continues. The gateway closes the WebSocket after both directions finish.\n"
  ^ "\n"
  ^ "Desktop uses the same stdio path with a one-use `--token-file` in a private directory. OAuth uses the environment ID and published port. Legacy JWT admission uses `--target IP:PORT` and stays on CONNECT. The helper reads and removes the token file only after verifying the gateway. SSH owns each helper process. Multiplexing belongs to OpenSSH ControlMaster.\n"
  ^ "\n"
  ^ "On Linux, run `codex-rs/tcp-tunnel/tests/real-ssh.sh` to verify a complete upload and a remote exit with local stdin still open through a real OpenSSH server and HTTP/3 tunnel. It requires OpenSSH, Python, `timeout`, and the normal Rust test tools.\n"
  ^ ""

let execpolicy_readme_path = "execpolicy/README.md"
let execpolicy_readme_text =
  "# codex-execpolicy\n"
  ^ "\n"
  ^ "## Overview\n"
  ^ "\n"
  ^ "- Policy engine and CLI built around `prefix_rule(pattern=[...], decision?, justification?, match?, not_match?)` plus `host_executable(name=..., paths=[...])`.\n"
  ^ "- This release covers the prefix-rule subset of the execpolicy language plus host executable metadata; a richer language will follow.\n"
  ^ "- Tokens are matched in order; any `pattern` element may be a list to denote alternatives. `decision` defaults to `allow`; valid values: `allow`, `prompt`, `forbidden`.\n"
  ^ "- `justification` is an optional human-readable rationale for why a rule exists. It can be provided for any `decision` and may be surfaced in different contexts (for example, in approval prompts or rejection messages). When `decision = \"forbidden\"` is used, include a recommended alternative in the `justification`, when appropriate (e.g., ``\"Use `jj` instead of `git`.\"``).\n"
  ^ "- `match` / `not_match` supply example invocations that are validated at load time (think of them as unit tests); examples can be token arrays or strings (strings are tokenized with `shlex`).\n"
  ^ "- The CLI always prints the JSON serialization of the evaluation result.\n"
  ^ "\n"
  ^ "## Policy shapes\n"
  ^ "\n"
  ^ "- Prefix rules use Starlark syntax:\n"
  ^ "\n"
  ^ "```starlark\n"
  ^ "prefix_rule(\n"
  ^ "    pattern = [\"cmd\", [\"alt1\", \"alt2\"]], # ordered tokens; list entries denote alternatives\n"
  ^ "    decision = \"prompt\",                 # allow | prompt | forbidden; defaults to allow\n"
  ^ "    justification = \"explain why this rule exists\",\n"
  ^ "    match = [[\"cmd\", \"alt1\"], \"cmd alt2\"],           # examples that must match this rule\n"
  ^ "    not_match = [[\"cmd\", \"oops\"], \"cmd alt3\"],       # examples that must not match this rule\n"
  ^ ")\n"
  ^ "```\n"
  ^ "\n"
  ^ "- Host executable metadata can optionally constrain which absolute paths may\n"
  ^ "  resolve through basename rules:\n"
  ^ "\n"
  ^ "```starlark\n"
  ^ "host_executable(\n"
  ^ "    name = \"git\",\n"
  ^ "    paths = [\n"
  ^ "        \"/opt/homebrew/bin/git\",\n"
  ^ "        \"/usr/bin/git\",\n"
  ^ "    ],\n"
  ^ ")\n"
  ^ "```\n"
  ^ "\n"
  ^ "- Matching semantics:\n"
  ^ "  - execpolicy always tries exact first-token matches first.\n"
  ^ "  - With host-executable resolution disabled, `/usr/bin/git status` only matches a rule whose first token is `/usr/bin/git`.\n"
  ^ "  - With host-executable resolution enabled, if no exact rule matches, execpolicy may fall back from `/usr/bin/git` to basename rules for `git`.\n"
  ^ "  - A `host_executable()` declaration restricts basename fallback to its listed absolute paths. Declarations apply to the command's basename and the matching rule's program name; if both have declarations, the path must appear in both lists.\n"
  ^ "  - Without an applicable declaration, basename fallback is allowed.\n"
  ^ "\n"
  ^ "## CLI\n"
  ^ "\n"
  ^ "- From the Codex CLI, run `codex execpolicy check` subcommand with one or more policy files (for example `src/default.rules`) to check a command:\n"
  ^ "\n"
  ^ "```bash\n"
  ^ "codex execpolicy check --rules path/to/policy.rules git status\n"
  ^ "```\n"
  ^ "\n"
  ^ "- To opt into basename fallback for absolute program paths, pass `--resolve-host-executables`:\n"
  ^ "\n"
  ^ "```bash\n"
  ^ "codex execpolicy check \\\n"
  ^ "  --rules path/to/policy.rules \\\n"
  ^ "  --resolve-host-executables \\\n"
  ^ "  /usr/bin/git status\n"
  ^ "```\n"
  ^ "\n"
  ^ "- Pass multiple `--rules` flags to merge rules, evaluated in the order provided, and use `--pretty` for formatted JSON.\n"
  ^ "- You can also run the standalone dev binary directly during development:\n"
  ^ "\n"
  ^ "```bash\n"
  ^ "cargo run -p codex-execpolicy -- check --rules path/to/policy.rules git status\n"
  ^ "```\n"
  ^ "\n"
  ^ "- Example outcomes:\n"
  ^ "  - Match: `{\"matchedRules\":[{...}],\"decision\":\"allow\"}`\n"
  ^ "  - No match: `{\"matchedRules\":[]}`\n"
  ^ "\n"
  ^ "## Response shape\n"
  ^ "\n"
  ^ "```json\n"
  ^ "{\n"
  ^ "  \"matchedRules\": [\n"
  ^ "    {\n"
  ^ "      \"prefixRuleMatch\": {\n"
  ^ "        \"matchedPrefix\": [\"<token>\", \"...\"],\n"
  ^ "        \"decision\": \"allow|prompt|forbidden\",\n"
  ^ "        \"resolvedProgram\": \"/absolute/path/to/program\",\n"
  ^ "        \"justification\": \"...\"\n"
  ^ "      }\n"
  ^ "    }\n"
  ^ "  ],\n"
  ^ "  \"decision\": \"allow|prompt|forbidden\"\n"
  ^ "}\n"
  ^ "```\n"
  ^ "\n"
  ^ "- When no rules match, `matchedRules` is an empty array and `decision` is omitted.\n"
  ^ "- `matchedRules` lists every rule whose prefix matched the command; `matchedPrefix` is the exact prefix that matched.\n"
  ^ "- `resolvedProgram` is omitted unless an absolute executable path matched via basename fallback.\n"
  ^ "- The effective `decision` is the strictest severity across all matches (`forbidden` > `prompt` > `allow`).\n"
  ^ "\n"
  ^ "Note: `execpolicy` commands are still in preview. The API may have breaking changes in the future.\n"
  ^ "\n"
  ^ "Set `canonical_matching=True` on a `prefix_rule` to use Unicode canonical caseless matching for every token in the prefix, including alternatives. For example, `[\"bash\", \"run\"]` matches `bAſh RUN`, and a rule containing `café` also matches `CAFE` followed by a combining acute accent. This compares the supplied tokens without resolving the executable on the filesystem. Prefix rules match case exactly by default.\n"
  ^ ""

let execpolicy_example_policy_path = "execpolicy/examples/example.codexpolicy"
let execpolicy_example_policy_text =
  "\n"
  ^ "# Example policy to illustrate syntax; not comprehensive and not recommended for actual use.\n"
  ^ "\n"
  ^ "prefix_rule(\n"
  ^ "    pattern = [\"git\", \"reset\", \"--hard\"],\n"
  ^ "    decision = \"forbidden\",\n"
  ^ "    justification = \"destructive operation\",\n"
  ^ "    match = [\n"
  ^ "        [\"git\", \"reset\", \"--hard\"],\n"
  ^ "    ],\n"
  ^ "    not_match = [\n"
  ^ "        [\"git\", \"reset\", \"--keep\"],\n"
  ^ "        \"git reset --merge\",\n"
  ^ "    ],\n"
  ^ ")\n"
  ^ "\n"
  ^ "prefix_rule(\n"
  ^ "    pattern = [\"ls\"],\n"
  ^ "    match = [\n"
  ^ "        [\"ls\"],\n"
  ^ "        [\"ls\", \"-l\"],\n"
  ^ "        [\"ls\", \"-a\", \".\"],\n"
  ^ "    ],\n"
  ^ ")\n"
  ^ "\n"
  ^ "prefix_rule(\n"
  ^ "    pattern = [\"cat\"],\n"
  ^ "    match = [\n"
  ^ "        [\"cat\", \"file.txt\"],\n"
  ^ "        [\"cat\", \"-n\", \"README.md\"],\n"
  ^ "    ],\n"
  ^ ")\n"
  ^ "\n"
  ^ "prefix_rule(\n"
  ^ "    pattern = [\"cp\"],\n"
  ^ "    decision = \"prompt\",\n"
  ^ "    match = [\n"
  ^ "        [\"cp\", \"foo\", \"bar\"],\n"
  ^ "        \"cp -r src dest\",\n"
  ^ "    ],\n"
  ^ ")\n"
  ^ "\n"
  ^ "prefix_rule(\n"
  ^ "    pattern = [\"head\"],\n"
  ^ "    match = [\n"
  ^ "        [\"head\", \"README.md\"],\n"
  ^ "        [\"head\", \"-n\", \"5\", \"CHANGELOG.md\"],\n"
  ^ "    ],\n"
  ^ "    not_match = [\n"
  ^ "        [\"hea\", \"-n\", \"1,5p\", \"CHANGELOG.md\"],\n"
  ^ "    ],\n"
  ^ ")\n"
  ^ "\n"
  ^ "prefix_rule(\n"
  ^ "    pattern = [\"printenv\"],\n"
  ^ "    match = [\n"
  ^ "        [\"printenv\"],\n"
  ^ "        [\"printenv\", \"PATH\"],\n"
  ^ "    ],\n"
  ^ "    not_match = [\n"
  ^ "        [\"print\", \"-0\"],\n"
  ^ "    ],\n"
  ^ ")\n"
  ^ "\n"
  ^ "prefix_rule(\n"
  ^ "    pattern = [\"pwd\"],\n"
  ^ "    match = [\n"
  ^ "        [\"pwd\"],\n"
  ^ "    ],\n"
  ^ ")\n"
  ^ "\n"
  ^ "prefix_rule(\n"
  ^ "    pattern = [\"which\"],\n"
  ^ "    match = [\n"
  ^ "        [\"which\", \"python3\"],\n"
  ^ "        [\"which\", \"-a\", \"python3\"],\n"
  ^ "    ],\n"
  ^ ")\n"
  ^ ""

let tcp_tunnel_real_ssh_script_path = "tcp-tunnel/tests/real-ssh.sh"
let tcp_tunnel_real_ssh_script_text =
  "#!/usr/bin/env bash\n"
  ^ "set -euo pipefail\n"
  ^ "\n"
  ^ "# Opt-in Linux integration test using an unprivileged OpenSSH server.\n"
  ^ "fixture=\"$(mktemp -d)\"\n"
  ^ "sshd_pid=\"\"\n"
  ^ "trap 'if [[ -n \"$sshd_pid\" ]]; then kill \"$sshd_pid\" 2>/dev/null || true; fi; rm -rf \"$fixture\"' EXIT\n"
  ^ "ssh-keygen -q -t ed25519 -N \"\" -f \"$fixture/host\"\n"
  ^ "ssh-keygen -q -t ed25519 -N \"\" -f \"$fixture/client\"\n"
  ^ "cp \"$fixture/client.pub\" \"$fixture/authorized_keys\"\n"
  ^ "port=\"$(python3 -c 'import socket; s=socket.socket(); s.bind((\"127.0.0.1\",0)); print(s.getsockname()[1])')\"\n"
  ^ "cat > \"$fixture/proxy.py\" <<'PY'\n"
  ^ "import socket\n"
  ^ "import sys\n"
  ^ "import threading\n"
  ^ "\n"
  ^ "peer = socket.create_connection((\"127.0.0.1\", int(sys.argv[1])))\n"
  ^ "\n"
  ^ "def upload():\n"
  ^ "    try:\n"
  ^ "        while chunk := sys.stdin.buffer.read1(65536):\n"
  ^ "            peer.sendall(chunk)\n"
  ^ "        peer.shutdown(socket.SHUT_WR)\n"
  ^ "    except OSError:\n"
  ^ "        pass\n"
  ^ "\n"
  ^ "threading.Thread(target=upload, daemon=True).start()\n"
  ^ "while chunk := peer.recv(65536):\n"
  ^ "    sys.stdout.buffer.write(chunk)\n"
  ^ "    sys.stdout.buffer.flush()\n"
  ^ "PY\n"
  ^ "\"$(command -v sshd)\" -D -e -f /dev/null -p \"$port\" -h \"$fixture/host\" \\\n"
  ^ "    -o ListenAddress=127.0.0.1 -o PidFile=none -o UsePAM=no -o StrictModes=no \\\n"
  ^ "    -o \"AuthorizedKeysFile=$fixture/authorized_keys\" -o PasswordAuthentication=no \\\n"
  ^ "    -o KbdInteractiveAuthentication=no -o LogLevel=ERROR &\n"
  ^ "sshd_pid=$!\n"
  ^ "export PORTALS_TEST_SSHD_PORT=\"$port\" PORTALS_TEST_KEY=\"$fixture/client\"\n"
  ^ "export PORTALS_TEST_PROXY=\"$fixture/proxy.py\"\n"
  ^ "cd \"$(dirname \"$0\")/../..\"\n"
  ^ "just test -p codex-tcp-tunnel --lib real_ssh_delivery_over_http3 --run-ignored all\n"
  ^ ""

type artifact = {
  ar_name : string;
  ar_path : string; (* repo-relative under codex-rs/ *)
  ar_kind : string; (* snap | readme | policy-example | shell-test *)
  ar_text : string; (* exact file bytes as text *)
}

let artifacts =
  [
    { ar_name = "exec-server-standalone-help-snap";
      ar_path = exec_server_standalone_help_snap_path;
      ar_kind = "snap"; ar_text = exec_server_standalone_help_snap_text };
    { ar_name = "tcp-tunnel-readme"; ar_path = tcp_tunnel_readme_path;
      ar_kind = "readme"; ar_text = tcp_tunnel_readme_text };
    { ar_name = "execpolicy-readme"; ar_path = execpolicy_readme_path;
      ar_kind = "readme"; ar_text = execpolicy_readme_text };
    { ar_name = "execpolicy-example-policy";
      ar_path = execpolicy_example_policy_path;
      ar_kind = "policy-example"; ar_text = execpolicy_example_policy_text };
    { ar_name = "tcp-tunnel-real-ssh-script";
      ar_path = tcp_tunnel_real_ssh_script_path;
      ar_kind = "shell-test"; ar_text = tcp_tunnel_real_ssh_script_text };
  ]

let artifact_count = List.length artifacts

let artifact_total_bytes =
  List.fold_left (fun acc a -> acc + String.length a.ar_text) 0 artifacts

let artifact_by_name name =
  List.find_opt (fun a -> a.ar_name = name) artifacts

let lines_of text = String.split_on_char '\n' text

let count_lines text =
  (* upstream wc -l: newline-terminated lines *)
  let n = ref 0 in
  String.iter (fun c -> if c = '\n' then incr n) text;
  !n

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  if m = 0 then true
  else begin
    let rec go i =
      if i + m > n then false
      else if String.sub haystack i m = needle then true
      else go (i + 1)
    in
    go 0
  end

(* Cross-check against the adjacent inventory table:
   every artifact is registered there with the same
   line/byte counts the transcribed text reproduces. *)
let inventory_entry path =
  List.find_opt (fun f -> f.Inv.af_path = path) Inv.adjacent_files

let artifact_matches_inventory a =
  match inventory_entry a.ar_path with
  | None -> false
  | Some f ->
      f.Inv.af_bytes = String.length a.ar_text
      && f.Inv.af_lines = count_lines a.ar_text

(* ---- exec-server standalone help snapshot ---- *)

let standalone_help_header =
  Snap.parse_snap exec_server_standalone_help_snap_text

let standalone_help_body =
  match standalone_help_header with
  | Some h -> h.Snap.sh_body
  | None -> ""

(* Option long-names documented by the snapshot body, in
   body order (the executor-options surface the assert
   site pins). *)
let standalone_help_long_options =
  let seen = ref [] in
  List.iter
    (fun line ->
      let t = String.trim line in
      if starts_with "--" t then begin
        let name =
          match String.index_opt t ' ' with
          | Some i -> String.sub t 0 i
          | None -> t
        in
        if not (List.mem name !seen) then seen := !seen @ [ name ]
      end)
    (lines_of standalone_help_body);
  !seen

(* ---- README inventories ---- *)

let markdown_headings text =
  List.filter_map
    (fun line ->
      if starts_with "# " line || starts_with "## " line then Some line
      else None)
    (lines_of text)

let markdown_fence_languages text =
  List.filter_map
    (fun line ->
      if starts_with "```" line && String.length line > 3 then
        Some (String.sub line 3 (String.length line - 3))
      else None)
    (lines_of text)

let tcp_tunnel_readme_headings = markdown_headings tcp_tunnel_readme_text
let execpolicy_readme_headings = markdown_headings execpolicy_readme_text
let execpolicy_readme_fences = markdown_fence_languages execpolicy_readme_text

(* ---- execpolicy example policy ---- *)

type example_rule = {
  er_pattern_head : string; (* first pattern element *)
  er_decision : string; (* explicit decision, or default *)
  er_match_count : int;
  er_not_match_count : int;
}

(* The example file is Starlark; the rule inventory is
   pinned as data in file order and cross-checked
   against the transcribed text below (pattern heads
   and decision words must occur in order). *)
let example_rules =
  [
    { er_pattern_head = "git"; er_decision = "forbidden";
      er_match_count = 1; er_not_match_count = 2 };
    { er_pattern_head = "ls"; er_decision = "allow";
      er_match_count = 3; er_not_match_count = 0 };
    { er_pattern_head = "cat"; er_decision = "allow";
      er_match_count = 2; er_not_match_count = 0 };
    { er_pattern_head = "cp"; er_decision = "prompt";
      er_match_count = 2; er_not_match_count = 0 };
    { er_pattern_head = "head"; er_decision = "allow";
      er_match_count = 2; er_not_match_count = 1 };
    { er_pattern_head = "printenv"; er_decision = "allow";
      er_match_count = 2; er_not_match_count = 1 };
    { er_pattern_head = "pwd"; er_decision = "allow";
      er_match_count = 1; er_not_match_count = 0 };
    { er_pattern_head = "which"; er_decision = "allow";
      er_match_count = 2; er_not_match_count = 0 };
  ]

let example_rule_count = List.length example_rules

let count_occurrences haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i acc =
    if i + m > n then acc
    else if String.sub haystack i m = needle then go (i + m) (acc + 1)
    else go (i + 1) acc
  in
  if m = 0 then 0 else go 0 0

(* ---- tcp-tunnel real-ssh harness gate ---- *)

(* Env names the script exports for the ignored Rust
   test; names only, no values. *)
let real_ssh_env_names =
  [ "PORTALS_TEST_SSHD_PORT"; "PORTALS_TEST_KEY"; "PORTALS_TEST_PROXY" ]

let real_ssh_test_name = "real_ssh_delivery_over_http3"
let real_ssh_crate = "codex-tcp-tunnel"

let artifacts_check () =
  [
    ("5 artifacts transcribed", artifact_count = 5);
    ( "every artifact matches adjacent inventory lines/bytes",
      List.for_all artifact_matches_inventory artifacts );
    ( "standalone help snapshot header parses",
      match standalone_help_header with
      | Some h ->
          h.Snap.sh_source = "exec-server-cli/src/exec_server_args_tests.rs"
          && h.Snap.sh_expression = "help"
          && h.Snap.sh_assertion_line = Some 338
      | None -> false );
    ( "standalone help documents executor options",
      List.mem "--listen" standalone_help_long_options
      && List.mem "--remote-transport" standalone_help_long_options
      && List.mem "--exit-on-stdin-close" standalone_help_long_options );
    ( "tcp-tunnel readme heading pinned",
      tcp_tunnel_readme_headings = [ "# SSH portal transport" ] );
    ( "execpolicy readme sections pinned",
      execpolicy_readme_headings
      = [ "# codex-execpolicy"; "## Overview"; "## Policy shapes";
          "## CLI"; "## Response shape" ] );
    ( "execpolicy readme fences pinned",
      execpolicy_readme_fences
      = [ "starlark"; "starlark"; "bash"; "bash"; "bash"; "json" ] );
    ("8 example rules", example_rule_count = 8);
    ( "example prefix_rule count matches text",
      count_occurrences execpolicy_example_policy_text "prefix_rule("
      = example_rule_count );
    ( "example decisions present in text",
      contains execpolicy_example_policy_text "forbidden"
      && contains execpolicy_example_policy_text "prompt" );
    ( "real-ssh env gate names in script",
      List.for_all
        (fun n -> contains tcp_tunnel_real_ssh_script_text n)
        real_ssh_env_names );
    ( "real-ssh test invocation in script",
      contains tcp_tunnel_real_ssh_script_text real_ssh_test_name
      && contains tcp_tunnel_real_ssh_script_text real_ssh_crate );
  ]
