# PixFlow Docs: adds the centre's own words (doctors' names, local terms, device names) to the spelling dictionaries.
#
#   powershell -ExecutionPolicy Bypass -File tools\add-centre-words.ps1 -ServerDir "C:\Program Files\PixFlow Docs\server"
#
# The words are kept in <ServerDir>\dictionaries\pixflow-centre-words.txt (UTF-8, one word per line, lines starting with
# # are notes). A word in Arabic letters goes to the Arabic dictionary, any other word to the English one. Each run
# rebuilds both dictionaries from the PixFlow medical dictionaries in this folder's overlay plus the centre's words, so
# removing a word from the file and running again removes it. apply-overlay.ps1 runs this after every update, so the
# centre's words survive an update. Restart the PixFlow Docs services (DsProxySvc) afterwards; apply-overlay.ps1 and
# -RestartServices do it.
# Written by AlfaTrade for General Supplies, 2026-12-01.
param(
    [Parameter(Mandatory = $true)][string]$ServerDir,
    [string]$WordsFile = '',
    [switch]$NoCacheTag,
    [switch]$RestartServices
)
$ErrorActionPreference = 'Stop'
$overlay = Join-Path (Split-Path -Parent $PSScriptRoot) 'overlay\dictionaries'
if (-not $WordsFile) { $WordsFile = Join-Path $ServerDir 'dictionaries\pixflow-centre-words.txt' }
if (-not (Test-Path -LiteralPath (Join-Path $ServerDir 'dictionaries'))) { throw "No dictionaries folder in $ServerDir" }
$utf8 = New-Object System.Text.UTF8Encoding $false

if (-not (Test-Path -LiteralPath $WordsFile)) {
    $example = @(
        '# PixFlow Docs: the centre''s own words, one per line (UTF-8).',
        '# Arabic words go to the Arabic dictionary, the others to the English one.',
        '# After editing, run tools\add-centre-words.ps1 -ServerDir "<PixFlow Docs server folder>" -RestartServices as administrator.',
        ''
    ) -join "`n"
    [IO.File]::WriteAllText($WordsFile, $example, $utf8)
    Write-Host "PixFlow Docs centre words: created $WordsFile (empty)."
}

$arabic = New-Object System.Collections.Generic.List[string]
$english = New-Object System.Collections.Generic.List[string]
$refused = New-Object System.Collections.Generic.List[string]
foreach ($line in [IO.File]::ReadAllLines($WordsFile, $utf8)) {
    $word = $line.Trim()
    if (-not $word -or $word.StartsWith('#')) { continue }
    # One word: letters (any script), digits, hyphen or apostrophe; no spaces and no "/" (that would be a Hunspell flag).
    if ($word.Length -gt 60 -or $word -notmatch "^[\p{L}\p{M}\p{Nd}][\p{L}\p{M}\p{Nd}'\-]*$") { $refused.Add($word); continue }
    if ($word -match '\p{IsArabic}') { if (-not $arabic.Contains($word)) { $arabic.Add($word) } }
    elseif (-not $english.Contains($word)) { $english.Add($word) }
}

function Write-Dictionary([string]$Lang, [System.Collections.Generic.List[string]]$Words) {
    $base = Join-Path $overlay "$Lang\$Lang.dic"
    if (-not (Test-Path -LiteralPath $base)) { throw "The PixFlow $Lang dictionary is missing from $overlay" }
    $text = [IO.File]::ReadAllText($base, $utf8)
    $newline = $text.IndexOf("`n")
    $header = $text.Substring(0, $newline).TrimEnd("`r")
    $body = $text.Substring($newline + 1).TrimEnd("`r", "`n")
    $parts = $header.Split("`t", 2)
    $present = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($entry in $body.Split("`n")) { [void]$present.Add($entry.TrimEnd("`r").Split('/')[0]) }
    $added = @($Words | Where-Object { -not $present.Contains($_) })
    $count = [int]$parts[0] + $added.Count
    $first = if ($parts.Length -gt 1) { "$count`t$($parts[1])" } else { "$count" }
    $out = $first + "`n" + $body + "`n" + $(if ($added.Count) { ($added -join "`n") + "`n" } else { '' })
    $target = Join-Path $ServerDir "dictionaries\$Lang\$Lang.dic"
    if ((Test-Path -LiteralPath $target) -and -not (Test-Path -LiteralPath "$target.upstream")) { Copy-Item -LiteralPath $target "$target.upstream" }
    [IO.File]::WriteAllText($target, $out, $utf8)
    Write-Host ("PixFlow Docs centre words: {0} word(s) added to {1} ({2} already known)." -f $added.Count, $Lang, ($Words.Count - $added.Count))
}

Write-Dictionary 'en_US' $english
Write-Dictionary 'ar' $arabic
foreach ($word in $refused) { Write-Host "PixFlow Docs centre words: not a single word, left out: $word" }

if (-not $NoCacheTag) {
    $flush = Join-Path $ServerDir 'bin\documentserver-flush-cache.bat'
    if (Test-Path -LiteralPath $flush) {
        $tag = [guid]::NewGuid().ToString('N')
        & cmd.exe /c "`"$flush`" -h $tag -r false" | Out-Null
        Write-Host "PixFlow Docs centre words: cache tag set to $tag."
    }
}
if ($RestartServices) {
    foreach ($name in 'DsDocServiceSvc', 'DsConverterSvc', 'DsProxySvc') {
        if (Get-Service -Name $name -ErrorAction SilentlyContinue) { Restart-Service -Name $name -Force }
    }
    Write-Host 'PixFlow Docs centre words: services restarted.'
}
