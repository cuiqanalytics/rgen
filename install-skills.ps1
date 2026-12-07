<#
.SYNOPSIS
  Install the rgen Claude Code skill (Windows / PowerShell).

.DESCRIPTION
  Copies skills\rgen into your Claude skills directory
  ($env:CLAUDE_CONFIG_DIR\skills, or %USERPROFILE%\.claude\skills by default).
  Any existing copy is moved to a sibling folder, <skills dir>\..\skill-backups\<name>-<timestamp>,
  before it is replaced. Backups must stay out of the skills folder: Claude Code loads every
  folder there, so a backup would show up as a second, stale skill. The 3 most recent backups
  are kept.

.EXAMPLE
  .\install-skills.ps1                 # install into the default location
  .\install-skills.ps1 C:\path\skills  # install into a specific directory
  .\install-skills.ps1 -Uninstall      # remove the installed rgen skill
#>
param(
	[string]$Dest,
	[switch]$Uninstall
)
$ErrorActionPreference = 'Stop'

$here   = Split-Path -Parent $MyInvocation.MyCommand.Path
$src    = Join-Path $here 'skills'
$skills = @('rgen')

if (-not $Dest) {
	$config = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $env:USERPROFILE '.claude' }
	$Dest = Join-Path $config 'skills'
}

if ($Uninstall) {
	foreach ($s in $skills) {
		$p = Join-Path $Dest $s
		if (Test-Path $p) { Remove-Item -Recurse -Force $p; "removed $p" }
		else { "not installed: $p" }
	}
	return
}

foreach ($s in $skills) {
	if (-not (Test-Path (Join-Path $src $s))) {
		throw "skills\ not found next to this script ($src)"
	}
}

New-Item -ItemType Directory -Force -Path $Dest | Out-Null
$Dest    = (Resolve-Path $Dest).ProviderPath
$backups = Join-Path (Split-Path -Parent $Dest) 'skill-backups'
$stamp   = Get-Date -Format 'yyyyMMddHHmmss'

foreach ($s in $skills) {
	# Earlier versions of this script left <name>.bak-<timestamp> inside the skills
	# folder, where Claude Code loads them as extra skills. Move them out.
	Get-ChildItem -Path $Dest -Directory -Filter "$s.bak-*" -ErrorAction SilentlyContinue | ForEach-Object {
		New-Item -ItemType Directory -Force -Path $backups | Out-Null
		$when = $_.Name.Substring($s.Length + 5)
		Move-Item $_.FullName (Join-Path $backups "$s-$when")
		"moved old backup $($_.Name) -> $backups"
	}
	$target = Join-Path $Dest $s
	if (Test-Path $target) {
		New-Item -ItemType Directory -Force -Path $backups | Out-Null
		Move-Item $target (Join-Path $backups "$s-$stamp")
		"backed up existing $s -> $(Join-Path $backups "$s-$stamp")"
	}
	Copy-Item -Recurse (Join-Path $src $s) $target
	"installed $s -> $target"
	# keep the 3 most recent backups of this skill (names sort by timestamp)
	if (Test-Path $backups) {
		Get-ChildItem -Path $backups -Directory -Filter "$s-*" |
			Where-Object { $_.Name -match "^$([regex]::Escape($s))-\d{14}$" } |
			Sort-Object Name -Descending | Select-Object -Skip 3 |
			ForEach-Object { Remove-Item -Recurse -Force $_.FullName }
	}
}

""
"Done. Restart Claude Code (or run /doctor) so it picks up the new skills."
