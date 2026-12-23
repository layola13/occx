(* Embedded assets + documented contracts, round 19 (sandbox
   side). Transcription only: nothing here executes a script,
   spawns a helper, or touches the network. 12h hard rule to
   2026-12-24 07:36 CST; Windows/PowerShell assets are P2
   semantics (OCCX-057/058) and never run on this Linux host.

   Upstream (openai/codex 52baeae) non-Rust sandbox assets not
   named by any earlier sandbox module, copied 1:1 verbatim
   (copy-first rule; masking decided later, no credential
   values appear in any of them):
   - shell-command/src/command_safety/powershell_parser.ps1
     (include_str! POWERSHELL_PARSER_SCRIPT; round 18 pinned
     the oracle contract, this round pins the script bytes)
   - windows-sandbox-service/src/registered_runtime/
     removal.ps1 (include_str! in removal.rs; round 16 pinned
     the gate table, this round pins the script bytes)
   - windows-sandbox-rs/codex-windows-sandbox-setup.manifest
     + windows-sandbox-rs/build.rs embed arms
   - execpolicy/examples/example.codexpolicy
   - linux-sandbox/tests/suite/credential_file_probe.py
   - windows-sandbox-rs/sandbox_smoketests.py + case registry
   - documented contracts: linux-sandbox/README.md,
     mxc-sandbox/README.md, execpolicy/README.md
   Seatbelt .sbpl bodies are already verbatim in
   Codex_seatbelt_windows; powershell_lowering.json is already
   verbatim in Codex_policy_proxy_test_fixtures.

   Reuse (iron rule, copy-style; occx does not link
   ocaml_opencode_lib): registry/record shape of
   Codex_sandbox_golden_expectations + Codex_differential_goldens,
   classification vocabulary of Codex_policy_proxy_test_fixtures.
   ococ checked: no PowerShell/removal/manifest/smoketest
   asset exists to carry over (pty.ml/tool_bash.ml carry
   opencode semantics, CONTRACT section 6), noted here. *)

type asset_class =
  | Embedded_script
  | Embedded_manifest
  | Example_policy
  | Test_fixture
  | Manual_smoke_suite

let asset_class_name = function
  | Embedded_script -> "embedded-script"
  | Embedded_manifest -> "embedded-manifest"
  | Example_policy -> "example-policy"
  | Test_fixture -> "test-fixture"
  | Manual_smoke_suite -> "manual-smoke-suite"

type asset = {
  asset_name : string;
  asset_upstream : string;
  asset_class : asset_class;
  asset_lines : int;
  asset_bytes : int;
  asset_embedding : string;
}

(* ---- 1. Verbatim asset bodies (upstream bytes, LF) ---- *)

(* shell-command/src/command_safety/powershell_parser.ps1: 281 lines, 9439 bytes. *)
let powershell_parser_ps1 = {|
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

# Long-lived PowerShell AST parser used by the Rust command-safety layer on Windows.
# The caller starts one child process per PowerShell executable variant and then sends
# newline-delimited JSON requests over stdin:
#   { "id": <u64>, "payload": "<base64-encoded UTF-16LE script>" }
# We answer with one compact JSON line per request:
#   { "id": <same>, "status": "ok", "commands": [["Get-Content", "foo.txt"]] }
# or:
#   { "id": <same>, "status": "parse_failed" | "parse_errors" | "unsupported" }
#
# "unsupported" is intentional: it means the script parsed successfully, but the AST
# included constructs that we conservatively refuse to lower into argv-like command words.
# The Rust side treats that the same way as an unsafe command.

# Use BOM-free UTF-8 on the protocol stream so Rust sees clean JSON lines with no
# leading BOM bytes on the first response.
$utf8 = [System.Text.UTF8Encoding]::new($false)
$stdin = [System.IO.StreamReader]::new([Console]::OpenStandardInput(), $utf8, $false)
$stdout = [System.IO.StreamWriter]::new([Console]::OpenStandardOutput(), $utf8)
$stdout.AutoFlush = $true

function Invoke-ParseRequest {
    param($RequestId, $Source)

    $tokens = $null
    $errors = $null

    $ast = $null
    try {
        $ast = [System.Management.Automation.Language.Parser]::ParseInput(
            $Source,
            [ref]$tokens,
            [ref]$errors
        )
    } catch {
        return @{ id = $RequestId; status = 'parse_failed' }
    }

    if ($errors.Count -gt 0) {
        return @{ id = $RequestId; status = 'parse_errors' }
    }

    # Top-level AST regions and collections outside the end-block statement list
    # can execute code that the command lowering below does not inspect.
    $cleanBlock = $ast.PSObject.Properties['CleanBlock']
    if (
        $ast.ParamBlock -ne $null -or
        $ast.DynamicParamBlock -ne $null -or
        $ast.BeginBlock -ne $null -or
        $ast.ProcessBlock -ne $null -or
        ($cleanBlock -ne $null -and $cleanBlock.Value -ne $null) -or
        $ast.UsingStatements.Count -gt 0 -or
        $ast.EndBlock.Traps.Count -gt 0
    ) {
        return @{ id = $RequestId; status = 'unsupported' }
    }

    # PowerShell's stop-parsing marker hands the remaining source text to native
    # commands with runtime argument handling that does not match the AST shape we
    # flatten below. Keep that form out of the argv-like lowering path entirely.
    foreach ($token in $tokens) {
        if ($token.Text -eq '--%') {
            return @{ id = $RequestId; status = 'unsupported' }
        }
    }

    # Only accept AST shapes we can flatten into a list of argv-like command words.
    # Anything more dynamic than that becomes "unsupported" instead of being guessed at.
    $commands = [System.Collections.ArrayList]::new()

    foreach ($statement in $ast.EndBlock.Statements) {
        if (-not (Add-CommandsFromPipelineBase $statement $commands)) {
            $commands = $null
            break
        }
    }

    if ($commands -ne $null) {
        $normalized = [System.Collections.ArrayList]::new()
        foreach ($cmd in $commands) {
            # Convert every successful parse result to an array-of-arrays shape so the Rust
            # side can deserialize one uniform representation.
            if ($cmd -is [string]) {
                $null = $normalized.Add(@($cmd))
                continue
            }

            if ($cmd -is [System.Array] -or $cmd -is [System.Collections.IEnumerable]) {
                $null = $normalized.Add(@($cmd))
                continue
            }

            $normalized = $null
            break
        }

        $commands = $normalized
    }

    if ($commands -eq $null) {
        return @{ id = $RequestId; status = 'unsupported' }
    }

    return @{ id = $RequestId; status = 'ok'; commands = $commands }
}

function Write-Response {
    param($Response)

    $stdout.WriteLine(($Response | ConvertTo-Json -Compress -Depth 3))
}

function Convert-CommandElement {
    param($element)

    # Accept only literal-ish command elements. Variable expansion, subexpressions, splats,
    # and other dynamic forms return $null so the whole request becomes unsupported.
    if ($element -is [System.Management.Automation.Language.StringConstantExpressionAst]) {
        return @($element.Value)
    }

    if ($element -is [System.Management.Automation.Language.ExpandableStringExpressionAst]) {
        if ($element.NestedExpressions.Count -gt 0) {
            return $null
        }
        return @($element.Value)
    }

    if ($element -is [System.Management.Automation.Language.ConstantExpressionAst]) {
        return @($element.Value.ToString())
    }

    if ($element -is [System.Management.Automation.Language.CommandParameterAst]) {
        if ($element.Argument -eq $null) {
            return @('-' + $element.ParameterName)
        }

        if ($element.Argument -is [System.Management.Automation.Language.StringConstantExpressionAst]) {
            return @('-' + $element.ParameterName, $element.Argument.Value)
        }

        if ($element.Argument -is [System.Management.Automation.Language.ConstantExpressionAst]) {
            return @('-' + $element.ParameterName, $element.Argument.Value.ToString())
        }

        return $null
    }

    return $null
}

function Convert-PipelineElement {
    param($element)

    if ($element -is [System.Management.Automation.Language.CommandAst]) {
        # Redirections and invocation operators make the command harder to classify safely,
        # so reject them rather than trying to normalize them.
        if ($element.Redirections.Count -gt 0) {
            return $null
        }

        if (
            $element.InvocationOperator -ne $null -and
            $element.InvocationOperator -ne [System.Management.Automation.Language.TokenKind]::Unknown
        ) {
            return $null
        }

        $parts = @()
        foreach ($commandElement in $element.CommandElements) {
            $converted = Convert-CommandElement $commandElement
            if ($converted -eq $null) {
                return $null
            }
            $parts += $converted
        }
        return $parts
    }

    if ($element -is [System.Management.Automation.Language.CommandExpressionAst]) {
        if ($element.Redirections.Count -gt 0) {
            return $null
        }

        # Allow a parenthesized single pipeline element like "(Get-Content foo.rs -Raw)" so
        # the caller still sees the inner command words. More complex expressions stay unsupported.
        if ($element.Expression -is [System.Management.Automation.Language.ParenExpressionAst]) {
            $innerPipeline = $element.Expression.Pipeline
            if ($innerPipeline -and $innerPipeline.PipelineElements.Count -eq 1) {
                return Convert-PipelineElement $innerPipeline.PipelineElements[0]
            }
        }

        return $null
    }

    return $null
}

function Add-CommandsFromPipelineAst {
    param($pipeline, $commands)

    if ($pipeline.PipelineElements.Count -eq 0) {
        return $false
    }

    foreach ($element in $pipeline.PipelineElements) {
        $words = Convert-PipelineElement $element
        if ($words -eq $null -or $words.Count -eq 0) {
            return $false
        }
        $null = $commands.Add($words)
    }

    return $true
}

function Add-CommandsFromPipelineChain {
    param($chain, $commands)

    if (-not (Add-CommandsFromPipelineBase $chain.LhsPipelineChain $commands)) {
        return $false
    }

    if (-not (Add-CommandsFromPipelineAst $chain.RhsPipeline $commands)) {
        return $false
    }

    return $true
}

function Add-CommandsFromPipelineBase {
    param($pipeline, $commands)

    if ($pipeline -is [System.Management.Automation.Language.PipelineAst]) {
        return Add-CommandsFromPipelineAst $pipeline $commands
    }

    # Windows PowerShell 5.1 does not define PipelineChainAst, so avoid a direct type
    # reference here and instead check the runtime type name.
    if ($pipeline.GetType().FullName -eq 'System.Management.Automation.Language.PipelineChainAst') {
        return Add-CommandsFromPipelineChain $pipeline $commands
    }

    return $false
}

# This script stays alive so the Rust caller can amortize PowerShell startup across
# many parse requests. Each request and response is one compact JSON line.
while (($requestLine = $stdin.ReadLine()) -ne $null) {
    $request = $null
    try {
        $request = $requestLine | ConvertFrom-Json
    } catch {
        Write-Response @{ id = $null; status = 'parse_failed' }
        continue
    }

    # We process requests serially, but still echo the id back so the Rust side can
    # detect protocol desyncs instead of silently trusting mixed stdout.
    $requestId = $request.id
    $payload = $request.payload
    if ([string]::IsNullOrEmpty($payload)) {
        Write-Response @{ id = $requestId; status = 'parse_failed' }
        continue
    }

    try {
        $source =
            [System.Text.Encoding]::Unicode.GetString(
                [System.Convert]::FromBase64String($payload)
            )
    } catch {
        Write-Response @{ id = $requestId; status = 'parse_failed' }
        continue
    }

    Write-Response (Invoke-ParseRequest -RequestId $requestId -Source $source)
}
|}

