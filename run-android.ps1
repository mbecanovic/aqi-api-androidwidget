param(
    [string]$DeviceId,
    [string]$JavaHome = $env:JAVA_HOME,
    [string]$CertificateThumbprint,
    [switch]$NoResident
)

$ErrorActionPreference = 'Stop'
$previousJavaOptions = $env:JAVA_TOOL_OPTIONS
Push-Location $PSScriptRoot
try {
    # Use a project-local truststore; never change Windows or the installed JDK.
    $certificate = $null
    if (-not [string]::IsNullOrWhiteSpace($CertificateThumbprint)) {
        $certificate = Get-Item "Cert:\LocalMachine\Root\$CertificateThumbprint" -ErrorAction Stop
    }
    if ($null -ne $certificate) {
        if ($certificate.NotAfter -lt (Get-Date) -or $certificate.NotBefore -gt (Get-Date)) {
            throw 'The corporate CA certificate is outside its validity period.'
        }
        $keytool = Join-Path $JavaHome 'bin\keytool.exe'
        $defaultTruststore = Join-Path $JavaHome 'lib\security\cacerts'
        if (!(Test-Path -LiteralPath $keytool) -or !(Test-Path -LiteralPath $defaultTruststore)) {
            throw 'JDK not found. Supply -JavaHome with the JDK path shown by flutter doctor -v.'
        }
        $networkDirectory = Join-Path $PSScriptRoot '.dart_tool\android-network'
        New-Item -ItemType Directory -Path $networkDirectory -Force | Out-Null
        $truststore = Join-Path $networkDirectory 'cacerts'
        $certificatePath = Join-Path $networkDirectory 'corporate-ca.cer'
        Copy-Item -LiteralPath $defaultTruststore -Destination $truststore -Force
        [System.IO.File]::WriteAllBytes($certificatePath, $certificate.Export([System.Security.Cryptography.X509Certificates.X509ContentType]::Cert))
        & $keytool -importcert -keystore $truststore -storepass changeit -alias aquarius-network-ca -file $certificatePath -noprompt
        if ($LASTEXITCODE -ne 0) { throw 'Cannot prepare the local Java truststore.' }
        $env:JAVA_TOOL_OPTIONS = ($previousJavaOptions + ' "-Djavax.net.ssl.trustStore=' + $truststore + '" -Djavax.net.ssl.trustStorePassword=changeit').Trim()
        Write-Host 'Using the selected CA only for this Flutter run (local truststore in .dart_tool).'
    }
    $flutterArguments = @('run')
    if (-not [string]::IsNullOrWhiteSpace($DeviceId)) {
        $flutterArguments += @('-d', $DeviceId)
    }
    if ($NoResident) { $flutterArguments += '--no-resident' }
    & flutter @flutterArguments
    $runExitCode = $LASTEXITCODE
} finally {
    $env:JAVA_TOOL_OPTIONS = $previousJavaOptions
    Pop-Location
}
exit $runExitCode
