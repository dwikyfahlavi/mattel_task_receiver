$ErrorActionPreference = 'Stop'
$nl = [string][char]10

# api_contract: drop the proposed account-language section.
$p = (Resolve-Path 'docs/api_contract.md').Path
$t = [IO.File]::ReadAllText($p)
$i = $t.IndexOf('## Account language (proposed to the backend, D-30)')
$j = $t.IndexOf('## QR codes')
if ($i -lt 0 -or $j -lt $i) { throw 'api_contract block missing' }
$t = $t.Remove($i, $j - $i)
[IO.File]::WriteAllText($p, $t)

# DECISIONS D-30: the watch chooses like the phone; no backend.
$p = (Resolve-Path 'docs/DECISIONS.md').Path
$t = [IO.File]::ReadAllText($p)
$old1 = '**Phone/tablet:** the first start shows'
$new1 = '**Every device (watch, phone, tablet):** the first start shows'
$old2 = 'Later changes: the ID/EN button on the sign-in screen and Profil > Bahasa.'
$new2 = 'Later changes: the ID/EN button on the sign-in screen (the watch welcome screen on the watch) and Profil > Bahasa.'
$i = $t.IndexOf('**Watch:** never asks.')
$j = $t.IndexOf('Not translated:', $i)
if (-not $t.Contains($old1) -or -not $t.Contains($old2) -or $i -lt 0 -or $j -lt $i) { throw 'D-30 anchors missing' }
$t = $t.Replace($old1, $new1).Replace($old2, $new2)
$watch = 'Nothing is sent to the backend: the watch does not follow the phone (that needed a backend language field, which was dropped). A shared watch keeps the language chosen on it across shifts. '
$i = $t.IndexOf('**Watch:** never asks.')
$j = $t.IndexOf('Not translated:', $i)
$t = $t.Remove($i, $j - $i).Insert($i, $watch)
$t = $t.Replace('| User request. Spec A.8 had Indonesian only. The backend has no language field yet. |', '| User request. Spec A.8 had Indonesian only. The user chose a per-device choice on the watch so no backend change is needed. |')
[IO.File]::WriteAllText($p, $t)

# Steering rule.
$p = (Resolve-Path '.kiro/steering/architecture-rules.md').Path
$t = [IO.File]::ReadAllText($p)
$i = $t.IndexOf('* Language (D-30):')
$j = $t.IndexOf('## ', $i)
if ($i -lt 0 -or $j -lt $i) { throw 'rule missing' }
$rule = '* Language (D-30): every device (watch too) picks it once after the splash (`/language`), then on the sign-in' + $nl + '  screen (watch welcome) or Profil > Bahasa. Nothing goes to the backend. The choice is a device setting' + $nl + '  (`LanguageStore`, outside `session.*`), so a logout keeps it.' + $nl + $nl
$t = $t.Remove($i, $j - $i).Insert($i, $rule)
[IO.File]::WriteAllText($p, $t)
'ok'