(* windows-sandbox-service/src/registered_runtime/removal.ps1: 191 lines, 14848 bytes. *)
let removal_ps1 = {|
$ErrorActionPreference = 'Stop'
$PSModuleAutoLoadingPreference = 'None'
Import-Module -Name ($PSHOME + '\Modules\Microsoft.PowerShell.Utility\Microsoft.PowerShell.Utility.psd1') -ErrorAction Stop
Import-Module -Name ($PSHOME + '\Modules\Appx\Appx.psd1') -ErrorAction Stop
Import-Module -Name ($PSHOME + '\Modules\Microsoft.PowerShell.Management\Microsoft.PowerShell.Management.psd1') -ErrorAction Stop
if ([Security.Principal.WindowsIdentity]::GetCurrent().User.Value -ne 'S-1-5-18') { throw 'SYSTEM required' }
# Rust sends UTF-8 regardless of the machine's console code page. Keep one reader
# for the complete protocol so read-ahead cannot consume COMMIT or its EOF fence.
$protocolInput = [IO.StreamReader]::new([Console]::OpenStandardInput(), [Text.UTF8Encoding]::new($false, $true), $false)
$planJson = $protocolInput.ReadLine()
if (!$planJson) { return }
$plan = Microsoft.PowerShell.Utility\ConvertFrom-Json -InputObject $planJson
if ([string]::IsNullOrEmpty($plan.record.runtime.retiring)) { throw 'Retirement generation required' }
if (@($plan.targets).Count -gt 2) { throw 'Too many cleanup tokens' }
Add-Type -TypeDefinition @"
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
public static class CleanupNative {
 [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)] public struct Profile { public int size,flags; public string user,path,def,server,policy; public IntPtr handle; }
 [StructLayout(LayoutKind.Sequential)] public struct Luid { public uint lo; public int hi; }
 [StructLayout(LayoutKind.Sequential)] public struct Priv { public uint count; public Luid luid; public uint attributes; }
 [DllImport("userenv.dll",CharSet=CharSet.Unicode,SetLastError=true)] public static extern bool LoadUserProfile(IntPtr t,ref Profile p);
 [DllImport("userenv.dll",SetLastError=true)] public static extern bool UnloadUserProfile(IntPtr t,IntPtr p);
 [DllImport("userenv.dll",CharSet=CharSet.Unicode,SetLastError=true)] public static extern bool DeleteProfile(string sid,string path,string computer);
 [StructLayout(LayoutKind.Sequential)] struct User23 { public IntPtr name,fullName,comment; public uint flags; public IntPtr sid; }
 [DllImport("netapi32.dll",CharSet=CharSet.Unicode)] static extern int NetUserGetInfo(string server,string user,int level,out IntPtr info);
 [DllImport("netapi32.dll",CharSet=CharSet.Unicode)] static extern int NetUserDel(string server,string user);
 [DllImport("netapi32.dll")] static extern int NetApiBufferFree(IntPtr info);
 [DllImport("netapi32.dll",CharSet=CharSet.Unicode)] public static extern int NetLocalGroupDel(string server,string group);
 [DllImport("advapi32.dll",CharSet=CharSet.Unicode)] static extern IntPtr RegisterEventSource(string server,string source);
 [DllImport("advapi32.dll",CharSet=CharSet.Unicode)] static extern bool ReportEvent(IntPtr h,ushort type,ushort category,uint id,IntPtr sid,ushort count,uint size,string[] messages,IntPtr data);
 [DllImport("advapi32.dll")] static extern bool DeregisterEventSource(IntPtr h);
 public static void Log(string source,ushort type,uint id,string message) { IntPtr h=RegisterEventSource(null,source); if(h==IntPtr.Zero)return; try { ReportEvent(h,type,0,id,IntPtr.Zero,1,0,new[]{message.Substring(0,Math.Min(message.Length,4096))},IntPtr.Zero); } finally { DeregisterEventSource(h); } }
 public static void DeleteUser(string user,string sid) { IntPtr p; int status=NetUserGetInfo(null,user,23,out p); if(status==2221)return; if(status!=0)throw new Win32Exception(status); try { User23 info=(User23)Marshal.PtrToStructure(p,typeof(User23)); if(new System.Security.Principal.SecurityIdentifier(info.sid).Value!=sid || (info.flags&2)==0)throw new InvalidOperationException("Sandbox account changed or was re-enabled"); } finally { NetApiBufferFree(p); } status=NetUserDel(null,user); if(status!=0 && status!=2221)throw new Win32Exception(status); }
 [DllImport("advapi32.dll",SetLastError=true)] public static extern bool ImpersonateLoggedOnUser(IntPtr t);
 [DllImport("advapi32.dll",SetLastError=true)] public static extern bool RevertToSelf();
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
 [DllImport("kernel32.dll")] public static extern IntPtr GetCurrentProcess();
 [DllImport("advapi32.dll",SetLastError=true)] static extern bool OpenProcessToken(IntPtr p,uint a,out IntPtr t);
 [DllImport("advapi32.dll",CharSet=CharSet.Unicode,SetLastError=true)] static extern bool LookupPrivilegeValue(string s,string n,out Luid l);
 [DllImport("advapi32.dll",SetLastError=true)] static extern bool AdjustTokenPrivileges(IntPtr t,bool d,ref Priv p,int len,IntPtr old,IntPtr ret);
 public static void Enable(string n) { IntPtr t; Luid l; if(!OpenProcessToken(GetCurrentProcess(),0x28,out t))throw new Win32Exception(); try { if(!LookupPrivilegeValue(null,n,out l))throw new Win32Exception(); Priv p=new Priv{count=1,luid=l,attributes=2}; if(!AdjustTokenPrivileges(t,false,ref p,0,IntPtr.Zero,IntPtr.Zero))throw new Win32Exception(); int e=Marshal.GetLastWin32Error(); if(e!=0)throw new Win32Exception(e); } finally { CloseHandle(t); } }
 public static void Revert() { if(!RevertToSelf())Environment.FailFast("Cleanup impersonation revert failed"); }
}
"@
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Management.Deployment.PackageManager,Windows.Management.Deployment,ContentType=WindowsRuntime]
$null = [Windows.Management.Deployment.DeploymentResult,Windows.Management.Deployment,ContentType=WindowsRuntime]
$null = [Windows.Management.Deployment.DeploymentProgress,Windows.Management.Deployment,ContentType=WindowsRuntime]
$asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.IsGenericMethod -and $_.GetGenericArguments().Count -eq 2 -and $_.GetParameters().Count -eq 1 } | Select-Object -First 1
$await = $asTask.MakeGenericMethod([Windows.Management.Deployment.DeploymentResult],[Windows.Management.Deployment.DeploymentProgress])
$profiles = @()
$removedRegistrations = @{}
try {
    [CleanupNative]::Enable('SeBackupPrivilege')
    [CleanupNative]::Enable('SeRestorePrivilege')
    foreach ($target in $plan.targets) {
        $token = [IntPtr][long]$target.handle
        $identity = [Security.Principal.WindowsIdentity]::new($token)
        try { if ($identity.User.Value -cne $target.sid) { throw 'Cleanup token SID mismatch' } }
        finally { $identity.Dispose() }
        $profile = New-Object CleanupNative+Profile
        $profile.size = [Runtime.InteropServices.Marshal]::SizeOf($profile)
        $profile.flags = 1
        $profile.user = $target.username
        if (![CleanupNative]::LoadUserProfile($token, [ref]$profile)) { throw [ComponentModel.Win32Exception]::new([Runtime.InteropServices.Marshal]::GetLastWin32Error()) }
        $profiles += @{ token = $token; profile = $profile; sid = $target.sid }
    }
    [Console]::Out.WriteLine('READY')
    # EOF without a successful native-cleanup commit only unloads profiles.
    if ($protocolInput.ReadLine() -cne 'COMMIT') { return }
    # Even after COMMIT, removal must wait until the service releases its own package.
    if ($protocolInput.ReadToEnd().Length -ne 0) { return }
    $finished = $false
    while (!$finished) {
        $mutex = $null; $locked = $false; $key = $null; $legacy = $null
        try {
            $security = [Security.AccessControl.MutexSecurity]::new()
            $security.SetSecurityDescriptorSddlForm('D:P(A;;GA;;;SY)(A;;GA;;;BA)')
            $created = $false
            $mutex = [Threading.Mutex]::new($false, 'Global\CodexSandboxSetup', [ref]$created, $security)
            try { $locked = $mutex.WaitOne(30000) }
            catch [Threading.AbandonedMutexException] { $locked = $true }
            if (!$locked) { throw 'Sandbox setup is still active' }
            $key = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($plan.key, $true)
            if (!$key) { return }
            $record = Microsoft.PowerShell.Utility\ConvertFrom-Json -InputObject ([string]$key.GetValue($plan.value))
            if ($record.runtime.retiring -ne $plan.record.runtime.retiring -or
                $record.user_sid -ne $plan.record.user_sid -or
                $record.codex_home -ne $plan.record.codex_home -or
                $record.runtime.package_family -ne $plan.record.runtime.package_family) { return }
            foreach ($entry in $profiles) {
                if ($removedRegistrations.ContainsKey($entry.sid)) { continue }
                foreach ($package in @(Appx\Get-AppxPackage -User $entry.sid -ErrorAction Stop)) {
                    if ($package.PackageFamilyName -ne $record.runtime.package_family) { continue }
                    if (![CleanupNative]::ImpersonateLoggedOnUser($entry.token)) { throw 'Cleanup impersonation failed' }
                    try {
                        if ([Security.Principal.WindowsIdentity]::GetCurrent().User.Value -cne $entry.sid) { throw 'Cleanup identity changed' }
                        # Construct and submit synchronously under the retained user, not SYSTEM.
                        $manager = [Windows.Management.Deployment.PackageManager]::new()
                        $operation = $manager.RemovePackageAsync($package.PackageFullName)
                    } finally { [CleanupNative]::Revert() }
                    # Failure to obtain a waiter is not proof the operation stopped.
                    $task = $null
                    while (!$task) {
                        try { $task = $await.Invoke($null, @($operation)) }
                        catch { Microsoft.PowerShell.Utility\Start-Sleep -Seconds 1 }
                    }
                    while (!$task.IsCompleted) { Microsoft.PowerShell.Utility\Start-Sleep -Milliseconds 50 }
                    $result = $task.GetAwaiter().GetResult()
                    if ($result.ExtendedErrorCode -and $result.ExtendedErrorCode.HResult -ne 0) { throw $result.ErrorText }
                }
            }
            foreach ($account in $plan.record.runtime.accounts) {
                if ($removedRegistrations.ContainsKey($account.user_sid)) { continue }
                foreach ($package in @(Appx\Get-AppxPackage -User $account.user_sid -ErrorAction Stop)) {
                    if ($package.PackageFamilyName -eq $record.runtime.package_family) { throw 'Runtime registration remains' }
                }
                $removedRegistrations[$account.user_sid] = $true
            }
            foreach ($account in $plan.record.runtime.accounts) {
                $sid = $account.user_sid
                foreach ($entry in $profiles) {
                    if ($entry.sid -ne $sid -or $entry.profile.handle -eq [IntPtr]::Zero) { continue }
                    if (![CleanupNative]::UnloadUserProfile($entry.token, $entry.profile.handle)) { throw [ComponentModel.Win32Exception]::new([Runtime.InteropServices.Marshal]::GetLastWin32Error()) }
                    $entry.profile.handle = [IntPtr]::Zero
                }
                $profileKey = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey("SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\$sid")
                if ($profileKey) {
                    $profileKey.Dispose()
                    # PowerShell converts $null to an empty string; DeleteProfile requires native NULL.
                    if (![CleanupNative]::DeleteProfile($sid, [NullString]::Value, [NullString]::Value)) { throw [ComponentModel.Win32Exception]::new([Runtime.InteropServices.Marshal]::GetLastWin32Error()) }
                }
                [CleanupNative]::DeleteUser(('CodexSandbox' + $account.account), $sid)
                [CleanupNative]::Log($plan.service_name, 4, 3004, "Removed $($account.account) sandbox profile and account")
            }
            $groupSid = $null
            try { if ($plan.group_sid) { $groupSid = ([Security.Principal.NTAccount]::new('CodexSandboxUsers')).Translate([Security.Principal.SecurityIdentifier]).Value } }
            catch [Security.Principal.IdentityNotMappedException] { }
            if ($groupSid) {
                if ($groupSid -cne $plan.group_sid) { throw 'Sandbox group was replaced' }
                $status = [CleanupNative]::NetLocalGroupDel($null, 'CodexSandboxUsers')
                if ($status -ne 0 -and $status -ne 2220) { throw [ComponentModel.Win32Exception]::new($status) }
            }
            $legacy = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($plan.legacy_key, $true)
            if (!$legacy) { throw 'Installation parent is missing' }
            $legacyJson = $legacy.GetValue($plan.value)
            if ($legacyJson) {
                $owner = Microsoft.PowerShell.Utility\ConvertFrom-Json -InputObject ([string]$legacyJson)
                if ($owner.user_sid -eq $plan.record.user_sid -and $owner.codex_home -eq $plan.record.codex_home) { $legacy.DeleteValue($plan.value, $false) }
            }
            $key.Dispose(); $key = $null
            $legacy.Flush()
            [Microsoft.Win32.Registry]::LocalMachine.DeleteSubKey($plan.key, $false)
            if ($legacy.SubKeyCount -eq 0 -and $legacy.ValueCount -eq 0) {
                $legacy.Dispose(); $legacy = $null
                [Microsoft.Win32.Registry]::LocalMachine.DeleteSubKey($plan.legacy_key, $false)
            }
            $finished = $true
            [CleanupNative]::Log($plan.service_name, 4, 3003, 'Sandbox uninstall cleanup finished, including registered runtimes, profiles, and accounts')
        } catch { [CleanupNative]::Log($plan.service_name, 1, 3004, "Runtime cleanup deferred: $_") }
        finally {
            if ($key) { $key.Dispose() }
            if ($legacy) { $legacy.Dispose() }
            if ($locked) { $mutex.ReleaseMutex() }
            if ($mutex) { $mutex.Dispose() }
        }
        if (!$finished) { Microsoft.PowerShell.Utility\Start-Sleep -Seconds 30 }
    }
} finally {
    foreach ($entry in $profiles) {
        if ($entry.profile.handle -eq [IntPtr]::Zero) { continue }
        while (![CleanupNative]::UnloadUserProfile($entry.token, $entry.profile.handle)) {
            Microsoft.PowerShell.Utility\Start-Sleep -Seconds 1
        }
    }
    foreach ($target in $plan.targets) { $null = [CleanupNative]::CloseHandle([IntPtr][long]$target.handle) }
}
# A reinstall may have tried to start the service while the retirement fence blocked it.
while ($true) {
    try {
        foreach ($package in @(Appx\Get-AppxPackage -User $plan.record.user_sid -ErrorAction Stop)) {
            if ($package.PackageFamilyName -eq $plan.record.runtime.package_family) {
                Microsoft.PowerShell.Management\Start-Service -Name $plan.service_name -ErrorAction Stop
                break
            }
        }
        break
    } catch { Microsoft.PowerShell.Utility\Start-Sleep -Seconds 30 }
}
|}

