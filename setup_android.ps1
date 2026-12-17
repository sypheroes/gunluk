# flutter create'ten SONRA bir kez çalıştır (birden fazla çalıştırmak güvenlidir).
#   powershell -ExecutionPolicy Bypass -File .\setup_android.ps1
$ErrorActionPreference = 'Stop'
Set-Location -Path $PSScriptRoot

$utf8NoBom = New-Object System.Text.UTF8Encoding $false
$kts = Join-Path $PSScriptRoot 'android\app\build.gradle.kts'
$groovy = Join-Path $PSScriptRoot 'android\app\build.gradle'

if (Test-Path $kts) {
    Write-Host "Düzenleniyor: $kts"
    if (-not (Test-Path "$kts.bak")) { Copy-Item $kts "$kts.bak" }
    $c = [System.IO.File]::ReadAllText($kts)

    # 1) minSdk = 24
    $c = [regex]::Replace($c, 'minSdk\s*=\s*(flutter\.minSdkVersion|\d+)', 'minSdk = 24')

    # 2) isCoreLibraryDesugaringEnabled
    if ($c -notmatch 'isCoreLibraryDesugaringEnabled') {
        $re = New-Object System.Text.RegularExpressions.Regex 'compileOptions\s*\{'
        if (-not $re.IsMatch($c)) {
            throw "'compileOptions {' bulunamadı. README'deki elle düzeltme adımına bak."
        }
        $c = $re.Replace($c, ('$0' + "`r`n        isCoreLibraryDesugaringEnabled = true"), 1)
    }

    # 3) bağımlılık
    if ($c -notmatch 'coreLibraryDesugaring\(') {
        $dep = '    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")'
        $reDep = New-Object System.Text.RegularExpressions.Regex '(?m)^dependencies\s*\{'
        if ($reDep.IsMatch($c)) {
            $c = $reDep.Replace($c, ('$0' + "`r`n" + $dep), 1)
        } else {
            $c = $c.TrimEnd() + "`r`n`r`ndependencies {`r`n$dep`r`n}`r`n"
        }
    }

    [System.IO.File]::WriteAllText($kts, $c, $utf8NoBom)
    Write-Host "Tamam: $kts güncellendi."
}
elseif (Test-Path $groovy) {
    Write-Host "Düzenleniyor (Groovy): $groovy"
    if (-not (Test-Path "$groovy.bak")) { Copy-Item $groovy "$groovy.bak" }
    $c = [System.IO.File]::ReadAllText($groovy)

    $c = [regex]::Replace($c, 'minSdkVersion\s+(flutter\.minSdkVersion|\d+)', 'minSdkVersion 24')

    if ($c -notmatch 'coreLibraryDesugaringEnabled') {
        $re = New-Object System.Text.RegularExpressions.Regex 'compileOptions\s*\{'
        if (-not $re.IsMatch($c)) { throw "'compileOptions {' bulunamadı." }
        $c = $re.Replace($c, ('$0' + "`r`n        coreLibraryDesugaringEnabled true"), 1)
    }

    if ($c -notmatch 'coreLibraryDesugaring ') {
        $dep = "    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'"
        $reDep = New-Object System.Text.RegularExpressions.Regex '(?m)^dependencies\s*\{'
        if ($reDep.IsMatch($c)) {
            $c = $reDep.Replace($c, ('$0' + "`r`n" + $dep), 1)
        } else {
            $c = $c.TrimEnd() + "`r`n`r`ndependencies {`r`n$dep`r`n}`r`n"
        }
    }

    [System.IO.File]::WriteAllText($groovy, $c, $utf8NoBom)
    Write-Host "Tamam: $groovy güncellendi."
}
else {
    Write-Error "android\app\build.gradle(.kts) bulunamadı. Önce 'flutter create --org com.berkay --project-name gunluk --platforms android .' çalıştır."
    exit 1
}

# 4) Eski eklentileri compileSdk 36 ile derle (AAR metadata hatasi icin)
$R = "android/build.gradle.kts"
if ((Test-Path $R) -and -not (Select-String -Path $R -Pattern 'gunluk-compileSdk' -Quiet)) {
    $head = @"
// gunluk-compileSdk: eski eklentileri yeni Android API'siyle derle
subprojects {
    afterEvaluate {
        (extensions.findByName("android") as? com.android.build.gradle.BaseExtension)
            ?.compileSdkVersion(36)
    }
}

"@
    $body = Get-Content $R -Raw
    Set-Content -Path $R -Value ($head + $body) -Encoding UTF8
    Write-Host "Tamam: $R guncellendi."
}
