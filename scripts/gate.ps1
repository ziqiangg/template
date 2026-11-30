# The project's quality gate: the only file that lists the project's check commands.
# Run: pwsh -NoProfile -File scripts/gate.ps1 (it moves to the project root itself).
# The workflow rules (flow.py verify) are a separate pre-commit step, not part of this file.
# Rules: stop at the first failure with a non-zero exit; print only failures and one summary line;
# never stage, commit or change tracked files (no git add, no --fix). A failure's full output is also saved to
# .gate/failures/<time>.log (ignored by git), so a failure that does not repeat (a flaky test) can still be read.
# The hooks run it through `flow.py gate`, which skips a repeat on files that already passed. Order the steps cheapest first (lint, format check,
# type checks, fast unit tests, then slow tests and builds), so a quick failure never waits on a slow step.
#
# GATE-NOT-CONFIGURED  <- delete this line when the commands below are filled in (SETUP state)

$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot)
$steps = @(
    # 'uv run ruff check .'
    # 'uv run ruff format --check .'
    # 'uv run mypy --strict src tests'
    # 'npm --prefix web run lint'
    # 'npm --prefix web run typecheck'
    # 'npm --prefix web exec prettier -- --check web/src'
    # 'uv run pytest -q tests/unit'
    # 'npm --prefix web run test'
    # 'uv run pytest -q tests/integration'
    # 'npm --prefix web run build'
    # 'npm --prefix web exec -- react-doctor web --verbose --blocking error'
)

# Keeps a failed step's whole output, with the time and commit, for a failure that does not repeat.
function Save-FailureLog([string]$step, $out) {
    $folder = '.gate/failures'
    New-Item -ItemType Directory -Force -Path $folder | Out-Null
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $log = "$folder/$stamp.log"
    $head = (git rev-parse --short HEAD 2>$null)
    @("step: $step", "time: $(Get-Date -Format o)", "commit: $head (uncommitted changes not shown)", '') + ($out | ForEach-Object { "$_" }) |
        Set-Content -Path $log -Encoding utf8
    return $log
}

if ($steps.Count -eq 0) {
    Write-Output 'gate: not configured yet (see .claude/instructions/setup.md)'
    exit 1
}

foreach ($step in $steps) {
    $out = Invoke-Expression "$step 2>&1"
    if ($LASTEXITCODE -ne 0) {
        $log = Save-FailureLog $step $out
        $out | Select-Object -Last 40
        Write-Output "gate: FAILED at '$step' (full output: $log)"
        exit 1
    }
}
Write-Output "gate: passed ($($steps.Count) checks)"