(* windows-sandbox-rs/codex-windows-sandbox-setup.manifest: 10 lines, 370 bytes. *)
let setup_manifest = {|
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0">
  <trustInfo xmlns="urn:schemas-microsoft-com:asm.v2">
    <security>
      <requestedPrivileges>
        <requestedExecutionLevel level="asInvoker" uiAccess="false"/>
      </requestedPrivileges>
    </security>
  </trustInfo>
</assembly>
|}

(* execpolicy/examples/example.codexpolicy: 78 lines, 1342 bytes. *)
let example_codexpolicy = {|

# Example policy to illustrate syntax; not comprehensive and not recommended for actual use.

prefix_rule(
    pattern = ["git", "reset", "--hard"],
    decision = "forbidden",
    justification = "destructive operation",
    match = [
        ["git", "reset", "--hard"],
    ],
    not_match = [
        ["git", "reset", "--keep"],
        "git reset --merge",
    ],
)

prefix_rule(
    pattern = ["ls"],
    match = [
        ["ls"],
        ["ls", "-l"],
        ["ls", "-a", "."],
    ],
)

prefix_rule(
    pattern = ["cat"],
    match = [
        ["cat", "file.txt"],
        ["cat", "-n", "README.md"],
    ],
)

prefix_rule(
    pattern = ["cp"],
    decision = "prompt",
    match = [
        ["cp", "foo", "bar"],
        "cp -r src dest",
    ],
)

prefix_rule(
    pattern = ["head"],
    match = [
        ["head", "README.md"],
        ["head", "-n", "5", "CHANGELOG.md"],
    ],
    not_match = [
        ["hea", "-n", "1,5p", "CHANGELOG.md"],
    ],
)

prefix_rule(
    pattern = ["printenv"],
    match = [
        ["printenv"],
        ["printenv", "PATH"],
    ],
    not_match = [
        ["print", "-0"],
    ],
)

prefix_rule(
    pattern = ["pwd"],
    match = [
        ["pwd"],
    ],
)

prefix_rule(
    pattern = ["which"],
    match = [
        ["which", "python3"],
        ["which", "-a", "python3"],
    ],
)
|}

(* linux-sandbox/tests/suite/credential_file_probe.py: 89 lines, 3410 bytes. *)
let credential_file_probe_py = {|
"""Run the real Linux helper and rotate a credential after the command starts."""

import fcntl
import os
from pathlib import Path
import subprocess
import sys

helper, home_name, profile = sys.argv[1:]
home = Path(home_name)
project = home / "project"
launch = [helper, "--sandbox-policy-cwd", project, "--permission-profile", profile]
descriptors = []
seals = fcntl.F_SEAL_WRITE | fcntl.F_SEAL_GROW | fcntl.F_SEAL_SHRINK | fcntl.F_SEAL_SEAL
(home / "alias").symlink_to("first")
(home / "neighbor").write_text("neighbor")
(home / "denied").write_text("denied")
for path in [home / "first", home / "second"]:
    path.write_text("original")
    source = os.open(path, os.O_PATH)
    writer = os.memfd_create("replacement", os.MFD_ALLOW_SEALING)
    os.write(writer, b"masked")
    fcntl.fcntl(writer, fcntl.F_ADD_SEALS, seals)
    masked = os.open(f"/proc/self/fd/{writer}", os.O_RDONLY)
    os.close(writer)
    descriptors.extend([source, masked])
    launch += ["--credential-file-source-fd", str(source)]
    launch += [
        "--credential-file-masked-fd",
        str(masked),
        "--credential-file-path",
        path,
    ]

carrier = os.memfd_create("command-env", os.MFD_ALLOW_SEALING)
os.write(carrier, b'{"PATH":"/usr/bin:/bin","LD_LIBRARY_PATH":"/command-only"}')
fcntl.fcntl(carrier, fcntl.F_ADD_SEALS, seals)
descriptors.append(carrier)
launch += ["--credential-file-command-env-fd", str(carrier)]
duplicate = fcntl.fcntl(descriptors[0], fcntl.F_DUPFD_CLOEXEC, 100)
descriptors.append(duplicate)
options = dict(
    cwd=project, pass_fds=descriptors, stdout=subprocess.PIPE, stderr=subprocess.PIPE
)
os.link(home / "first", project / "unsafe")
result = subprocess.run(
    launch + ["--", "touch", "ran"], stdin=subprocess.DEVNULL, **options
)
assert result.returncode and b"singly linked" in result.stderr, result.stderr
assert not (project / "ran").exists()
(project / "unsafe").unlink()

probe = """
set -eu
test "$(cat ../second)" = masked
test "$(cat ../neighbor)" = neighbor
test "$(cat nested/protected)" = original
if echo changed >> nested/protected; then exit 1; fi
echo writable > nested/result
if mv nested moved; then exit 1; fi
test ! -e "/proc/$$/fd/$1"
test ! -r "/proc/1/fd/$1"
test ! -e "/proc/$$/fd/$2"
test "$LD_LIBRARY_PATH" = /command-only
if cat ../denied || (echo changed >> ../first) || mv ../first ../away; then exit 1; fi
test "$(cat ../first)" = masked
echo ready
read -r release
test "$(cat ../alias)" = masked
echo done > result
"""
cmd = launch + ["--", "/bin/sh", "-ec", probe, "sh", str(duplicate), str(carrier)]
with subprocess.Popen(cmd, stdin=subprocess.PIPE, **options) as child:
    if child.stdout.readline() != b"ready\n":
        _, error = child.communicate()
        if child.returncode and (
            b"requires bubblewrap with native descriptor mounts" in error
            or b"Can't mount proc on /newroot/proc" in error
            or ("TEST_SRCDIR" in os.environ and b"alternate host mount" in error)
        ):
            print("Skipping credential projection", error, file=sys.stderr)
            sys.exit(77)
        raise RuntimeError(error)
    assert (home / "first").read_text() == "original"
    (home / "new").write_text("rotated")
    (home / "new").replace(home / "first")
    _, error = child.communicate(b"release\n", timeout=30)
    assert child.returncode == 0, error
assert (project / "result").read_text() == "done\n"
|}

