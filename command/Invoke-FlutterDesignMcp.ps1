[CmdletBinding()]
param([string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'FlutterDesign.Automation.psm1') -Force

function Write-McpMessage {
    param([object]$Message)
    [Console]::Out.WriteLine(($Message | ConvertTo-Json -Depth 24 -Compress))
    [Console]::Out.Flush()
}
function New-McpError {
    param([AllowNull()][object]$Id, [int]$Code, [string]$Message, [AllowNull()][object]$Data = $null)
    [pscustomobject]@{ jsonrpc = '2.0'; id = $Id; error = [pscustomobject]@{ code = $Code; message = $Message; data = $Data } }
}
function Get-ExecuteInputSchema {
    $contract = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'flutter-design-contract.json') -Raw | ConvertFrom-Json -Depth 32
    [pscustomobject]@{ type = 'object'; required = @('action'); properties = $contract.properties; additionalProperties = $false }
}
function Invoke-McpRequest {
    param([object]$Request)
    $id = $Request.id
    if ($Request.jsonrpc -ne '2.0' -or [string]::IsNullOrWhiteSpace([string]$Request.method)) { return New-McpError $id -32600 'Invalid Request' }
    switch ([string]$Request.method) {
        'initialize' {
            return [pscustomobject]@{ jsonrpc = '2.0'; id = $id; result = [pscustomobject]@{
                protocolVersion = '2025-06-18'
                capabilities = [pscustomobject]@{ tools = [pscustomobject]@{ listChanged = $false } }
                serverInfo = [pscustomobject]@{ name = 'flutter-design'; version = '1.0.0' }
                instructions = 'Use flutter_design.execute for automation. CLI and MCP share contract version 1.0.0.'
            }}
        }
        'notifications/initialized' { return $null }
        'ping' { return [pscustomobject]@{ jsonrpc = '2.0'; id = $id; result = [pscustomobject]@{} } }
        'tools/list' {
            return [pscustomobject]@{ jsonrpc = '2.0'; id = $id; result = [pscustomobject]@{ tools = @(
                [pscustomobject]@{ name = 'flutter_design.execute'; title = 'Execute FlutterDesign action'; description = 'Runs the same versioned action contract used by Invoke-FlutterClient.ps1.'; inputSchema = Get-ExecuteInputSchema },
                [pscustomobject]@{ name = 'flutter_design.capabilities'; title = 'Get FlutterDesign capabilities'; description = 'Dynamically probes Flutter, model selection, reasoning selection, actions, transports, and error codes.'; inputSchema = [pscustomobject]@{ type = 'object'; properties = [pscustomobject]@{}; additionalProperties = $false } }
            )}}
        }
        'tools/call' {
            $name = [string]$Request.params.name
            $arguments = $Request.params.arguments
            if ($name -eq 'flutter_design.capabilities') {
                $result = Invoke-FlutterDesignAction -Action Capabilities -ProjectRoot $ProjectRoot -RequestId ([string]$id)
            } elseif ($name -eq 'flutter_design.execute') {
                if ($null -eq $arguments) { $arguments = [pscustomobject]@{} }
                $actionArguments = @{}
                if ($null -ne $arguments.arguments) { foreach ($property in $arguments.arguments.psobject.Properties) { $actionArguments[$property.Name] = $property.Value } }
                $invoke = @{
                    Action = [string]$arguments.action
                    Arguments = $actionArguments
                    ProjectRoot = $ProjectRoot
                    RequestId = if ($arguments.requestId) { [string]$arguments.requestId } else { [string]$id }
                    TimeoutSeconds = if ($arguments.timeoutSeconds) { [int]$arguments.timeoutSeconds } else { 3600 }
                    DryRun = [bool]$arguments.dryRun
                }
                if ($arguments.model) { $invoke.Model = [string]$arguments.model }
                if ($arguments.reasoning) { $invoke.Reasoning = [string]$arguments.reasoning }
                $result = Invoke-FlutterDesignAction @invoke
            } else {
                return New-McpError $id -32602 "Unknown tool '$name'."
            }
            return [pscustomobject]@{ jsonrpc = '2.0'; id = $id; result = [pscustomobject]@{
                content = @([pscustomobject]@{ type = 'text'; text = ($result | ConvertTo-Json -Depth 24 -Compress) })
                structuredContent = $result
                isError = -not $result.ok
            }}
        }
        default { return New-McpError $id -32601 'Method not found' }
    }
}
while ($null -ne ($line = [Console]::In.ReadLine())) {
    if ([string]::IsNullOrWhiteSpace($line)) { continue }
    try {
        $request = $line | ConvertFrom-Json -Depth 32
        $response = Invoke-McpRequest $request
        if ($null -ne $response) { Write-McpMessage $response }
    } catch {
        Write-McpMessage (New-McpError $null -32700 'Parse error')
    }
}
