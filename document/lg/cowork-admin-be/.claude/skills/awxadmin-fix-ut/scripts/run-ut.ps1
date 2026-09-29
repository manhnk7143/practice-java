param(
    [Parameter(Mandatory = $true)]
    [string[]]$Tests,
    [Parameter(Mandatory = $true)]
    [string]$LogFile,
    [string]$RepoDir = "C:\Users\R40369\Desktop\work\admin-be",
    [string]$GradleBat = "",
    [switch]$RerunTasks
)

if (-not $GradleBat) {
    $wrapperProps = Join-Path $RepoDir "gradle\wrapper\gradle-wrapper.properties"
    $version = (Select-String -Path $wrapperProps -Pattern "gradle-([0-9.]+)-bin").Matches[0].Groups[1].Value
    $GradleBat = Get-ChildItem "$env:USERPROFILE\.gradle\wrapper\dists\gradle-$version-bin" -Recurse -Filter gradle.bat -Depth 3 |
            Select-Object -First 1 -ExpandProperty FullName
    if (-not $GradleBat) {
        throw "Gradle $version distribution not found under $env:USERPROFILE\.gradle\wrapper\dists. Open the project in IntelliJ once to download it."
    }
}

$gradleArgs = @("test")
if ($RerunTasks) {
    $gradleArgs += "--rerun-tasks"
}
foreach ($test in $Tests) {
    $gradleArgs += "--tests"
    $gradleArgs += $test.Trim().Trim('"')
}

New-Item -ItemType Directory -Force -Path (Split-Path $LogFile) | Out-Null
Set-Location $RepoDir
"GRADLE=$GradleBat"
"ARGS=$($gradleArgs -join ' ')"
& $GradleBat @gradleArgs *> $LogFile
"EXIT=$LASTEXITCODE"
$compileErrors = Select-String -Path $LogFile -Pattern "\.java:\d+: error:" | Select-Object -First 10
if ($compileErrors) {
    "COMPILE ERRORS:"
    $compileErrors | ForEach-Object { $_.Line }
}