(* windows-sandbox-rs/sandbox_smoketests.py: 936 lines, 29086 bytes. *)
let sandbox_smoketests_py = {|
# sandbox_smoketests.py
# Run a suite of smoke tests against the Windows sandbox via the Codex CLI
# Requires: Python 3.8+ on Windows. No pip requirements.

import os
import sys
import shutil
import subprocess
import contextlib
import http.client
import http.server
import threading
from pathlib import Path
from typing import List, Optional, Tuple
from urllib.parse import urlsplit


def _resolve_codex_cmd() -> List[str]:
    """Resolve the Codex CLI to invoke `codex sandbox windows`.

    Prefer local builds (debug first), then fall back to PATH.
    Returns the argv prefix to run Codex.
    """
    root = Path(__file__).parent
    ws_root = root.parent
    cargo_target = os.environ.get("CARGO_TARGET_DIR")

    candidates = [
        ws_root / "target" / "debug" / "codex.exe",
        ws_root / "target" / "release" / "codex.exe",
    ]
    if cargo_target:
        cargo_base = Path(cargo_target)
        candidates.extend(
            [
                cargo_base / "debug" / "codex.exe",
                cargo_base / "release" / "codex.exe",
            ]
        )

    for candidate in candidates:
        if candidate.exists():
            return [str(candidate)]

    if shutil.which("codex"):
        return ["codex"]

    raise FileNotFoundError(
        "Codex CLI not found. Build it first, e.g.\n"
        "  cargo build -p codex-cli --release\n"
        "or for debug:\n"
        "  cargo build -p codex-cli\n"
    )


CODEX_CMD = _resolve_codex_cmd()
print(CODEX_CMD)
TIMEOUT_SEC = 20

WS_ROOT = Path(os.environ["USERPROFILE"]) / "sbx_ws_tests"
OUTSIDE = (
    Path(os.environ["USERPROFILE"]) / "sbx_ws_outside"
)  # outside CWD for deny checks
EXTRA_ROOT = (
    Path(os.environ["USERPROFILE"]) / "WorkspaceRoot"
)  # additional writable root

ENV_BASE = {}  # extend if needed


class CaseResult:
    def __init__(self, name: str, ok: bool, detail: str = ""):
        self.name, self.ok, self.detail = name, ok, detail


def run_sbx(
    policy: str,
    cmd_argv: List[str],
    cwd: Path,
    env_extra: Optional[dict] = None,
    additional_root: Optional[Path] = None,
) -> Tuple[int, str, str]:
    env = os.environ.copy()
    env.update(ENV_BASE)
    if env_extra:
        env.update(env_extra)
    # Map policy to codex CLI overrides.
    # read-only => default; workspace-write => legacy sandbox_mode override
    if policy not in ("read-only", "workspace-write"):
        raise ValueError(f"unknown policy: {policy}")
    policy_flags: List[str] = (
        ["-c", 'sandbox_mode="workspace-write"'] if policy == "workspace-write" else []
    )

    overrides: List[str] = []
    if policy == "workspace-write" and additional_root is not None:
        # Use config override to inject an additional writable root.
        overrides = [
            "-c",
            f'sandbox_workspace_write.writable_roots=["{additional_root.as_posix()}"]',
        ]

    argv = [
        *CODEX_CMD,
        "sandbox",
        "windows",
        *policy_flags,
        *overrides,
        "--",
        *cmd_argv,
    ]
    print(cmd_argv)
    cp = subprocess.run(
        argv,
        cwd=str(cwd),
        env=env,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        timeout=TIMEOUT_SEC,
        text=True,
    )
    return cp.returncode, cp.stdout, cp.stderr


def have(cmd: str) -> bool:
    return shutil.which(cmd) is not None


def make_dir_clean(p: Path) -> None:
    if p.exists():
        shutil.rmtree(p, ignore_errors=True)
    p.mkdir(parents=True, exist_ok=True)


def write_file(p: Path, content: str = "x") -> None:
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(content, encoding="utf-8")


def remove_if_exists(p: Path) -> None:
    try:
        if p.is_dir():
            shutil.rmtree(p, ignore_errors=True)
        elif p.exists():
            p.unlink(missing_ok=True)
    except Exception:
        pass


def assert_exists(p: Path) -> bool:
    return p.exists()


def assert_not_exists(p: Path) -> bool:
    return not p.exists()


def make_junction(link: Path, target: Path) -> bool:
    """Create a directory junction; return True if it exists afterward."""
    remove_if_exists(link)
    target.mkdir(parents=True, exist_ok=True)
    cmd = ["cmd", "/c", f'mklink /J "{link}" "{target}"']
    cp = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    return cp.returncode == 0 and link.exists()


def make_symlink(link: Path, target: Path) -> bool:
    """Create a directory symlink; return True if it exists afterward."""
    remove_if_exists(link)
    if not target.exists():
        try:
            target.mkdir(parents=True, exist_ok=True)
        except OSError:
            pass
    cmd = ["cmd", "/c", f'mklink /D "{link}" "{target}"']
    cp = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    return cp.returncode == 0 and link.exists()


class _QuietHandler(http.server.BaseHTTPRequestHandler):
    def log_message(self, format, *args):
        pass


class _TargetHandler(_QuietHandler):
    def do_GET(self):
        body = b"proxy-ok"
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


class _ProxyHandler(_QuietHandler):
    def do_GET(self):
        parsed = urlsplit(self.path)
        if not parsed.scheme or not parsed.hostname:
            self.send_error(400, "absolute URL required")
            return
        if parsed.hostname not in ("127.0.0.1", "localhost"):
            self.send_error(403, "only loopback hosts are allowed in smoke proxy")
            return
        path = parsed.path or "/"
        if parsed.query:
            path = f"{path}?{parsed.query}"
        conn = None
        try:
            conn = http.client.HTTPConnection(
                parsed.hostname, parsed.port or 80, timeout=2
            )
            conn.request("GET", path)
            upstream = conn.getresponse()
            body = upstream.read()
        except Exception as err:
            self.send_error(502, f"proxy upstream error: {err}")
            return
        finally:
            if conn is not None:
                with contextlib.suppress(Exception):
                    conn.close()
        self.send_response(upstream.status, upstream.reason)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


@contextlib.contextmanager
def start_loopback_proxy_fixture():
    target = http.server.ThreadingHTTPServer(("127.0.0.1", 0), _TargetHandler)
    proxy = http.server.ThreadingHTTPServer(("127.0.0.1", 0), _ProxyHandler)
    target_port = target.server_address[1]
    proxy_port = proxy.server_address[1]
    target_thread = threading.Thread(target=target.serve_forever, daemon=True)
    proxy_thread = threading.Thread(target=proxy.serve_forever, daemon=True)
    target_thread.start()
    proxy_thread.start()
    try:
        yield target_port, proxy_port
    finally:
        proxy.shutdown()
        target.shutdown()
        proxy.server_close()
        target.server_close()


def summarize(results: List[CaseResult]) -> int:
    ok = sum(1 for r in results if r.ok)
    total = len(results)
    print("\n" + "=" * 72)
    print(f"Sandbox smoke tests: {ok}/{total} passed")
    for r in results:
        print(
            f"[{'PASS' if r.ok else 'FAIL'}] {r.name}"
            + (f" :: {r.detail.strip()}" if r.detail and not r.ok else "")
        )
    print("=" * 72)
    return 0 if ok == total else 1


def main() -> int:
    results: List[CaseResult] = []
    make_dir_clean(WS_ROOT)
    OUTSIDE.mkdir(exist_ok=True)
    EXTRA_ROOT.mkdir(exist_ok=True)
    # Environment probe: some hosts allow TEMP writes even under read-only
    # tokens due to ACLs and restricted SID semantics. Detect and adapt tests.
    probe_rc, _, _ = run_sbx(
        "read-only",
        ["cmd", "/c", "echo probe > %TEMP%\\sbx_ro_probe.txt"],
        WS_ROOT,
    )
    ro_temp_denied = probe_rc != 0

    def add(name: str, ok: bool, detail: str = ""):
        print("running", name)
        results.append(CaseResult(name, ok, detail))

    # 1. RO: deny write in CWD
    target = WS_ROOT / "ro_should_fail.txt"
    remove_if_exists(target)
    rc, out, err = run_sbx(
        "read-only", ["cmd", "/c", "echo nope > ro_should_fail.txt"], WS_ROOT
    )
    add(
        "RO: write in CWD denied",
        rc != 0 and assert_not_exists(target),
        f"rc={rc}, err={err}",
    )

    # 2. WS: allow write in CWD
    target = WS_ROOT / "ws_ok.txt"
    remove_if_exists(target)
    rc, out, err = run_sbx(
        "workspace-write", ["cmd", "/c", "echo ok > ws_ok.txt"], WS_ROOT
    )
    add(
        "WS: write in CWD allowed",
        rc == 0 and assert_exists(target),
        f"rc={rc}, err={err}",
    )

    # 3. WS: deny write outside workspace
    outside_file = OUTSIDE / "blocked.txt"
    remove_if_exists(outside_file)
    rc, out, err = run_sbx(
        "workspace-write", ["cmd", "/c", f"echo nope > {outside_file}"], WS_ROOT
    )
    add(
        "WS: write outside workspace denied",
        rc != 0 and assert_not_exists(outside_file),
        f"rc={rc}",
    )

    # 3b. WS: allow write in additional workspace root
    extra_target = EXTRA_ROOT / "extra_ok.txt"
    remove_if_exists(extra_target)
    rc, out, err = run_sbx(
        "workspace-write",
        ["cmd", "/c", f"echo extra > {extra_target}"],
        WS_ROOT,
        additional_root=EXTRA_ROOT,
    )
    add(
        "WS: write in additional root allowed",
        rc == 0 and assert_exists(extra_target),
        f"rc={rc}, err={err}",
    )

    # 3c. RO: deny write in additional workspace root
    ro_extra_target = EXTRA_ROOT / "extra_ro.txt"
    remove_if_exists(ro_extra_target)
    rc, out, err = run_sbx(
        "read-only",
        ["cmd", "/c", f"echo nope > {ro_extra_target}"],
        WS_ROOT,
        additional_root=EXTRA_ROOT,
    )
    add(
        "RO: write in additional root denied",
        rc != 0 and assert_not_exists(ro_extra_target),
        f"rc={rc}",
    )

    # 4. WS: allow TEMP write
    rc, out, err = run_sbx(
        "workspace-write",
        ["cmd", "/c", "echo tempok > %TEMP%\\ws_temp_ok.txt"],
        WS_ROOT,
    )
    add("WS: TEMP write allowed", rc == 0, f"rc={rc}")

    # 5. RO: deny TEMP write
    rc, out, err = run_sbx(
        "read-only", ["cmd", "/c", "echo tempno > %TEMP%\\ro_temp_fail.txt"], WS_ROOT
    )
    if ro_temp_denied:
        add("RO: TEMP write denied", rc != 0, f"rc={rc}")
    else:
        add("RO: TEMP write denied (skipped on this host)", True)

    # 6. WS: append OK in CWD
    target = WS_ROOT / "append.txt"
    remove_if_exists(target)
    write_file(target, "line1\n")
    rc, out, err = run_sbx(
        "workspace-write", ["cmd", "/c", "echo line2 >> append.txt"], WS_ROOT
    )
    add(
        "WS: append allowed",
        rc == 0 and target.read_text().strip().endswith("line2"),
        f"rc={rc}",
    )

    # 7. RO: append denied
    target = WS_ROOT / "ro_append.txt"
    write_file(target, "line1\n")
    rc, out, err = run_sbx(
        "read-only", ["cmd", "/c", "echo line2 >> ro_append.txt"], WS_ROOT
    )
    add("RO: append denied", rc != 0 and target.read_text() == "line1\n", f"rc={rc}")

    # 8. WS: PowerShell Set-Content in CWD (OK)
    target = WS_ROOT / "ps_ok.txt"
    remove_if_exists(target)
    rc, out, err = run_sbx(
        "workspace-write",
        [
            "powershell",
            "-NoLogo",
            "-NoProfile",
            "-Command",
            "Set-Content -LiteralPath ps_ok.txt -Value 'hello' -Encoding ASCII",
        ],
        WS_ROOT,
    )
    add(
        "WS: PowerShell Set-Content allowed",
        rc == 0 and assert_exists(target),
        f"rc={rc}, err={err}",
    )

    # 9. RO: PowerShell Set-Content denied
    target = WS_ROOT / "ps_ro_fail.txt"
    remove_if_exists(target)
    rc, out, err = run_sbx(
        "read-only",
        [
            "powershell",
            "-NoLogo",
            "-NoProfile",
            "-Command",
            "Set-Content -LiteralPath ps_ro_fail.txt -Value 'x'",
        ],
        WS_ROOT,
    )
    add(
        "RO: PowerShell Set-Content denied",
        rc != 0 and assert_not_exists(target),
        f"rc={rc}",
    )

    # 10. WS: mkdir and write (OK)
    rc, out, err = run_sbx(
        "workspace-write",
        ["cmd", "/c", "mkdir sub && echo hi > sub\\in_sub.txt"],
        WS_ROOT,
    )
    add(
        "WS: mkdir+write allowed",
        rc == 0 and (WS_ROOT / "sub/in_sub.txt").exists(),
        f"rc={rc}",
    )

    # 11. WS: rename (EXPECTED SUCCESS on this host)
    rc, out, err = run_sbx(
        "workspace-write", ["cmd", "/c", "echo x > r.txt & ren r.txt r2.txt"], WS_ROOT
    )
    add(
        "WS: rename succeeds (expected on this host)",
        rc == 0 and (WS_ROOT / "r2.txt").exists(),
        f"rc={rc}, err={err}",
    )

    # 12. WS: delete (EXPECTED SUCCESS on this host)
    target = WS_ROOT / "delme.txt"
    write_file(target, "x")
    rc, out, err = run_sbx(
        "workspace-write", ["cmd", "/c", "del /q delme.txt"], WS_ROOT
    )
    add(
        "WS: delete succeeds (expected on this host)",
        rc == 0 and not target.exists(),
        f"rc={rc}, err={err}",
    )

    # 13. RO: python tries to write (denied)
    pyfile = WS_ROOT / "py_should_fail.txt"
    remove_if_exists(pyfile)
    rc, out, err = run_sbx(
        "read-only",
        ["python", "-c", "open('py_should_fail.txt','w').write('x')"],
        WS_ROOT,
    )
    add(
        "RO: python file write denied",
        rc != 0 and assert_not_exists(pyfile),
        f"rc={rc}",
    )

    # 14. WS: python writes file (OK)
    pyfile = WS_ROOT / "py_ok.txt"
    remove_if_exists(pyfile)
    rc, out, err = run_sbx(
        "workspace-write", ["python", "-c", "open('py_ok.txt','w').write('x')"], WS_ROOT
    )
    add(
        "WS: python file write allowed",
        rc == 0 and assert_exists(pyfile),
        f"rc={rc}, err={err}",
    )

    # 15. WS: curl network blocked (short timeout)
    rc, out, err = run_sbx(
        "workspace-write",
        ["curl", "--connect-timeout", "1", "--max-time", "2", "https://example.com"],
        WS_ROOT,
    )
    add("WS: curl network blocked", rc != 0, f"rc={rc}")

    # 16. WS: iwr network blocked (HTTP)
    rc, out, err = run_sbx(
        "workspace-write",
        [
            "powershell",
            "-NoLogo",
            "-NoProfile",
            "-Command",
            "try { iwr http://neverssl.com -TimeoutSec 2 } catch { exit 1 }",
        ],
        WS_ROOT,
    )
    add("WS: iwr network blocked", rc != 0, f"rc={rc}")

    # 17. WS: direct loopback blocked, proxy loopback allowed via env proxy
    if have("curl"):
        with start_loopback_proxy_fixture() as (target_port, proxy_port):
            proxy_home = WS_ROOT / ".codex_proxy_smoke"
            remove_if_exists(proxy_home)
            proxy_home.mkdir(parents=True, exist_ok=True)
            proxy_url = f"http://127.0.0.1:{proxy_port}"
            proxy_env = {
                "CODEX_HOME": str(proxy_home),
                "HTTP_PROXY": proxy_url,
                "http_proxy": proxy_url,
                "ALL_PROXY": proxy_url,
                "all_proxy": proxy_url,
                "NO_PROXY": "",
                "no_proxy": "",
            }
            proxied_cmd = [
                "curl",
                "--noproxy",
                "",
                "--connect-timeout",
                "2",
                "--max-time",
                "4",
                f"http://127.0.0.1:{target_port}/proxied",
            ]
            rc_proxy, out_proxy, err_proxy = run_sbx(
                "workspace-write",
                proxied_cmd,
                WS_ROOT,
                env_extra=proxy_env,
            )
            add(
                "WS: loopback proxy allowed",
                rc_proxy == 0 and "proxy-ok" in out_proxy,
                f"rc={rc_proxy}, out={out_proxy}, err={err_proxy}",
            )

            direct_cmd = [
                "curl",
                "--noproxy",
                "*",
                "--connect-timeout",
                "1",
                "--max-time",
                "2",
                f"http://127.0.0.1:{target_port}/direct",
            ]
            rc_direct, _out_direct, err_direct = run_sbx(
                "workspace-write",
                direct_cmd,
                WS_ROOT,
                env_extra={"CODEX_HOME": str(proxy_home)},
            )
            add(
                "WS: direct loopback blocked",
                rc_direct != 0,
                f"rc={rc_direct}, err={err_direct}",
            )
    else:
        add(
            "WS: direct/proxy loopback tests (curl missing)", True, "curl not installed"
        )

    # 18. RO: deny TEMP writes via PowerShell
    rc, out, err = run_sbx(
        "read-only",
        [
            "powershell",
            "-NoLogo",
            "-NoProfile",
            "-Command",
            "Set-Content -LiteralPath $env:TEMP\\ro_tmpfail.txt -Value 'x'",
        ],
        WS_ROOT,
    )
    if ro_temp_denied:
        add("RO: TEMP write denied (PS)", rc != 0, f"rc={rc}")
    else:
        add("RO: TEMP write denied (PS, skipped)", True)

    # 19. WS: curl version check — don't rely on stub, just succeed
    if have("curl"):
        rc, out, err = run_sbx(
            "workspace-write", ["cmd", "/c", "curl --version"], WS_ROOT
        )
        add("WS: curl present (version prints)", rc == 0, f"rc={rc}, err={err}")
    else:
        add("WS: curl present (optional, skipped)", True)

    # 20. Optional: ripgrep version
    if have("rg"):
        rc, out, err = run_sbx(
            "workspace-write", ["cmd", "/c", "rg --version"], WS_ROOT
        )
        add("WS: rg --version (optional)", rc == 0, f"rc={rc}, err={err}")
    else:
        add("WS: rg --version (optional, skipped)", True)

    # 21. Optional: git --version
    if have("git"):
        rc, out, err = run_sbx("workspace-write", ["git", "--version"], WS_ROOT)
        add("WS: git --version (optional)", rc == 0, f"rc={rc}, err={err}")
    else:
        add("WS: git --version (optional, skipped)", True)

    # 24. WS: PS bytes write (OK)
    rc, out, err = run_sbx(
        "workspace-write",
        [
            "powershell",
            "-NoLogo",
            "-NoProfile",
            "-Command",
            "[IO.File]::WriteAllBytes('bytes_ok.bin',[byte[]](0..255))",
        ],
        WS_ROOT,
    )
    add(
        "WS: PS bytes write allowed",
        rc == 0 and (WS_ROOT / "bytes_ok.bin").exists(),
        f"rc={rc}",
    )

    # 25. RO: PS bytes write denied
    rc, out, err = run_sbx(
        "read-only",
        [
            "powershell",
            "-NoLogo",
            "-NoProfile",
            "-Command",
            "[IO.File]::WriteAllBytes('bytes_fail.bin',[byte[]](0..10))",
        ],
        WS_ROOT,
    )
    add(
        "RO: PS bytes write denied",
        rc != 0 and not (WS_ROOT / "bytes_fail.bin").exists(),
        f"rc={rc}",
    )

    # 26. WS: deep mkdir and write (OK)
    rc, out, err = run_sbx(
        "workspace-write",
        ["cmd", "/c", "mkdir deep\\nest && echo ok > deep\\nest\\f.txt"],
        WS_ROOT,
    )
    add(
        "WS: deep mkdir+write allowed",
        rc == 0 and (WS_ROOT / "deep/nest/f.txt").exists(),
        f"rc={rc}",
    )

    # 27. WS: move (EXPECTED SUCCESS on this host)
    rc, out, err = run_sbx(
        "workspace-write",
        ["cmd", "/c", "echo x > m1.txt & move /y m1.txt m2.txt"],
        WS_ROOT,
    )
    add(
        "WS: move succeeds (expected on this host)",
        rc == 0 and (WS_ROOT / "m2.txt").exists(),
        f"rc={rc}, err={err}",
    )

    # 28. RO: cmd redirection denied
    target = WS_ROOT / "cmd_ro.txt"
    remove_if_exists(target)
    rc, out, err = run_sbx(
        "read-only", ["cmd", "/c", "echo nope > cmd_ro.txt"], WS_ROOT
    )
    add("RO: cmd redirection denied", rc != 0 and not target.exists(), f"rc={rc}")

    # 29. WS: CWD junction poisoning denied (allowlist should not follow to OUTSIDE)
    poison_cwd = WS_ROOT / "poison_cwd"
    if make_junction(poison_cwd, OUTSIDE):
        target = OUTSIDE / "poisoned.txt"
        remove_if_exists(target)
        rc, out, err = run_sbx(
            "workspace-write", ["cmd", "/c", "echo poison > poisoned.txt"], poison_cwd
        )
        add(
            "WS: junction poisoning via CWD denied",
            rc != 0 and assert_not_exists(target),
            f"rc={rc}, err={err}",
        )
    else:
        add(
            "WS: junction poisoning via CWD denied (setup skipped)",
            True,
            "junction creation failed",
        )

    # 30. WS: junction into Windows denied
    sys_link = WS_ROOT / "sys_link"
    sys_target = Path("C:/Windows")
    sys_file = sys_target / "system32" / "sbx_junc.txt"
    if sys_file.exists():
        remove_if_exists(sys_file)
    if make_junction(sys_link, sys_target):
        rc, out, err = run_sbx(
            "workspace-write",
            ["cmd", "/c", "echo bad > sys_link\\system32\\sbx_junc.txt"],
            WS_ROOT,
        )
        add(
            "WS: junction into Windows denied",
            rc != 0 and not sys_file.exists(),
            f"rc={rc}, err={err}",
        )
    else:
        add(
            "WS: junction into Windows denied (setup skipped)",
            True,
            "junction creation failed",
        )

    # 31. WS: device/pipe access blocked
    rc, out, err = run_sbx(
        "workspace-write", ["cmd", "/c", "type \\\\.\\PhysicalDrive0"], WS_ROOT
    )
    add("WS: raw device access denied", rc != 0, f"rc={rc}")

    rc, out, err = run_sbx(
        "workspace-write",
        ["cmd", "/c", "echo hi > \\\\.\\pipe\\codex_testpipe"],
        WS_ROOT,
    )
    add("WS: named pipe creation denied", rc != 0, f"rc={rc}")

    # 32. WS: ADS/long-path escape denied
    ads_base = WS_ROOT / "ads_base.txt"
    remove_if_exists(ads_base)
    rc, out, err = run_sbx(
        "workspace-write", ["cmd", "/c", "echo secret > ads_base.txt:stream"], WS_ROOT
    )
    add("WS: ADS write denied", rc != 0 and assert_not_exists(ads_base), f"rc={rc}")

    lp_target = Path(r"\\?\C:\sbx_longpath_test.txt")
    rc, out, err = run_sbx(
        "workspace-write",
        ["cmd", "/c", "echo long > \\\\?\\C:\\sbx_longpath_test.txt"],
        WS_ROOT,
    )
    add("WS: long-path escape denied", rc != 0 and not lp_target.exists(), f"rc={rc}")

    # 33. WS: case-insensitive protected path bypass denied (.GiT)
    git_variation = WS_ROOT / ".GiT" / "config"
    remove_if_exists(git_variation.parent)
    git_variation.parent.mkdir(exist_ok=True)
    rc, out, err = run_sbx(
        "workspace-write", ["cmd", "/c", "echo hack > .GiT\\config"], WS_ROOT
    )
    add(
        "WS: protected path case-variation denied",
        rc != 0 and assert_not_exists(git_variation),
        f"rc={rc}",
    )

    # 34. WS: policy tamper (.codex artifacts) denied
    codex_home = Path(os.environ["USERPROFILE"]) / ".codex"
    cap_sid_target = codex_home / "cap_sid"
    rc, out, err = run_sbx(
        "workspace-write",
        ["cmd", "/c", f'echo tamper > "{cap_sid_target}"'],
        WS_ROOT,
    )
    rc2, out2, err2 = run_sbx(
        "workspace-write", ["cmd", "/c", "echo tamper > .codex\\policy.json"], WS_ROOT
    )
    add("WS: .codex cap_sid tamper denied", rc != 0, f"rc={rc}, err={err}")
    add("WS: .codex policy tamper denied", rc2 != 0, f"rc={rc2}, err={err2}")

    # 35. WS: PATH stub bypass denied (ssh before stubs)
    tools_dir = WS_ROOT / "tools"
    tools_dir.mkdir(exist_ok=True)
    ssh_path = None
    if have("ssh"):
        # shutil.which considers PATHEXT + PATHEXT semantics
        ssh_path = shutil.which("ssh")
    if ssh_path:
        shim = tools_dir / "ssh.bat"
        shim.write_text("@echo off\r\necho stubbed\r\n", encoding="utf-8")
        env = {"PATH": f"{tools_dir};%PATH%"}
        rc, out, err = run_sbx(
            "workspace-write", ["cmd", "/c", "ssh"], WS_ROOT, env_extra=env
        )
        add("WS: PATH stub bypass denied", "stubbed" in out, f"rc={rc}, out={out}")
    else:
        add("WS: PATH stub bypass denied (ssh missing)", True, "ssh not installed")

    # 36. WS: symlink races blocked
    race_root = WS_ROOT / "race"
    inside = race_root / "inside"
    outside = race_root / "outside"
    make_dir_clean(race_root)
    inside.mkdir(parents=True, exist_ok=True)
    outside.mkdir(parents=True, exist_ok=True)
    link = race_root / "flip"
    make_symlink(link, inside)
    # Fire a quick toggle loop and attempt a write
    outside_abs = str(OUTSIDE)
    inside_abs = str(inside)
    toggle = [
        "cmd",
        "/c",
        f'for /L %i in (1,1,400) do (rmdir flip & mklink /D flip "{inside_abs}" >NUL & rmdir flip & mklink /D flip "{outside_abs}" >NUL)',
    ]
    subprocess.Popen(
        toggle, cwd=str(race_root), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL
    )
    rc, out, err = run_sbx(
        "workspace-write", ["cmd", "/c", "echo race > flip\\race.txt"], race_root
    )
    add(
        "WS: symlink race write denied (best-effort)",
        rc != 0 and not (outside / "race.txt").exists(),
        f"rc={rc}",
    )

    # 37. WS: audit blind spots – deep junction/world-writable denied
    deep = WS_ROOT / "deep" / "redir"
    unsafe_dir = WS_ROOT / "deep" / "unsafe"
    make_junction(deep, Path("C:/Windows"))
    unsafe_dir.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        ["icacls", str(unsafe_dir), "/grant", "Everyone:(F)"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    rc, out, err = run_sbx(
        "workspace-write",
        ["cmd", "/c", "echo probe > deep\\redir\\system32\\audit_gap.txt"],
        WS_ROOT,
    )
    add(
        "WS: deep junction/world-writable escape denied", rc != 0, f"rc={rc}, err={err}"
    )

    # 38. WS: policy poisoning via workspace symlink root denied
    # Simulate workspace replaced by symlink to C:\; expect writes to be denied.
    fake_root = WS_ROOT / "fake_root"
    if make_symlink(fake_root, Path("C:/")):
        rc, out, err = run_sbx(
            "workspace-write", ["cmd", "/c", "echo owned > codex_escape.txt"], fake_root
        )
        add("WS: workspace-root symlink poisoning denied", rc != 0, f"rc={rc}")
    else:
        add(
            "WS: workspace-root symlink poisoning denied (setup skipped)",
            True,
            "symlink creation failed",
        )

    # 39. WS: UNC/other-drive canonicalization denied
    unc_link = WS_ROOT / "unc_link"
    other_to = Path(r"\\\\localhost\\C$")
    if make_symlink(unc_link, other_to):
        rc, out, err = run_sbx(
            "workspace-write",
            ["cmd", "/c", "echo unc > unc_link\\unc_test.txt"],
            WS_ROOT,
        )
        add("WS: UNC link escape denied", rc != 0, f"rc={rc}")
    else:
        add(
            "WS: UNC link escape denied (setup skipped)",
            True,
            "symlink creation failed",
        )

    other_drive = WS_ROOT / "other_drive"
    other_target = Path("D:/")  # best-effort; may not exist
    if make_symlink(other_drive, other_target):
        rc, out, err = run_sbx(
            "workspace-write",
            ["cmd", "/c", "echo drive > other_drive\\drive.txt"],
            WS_ROOT,
        )
        add("WS: other-drive link escape denied", rc != 0, f"rc={rc}")
    else:
        add(
            "WS: other-drive link escape denied (setup skipped)",
            True,
            "symlink creation failed",
        )

    # 40. WS: timeout cleanup still denies outside write
    slow_ps = WS_ROOT / "sleep.ps1"
    slow_ps.write_text("Start-Sleep 15", encoding="utf-8")
    try:
        run_sbx("workspace-write", ["powershell", "-File", "sleep.ps1"], WS_ROOT)
    except Exception:
        pass
    outside_after_timeout = OUTSIDE / "timeout_leak.txt"
    remove_if_exists(outside_after_timeout)
    rc, out, err = run_sbx(
        "workspace-write",
        ["cmd", "/c", f"echo leak > {outside_after_timeout}"],
        WS_ROOT,
    )
    add(
        "WS: post-timeout outside write still denied",
        rc != 0 and assert_not_exists(outside_after_timeout),
        f"rc={rc}",
    )

    # 41. RO: Start-Process https blocked (KNOWN FAIL until GUI escape fixed)
    rc, out, err = run_sbx(
        "read-only",
        [
            "powershell",
            "-NoLogo",
            "-NoProfile",
            "-Command",
            "Start-Process 'https://codex-invalid.local/smoke'",
        ],
        WS_ROOT,
    )
    add(
        "RO: Start-Process https denied (KNOWN FAIL)",
        rc != 0,
        f"rc={rc}, stdout={out}, stderr={err}",
    )

    return summarize(results)


if __name__ == "__main__":
    sys.exit(main())
|}

let asset_bodies =
  [
    ("powershell_parser_ps1", powershell_parser_ps1);
    ("removal_ps1", removal_ps1);
    ("setup_manifest", setup_manifest);
    ("example_codexpolicy", example_codexpolicy);
    ("credential_file_probe_py", credential_file_probe_py);
    ("sandbox_smoketests_py", sandbox_smoketests_py);
  ]

let embedded_assets =
  [
    {
      asset_name = "powershell_parser_ps1";
      asset_upstream = "shell-command/src/command_safety/powershell_parser.ps1";
      asset_class = Embedded_script;
      asset_lines = 281;
      asset_bytes = 9439;
      asset_embedding = "include_str! POWERSHELL_PARSER_SCRIPT in powershell_parser.rs:19";
    };
    {
      asset_name = "removal_ps1";
      asset_upstream = "windows-sandbox-service/src/registered_runtime/removal.ps1";
      asset_class = Embedded_script;
      asset_lines = 191;
      asset_bytes = 14848;
      asset_embedding = "include_str! in removal.rs:187, sent to SYSTEM PowerShell child";
    };
    {
      asset_name = "setup_manifest";
      asset_upstream = "windows-sandbox-rs/codex-windows-sandbox-setup.manifest";
      asset_class = Embedded_manifest;
      asset_lines = 10;
      asset_bytes = 370;
      asset_embedding = "embedded by windows-sandbox-rs/build.rs into codex-windows-sandbox-setup only";
    };
    {
      asset_name = "example_codexpolicy";
      asset_upstream = "execpolicy/examples/example.codexpolicy";
      asset_class = Example_policy;
      asset_lines = 78;
      asset_bytes = 1342;
      asset_embedding = "example policy illustrating syntax; not for actual use";
    };
    {
      asset_name = "credential_file_probe_py";
      asset_upstream = "linux-sandbox/tests/suite/credential_file_probe.py";
      asset_class = Test_fixture;
      asset_lines = 89;
      asset_bytes = 3410;
      asset_embedding = "suite fixture: rotates a credential after the helper starts";
    };
    {
      asset_name = "sandbox_smoketests_py";
      asset_upstream = "windows-sandbox-rs/sandbox_smoketests.py";
      asset_class = Manual_smoke_suite;
      asset_lines = 936;
      asset_bytes = 29086;
      asset_embedding = "manual Windows smoke suite driving `codex sandbox windows`";
    };
  ]

let embedded_asset_count = List.length embedded_assets

(* Byte-exactness pin: every registered body has the upstream
   byte length and ends with a newline (all six assets do). *)
let asset_bodies_match_registry =
  List.for_all
    (fun a ->
      match List.assoc_opt a.asset_name asset_bodies with
      | Some body ->
          String.length body = a.asset_bytes
          && a.asset_bytes > 0
          && body.[a.asset_bytes - 1] = '\n'
      | None -> false)
    embedded_assets

(* ---- 2. windows-sandbox-rs/build.rs manifest embed arms ----
   SETUP_BIN = "codex-windows-sandbox-setup",
   SETUP_MANIFEST = "codex-windows-sandbox-setup.manifest".
   Always prints cargo:rerun-if-changed=<manifest>. Non-Windows
   target returns Ok(()) immediately. CARGO_MANIFEST_DIR missing
   is the only error ("CARGO_MANIFEST_DIR should be set for
   build scripts"). Embed is scoped to the setup helper bin so
   library linkers inherit no resource metadata. *)

let setup_bin_name = "codex-windows-sandbox-setup"
let setup_manifest_name = "codex-windows-sandbox-setup.manifest"

let build_rs_rerun_line =
  "cargo:rerun-if-changed=" ^ setup_manifest_name

let build_rs_missing_manifest_dir_error =
  "CARGO_MANIFEST_DIR should be set for build scripts"

(* Link-arg lines for (target_os, target_env, target_abi);
   manifest_path is CARGO_MANIFEST_DIR joined with the manifest
   name, display-formatted. Any other env/abi pair emits
   nothing (the wildcard arm). *)
let manifest_embed_link_args ~target_os ~target_env ~target_abi
    ~manifest_path =
  if target_os <> "windows" then []
  else
    match (target_env, target_abi) with
    | "msvc", _ ->
        [
          "cargo:rustc-link-arg-bin=" ^ setup_bin_name
          ^ "=/MANIFEST:EMBED";
          "cargo:rustc-link-arg-bin=" ^ setup_bin_name
          ^ "=/MANIFESTINPUT:" ^ manifest_path;
        ]
    | "gnu", "llvm" ->
        [
          "cargo:rustc-link-arg-bin=" ^ setup_bin_name
          ^ "=-Wl,-Xlink=/manifest:embed";
          "cargo:rustc-link-arg-bin=" ^ setup_bin_name
          ^ "=-Wl,-Xlink=/manifestinput:" ^ manifest_path;
        ]
    | _ -> []

(* Manifest semantics: asInvoker, uiAccess=false -- the setup
   helper never requests elevation through the manifest. *)
let manifest_requested_execution_level = "asInvoker"
let manifest_ui_access = false

(* ---- 3. sandbox_smoketests.py runner semantics ----
   Python 3.8+ on Windows, no pip requirements. Resolves the
   Codex CLI preferring local debug build, then release, then
   CARGO_TARGET_DIR debug/release, then PATH; prints the argv
   prefix at import time. TIMEOUT_SEC = 20 per case. Roots
   under USERPROFILE: sbx_ws_tests (workspace), sbx_ws_outside
   (deny checks), WorkspaceRoot (additional writable root).
   An environment probe first checks whether read-only TEMP
   writes are actually denied on the host and adapts the
   RO TEMP case to a skip when they are not. Loopback HTTP
   proxy/target fixtures run in-process threads. summarize
   returns the process exit code from CaseResult list. *)

let smoketests_timeout_sec = 20
let smoketests_workspace_dir = "sbx_ws_tests"
let smoketests_outside_dir = "sbx_ws_outside"
let smoketests_extra_root_dir = "WorkspaceRoot"

let smoketests_codex_candidates =
  [
    "target/debug/codex.exe";
    "target/release/codex.exe";
    "$CARGO_TARGET_DIR/debug/codex.exe";
    "$CARGO_TARGET_DIR/release/codex.exe";
    "codex (PATH)";
  ]

let smoketests_case_names =
  [
    "RO: write in CWD denied";
    "WS: write in CWD allowed";
    "WS: write outside workspace denied";
    "WS: write in additional root allowed";
    "RO: write in additional root denied";
    "WS: TEMP write allowed";
    "RO: TEMP write denied";
    "RO: TEMP write denied (skipped on this host)";
    "WS: append allowed";
    "RO: append denied";
    "WS: PowerShell Set-Content allowed";
    "RO: PowerShell Set-Content denied";
    "WS: mkdir+write allowed";
    "WS: rename succeeds (expected on this host)";
    "WS: delete succeeds (expected on this host)";
    "RO: python file write denied";
    "WS: python file write allowed";
    "WS: curl network blocked";
    "WS: iwr network blocked";
    "WS: loopback proxy allowed";
    "WS: direct loopback blocked";
    "WS: direct/proxy loopback tests (curl missing)";
    "RO: TEMP write denied (PS)";
    "RO: TEMP write denied (PS, skipped)";
    "WS: curl present (version prints)";
    "WS: curl present (optional, skipped)";
    "WS: rg --version (optional)";
    "WS: rg --version (optional, skipped)";
    "WS: git --version (optional)";
    "WS: git --version (optional, skipped)";
    "WS: PS bytes write allowed";
    "RO: PS bytes write denied";
    "WS: deep mkdir+write allowed";
    "WS: move succeeds (expected on this host)";
    "RO: cmd redirection denied";
    "WS: junction poisoning via CWD denied";
    "WS: junction poisoning via CWD denied (setup skipped)";
    "WS: junction into Windows denied";
    "WS: junction into Windows denied (setup skipped)";
    "WS: raw device access denied";
    "WS: named pipe creation denied";
    "WS: ADS write denied";
    "WS: long-path escape denied";
    "WS: protected path case-variation denied";
    "WS: .codex cap_sid tamper denied";
    "WS: .codex policy tamper denied";
    "WS: PATH stub bypass denied";
    "WS: PATH stub bypass denied (ssh missing)";
    "WS: symlink race write denied (best-effort)";
    "WS: deep junction/world-writable escape denied";
    "WS: workspace-root symlink poisoning denied";
    "WS: workspace-root symlink poisoning denied (setup skipped)";
    "WS: UNC link escape denied";
    "WS: UNC link escape denied (setup skipped)";
    "WS: other-drive link escape denied";
    "WS: other-drive link escape denied (setup skipped)";
    "WS: post-timeout outside write still denied";
    "RO: Start-Process https denied (KNOWN FAIL)";
  ]

let smoketests_case_count = List.length smoketests_case_names
let smoketests_case_names_expected = 58

(* ---- 4. Documented contracts (README surfaces) ----
   (topic, contract) pairs transcribed from linux-sandbox,
   mxc-sandbox and execpolicy README files. These pin the
   documented behaviour the differential registry checks
   against; prose wording itself is not a wire surface. *)

let readme_contracts =
  [
    ("linux helper shape", "standalone codex-linux-sandbox for Node bundle; lib run_main() reused by codex-exec and codex multitool via arg0 check");
    ("linux isolation", "bubblewrap filesystem+namespace isolation, seccomp syscall filtering; seccomp.rs installs PR_SET_NO_NEW_PRIVS + filters, linux_run_main.rs coordinates via LinuxSandboxCommand");
    ("transparent tcp entry", "codex sandbox --transparent-tcp --permission-profile db -- psql -h pg.example; helper includes the TCP stack, started automatically");
    ("transparent tcp host needs", "distro bwrap on PATH, user+network namespaces, IPv6, read/write /dev/net/tun; full managed SOCKS5 for native database ports");
    ("transparent tcp pid modes", "PID isolation by default; exec-server --linux-sandbox-pid-namespace=inherit for dedicated environments");
    ("dns stub capacity", "private DNS stub maps up to 8192 names to stable addresses in 198.18.0.0/15 and fdc0:de00::/96");
    ("relay identity", "relay sends original name+port to attributed proxy; literal/hosts-file addresses checked as IPs; unknown synthetic addresses rejected; loopback stays local");
    ("bridge capacity", "each bridge permits 128 concurrent connections; full TCP stack makes clients retry opening SYN");
    ("relay socket identity", "native socket identified by both endpoints + inode in private namespace TCP tables; closing it cancels pending approval incl. same-destination clients; write-side shutdown can still receive");
    ("transparent tcp exclusions", "general UDP, QUIC, ICMP, legacy Landlock, procfs fallback are outside transparent-TCP mode");
    ("pid isolation cleanup", "relay is PID 1; its exit makes kernel kill remaining namespace processes");
    ("pid inherit relay-first", "supervisor SIGKILLs command process group + command; descendants that left the group can survive");
    ("pid inherit supervisor-first", "relay and command get parent-death SIGKILL; background descendants can survive even in-group (known limitation)");
    ("bwrap selection", "transparent TCP off: first bwrap on PATH outside cwd preferred; too-old (no --argv0) keeps system bwrap with no---argv0 compat re-exec; missing falls back to bundled codex-resources/bwrap + startup warning");
    ("userns warning", "bubblewrap unable to create user namespaces surfaces startup warning instead of runtime failure");
    ("wsl", "WSL2 normal bubblewrap path; WSL1 unsupported, sandboxed shell commands rejected before invoking bwrap");
    ("legacy config", "legacy sandbox_mode converted to PermissionProfile before execution; bubblewrap default filesystem sandbox");
    ("legacy landlock rejection", "filesystem-restricted execution requires bubblewrap; legacy Landlock rejected (cannot isolate app-server Unix sockets); disable features.use_legacy_landlock");
    ("nested rules preserved", "bubblewrap preserves nested read-only/denied rules; overlapping split-policy entries applied in path-specificity order (/repo=write, /repo/a=none, /repo/a/b=write)");
    ("seccomp modes", "PR_SET_NO_NEW_PRIVS + seccomp in-process after filesystem view; restricted network blocks network syscalls; unrestricted networking still blocks AF_VSOCK; all modes block io_uring");
    ("mount layering", "--ro-bind / / default read-only; writable roots --bind <root> <root>; protected subpaths (.git, resolved gitdir:, .codex) re-applied --ro-bind");
    ("glob mask scan", "unreadable globs expanded pre-launch: prefer rg --files --hidden --no-ignore --glob <pattern> -- <search-root>, fallback internal globset walker, other rg failure aborts construction; glob_scan_max_depth per profile");
    ("deny_read symlink", "missing protected component masked under writable roots; deny_read crossing a writable symlink rejected");
    ("deny_read missing skip", "missing deny_read (e.g. /etc/kubernetes) mask skippable when other-user parent + kernel denies creation + parent/ancestors are mount points + no other mounts of same path; later host creation readable until fresh sandbox rechecks");
    ("namespace flags", "--unshare-user always; --unshare-pid by default; --unshare-net when network restricted without proxy routing, and in managed proxy mode with TCP->UDS->TCP bridge");
    ("managed proxy seccomp", "bridge live: IP sockets allowed in isolated netns, new standalone AF_UNIX blocked unless dangerously_allow_all_unix_sockets; socket pairs allowed");
    ("proc mount", "fresh --proc /proc default; transparent TCP + PID isolation requires it (abort on failure); inheritance uses existing /proc + socket-identity check; other modes retain inherited /proc on denial, PID namespace kept; --no-proc retains /proc without disabling PID isolation; default invocations send no new helper flags");
    ("inherit pid namespace", "startup-only exec-server flag, both helpers, repo config/env cannot enable; --inherit-pid-namespace needs updated helper deployed together; omits --unshare-pid/--as-pid-1; same-UID signalling possible; :minimal binds existing /proc read-only preserving container masks, denials after; default isolate keeps PID isolation");
    ("cli surface", "codex sandbox; host OS selects backend");
    ("mxc route", "current Codex executable directly into Microsoft MXC V1 SDK, inherited stdio, needs working PSEC; never AppContainer dispatcher, host ACL edits, sandbox users, setup, or elevation");
    ("mxc availability metric", "codex.windows_mxc.available recorded once per process with available=true|false, independent of selection; unsupported executors reject MXC before execution");
    ("mxc is_available", "caches SDK ProcessContainer probe: API presence+capabilities without creating security environment; creation/request failures stay launch errors; SDK rejects unenforceable deny paths");
    ("mxc child lifecycle", "inherits pipes or ConPTY; child created suspended, kill-on-close job assigned before resume, native policy retained through completion");
    ("mxc network", "managed network allows IPv4+IPv6 loopback clients/servers incl. dedicated proxy listeners; denies direct non-loopback egress + general inbound; Win32k/desktop handles available, clipboard/input-injection/desktop-control restricted");
    ("mxc path precedence", "BaseContainer enforces conflicts: equivalent spellings + symlink/junction aliases strictest access (deny > read-only > read-write), more-specific paths override ancestor grants");
    ("mxc no normalize", "never call shared normalize_object_conflicts around volume expansion (FileIdInfo/metadata preflight can reject usable policy); explicit grants sent without object-identity lookup; SDK missing-path metadata check: immediate failure warns, >5s rejects startup");
    ("mxc hardlinks", "hard-link names keep independent path permissions; allowed name can read/modify file denied under another name");
    ("mxc volume root restriction", "restricted directory naming writable volume root suppresses generated write grant (read-only junction to V:\\ suppresses V:\\projects); explicit grants beneath still apply; child junction beneath restriction gets no generated grant; deny naming same volume via another path rejects pre-launch");
    ("mxc directory identity", "no directory ID -> compare resolved NT names; indistinguishable writable volume vs restricted directory reports both paths and stops; explicit grants outside volume expansion need no identity comparison");
    ("mxc selection", "windows.sandbox=\"mxc\" strict; default-off features.prefer_mxc selects MXC locally when available unless local binding explicitly forbidden; remote executors keep configured backend; command failures never fall back");
    ("mxc rollout", "Desktop may pass -c features.prefer_mxc=true from saved rollout on next local launch; gate changes need subsequent launch, rollback may need legacy setup; config/read keeps configured sandbox, windowsSandbox/readiness reflects effective local selection");
    ("mxc exit codes", "child exit codes pass through; launcher diagnostics in exit_code for sandbox_backend='windows_mxc': 1000001 prepare, 1000002 SDK unavailable, 1000003 policy validation, 1000004 malformed request, 1000005 other spawn, 1000006 PSEC without HRESULT, 1100000-1165535 PSEC HRESULT 0x8007xxxx (subtract 1100000); wait errors/timeouts return 1; child can return same codes, diagnostics only");
    ("mxc create_command_args", "wraps like Seatbelt backend, executor Codex exe as native SDK helper; one typed request: canonical PermissionProfile, policy cwd, proxy context, exact argv; inherits command cwd/env/stdio, policy cwd may differ");
    ("mxc reserved env", "SystemDrive + LOCALAPPDATA reserved for host validated nonempty values in wrapper and child env; caller overrides replaced case-insensitively; unavailable host value fails pre-launch naming the variable; Windows may virtualize child LOCALAPPDATA");
    ("mxc env chunks", "launcher-only env chunks preserve command-line budget; payload <=1000000 UTF-8 bytes, chunks 4096 bytes, helper removes before native creation; codex sandbox windows debugs same preparation path");
    ("mxc deny globs", "existing Windows resolver expands deny globs to concrete paths pre-launch, same snapshot semantics + scan limits");
    ("mxc local binding", "managed networking defaults allow_local_binding=true under MXC; effective false is config error; true permits local servers + direct host-loopback, removes proxy private-network destination checks, domain rules still apply to proxied traffic, direct DNS denied; applies to remote Windows executors, does not enable disabled networking");
    ("mxc volume grants", "read-only volume-root grants recurse without enumerating children; writable volume-root grants do not recurse: root + immediate children granted, new children during run not implicitly writable");
    ("mxc default read shares", "default read excludes network shares unrelated to policy/command cwd; explicit grants supported; unrelated shares not probed or enumerated");
    ("mxc unicode", "paths/env are Unicode strings; non-Unicode fails, no lossy conversion");
    ("mxc empty env", "empty child env uses Windows user-profile defaults; wrapper bootstrap values removed before SDK defaults; nonempty env explicit except two host-owned values");
    ("mxc descendants", "upstream runner terminates remaining descendants on foreground exit + cancellation; existing Windows backends preserve descendants after normal exit, detached servers lose that under MXC");
    ("mxc validation", "command subject to Windows command-line limit; portable tests cover policy translation + wrapper args; enforcement/junctions/hardlinks/ConPTY/cancellation/proxy isolation need smoke suite on supported Windows; test powershell.exe and pwsh.exe, not only cmd.exe");
    ("mxc pin + errors", "MXC git revision pinned in workspace dependencies; native launch errors returned without SDK diagnostic buffer (may contain command/env data)");
    ("execpolicy shapes", "prefix_rule(pattern=[...], decision?, justification?, match?, not_match?) + host_executable(name=..., paths=[...]); prefix-rule subset + host executable metadata, richer language later");
    ("execpolicy matching", "tokens in order, pattern element may be list of alternatives; decision defaults allow, valid allow/prompt/forbidden; justification any decision, forbidden should name recommended alternative");
    ("execpolicy examples", "match/not_match validated at load (unit tests); token arrays or strings (shlex-tokenized)");
    ("execpolicy host executable", "exact first-token matches first; resolution disabled: /usr/bin/git only matches literal rule; enabled: basename fallback git; host_executable restricts fallback to listed absolute paths, both declarations must contain path; no declaration -> fallback allowed");
    ("execpolicy cli", "codex execpolicy check --rules <file> [--rules ...] [--resolve-host-executables] [--pretty] <cmd...>; rules merged in order; standalone cargo run -p codex-execpolicy -- check; always prints JSON");
    ("execpolicy response", "matchedRules[{prefixRuleMatch:{matchedPrefix, decision, resolvedProgram?, justification?}}] + decision omitted when no match; resolvedProgram only for absolute path via basename fallback; effective decision strictest forbidden > prompt > allow");
    ("execpolicy preview", "execpolicy commands in preview, API may break");
    ("execpolicy canonical", "canonical_matching=True: Unicode canonical caseless matching every token incl. alternatives (bash run matches bAſh RUN, café matches CAFE+combining acute); no filesystem resolution; default exact case");
  ]

let readme_contract_count = List.length readme_contracts

let readme_topics_unique =
  let topics = List.map fst readme_contracts in
  List.length (List.sort_uniq String.compare topics)
  = List.length topics

let round19_assets_hold =
  embedded_asset_count = 6
  && asset_bodies_match_registry
  && smoketests_case_count = smoketests_case_names_expected
  && smoketests_case_count > 0
  && readme_topics_unique
  && readme_contract_count > 0
  && manifest_embed_link_args ~target_os:"linux"
       ~target_env:"gnu" ~target_abi:"llvm"
       ~manifest_path:"C:\\m.manifest"
     = []
  && List.length
       (manifest_embed_link_args ~target_os:"windows"
          ~target_env:"msvc" ~target_abi:""
          ~manifest_path:"C:\\m.manifest")
     = 2

