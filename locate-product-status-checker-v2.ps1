$inFile = Get-Content .\inputs\locate-product-ids.txt
$identityDetails = Get-Content .\inputs\.locate-identity
$timestamp = Get-Date -Format o | ForEach-Object { $_ -replace ":", "" } | ForEach-Object { $_ -replace "\.", "" } | ForEach-Object { $_ -replace "\+", "" }
$outFileName = ".\outputs\$timestamp-locate-product-results.csv"
$locateBaseUrl = "https://product-wimp-v1.asoscloud.com/product/locate/v2/product/pid/"

'.\modules\locate-*.psm1' | Get-ChildItem | Import-Module -Force

Write-FileHeader -OutFileName $outFileName
Write-ProductInformation -InFile $inFile -IdentityDetails $identityDetails -LocateBaseUrl $locateBaseUrl -OutFileName $outFileName

if (Get-Module -ListAvailable -Name ImportExcel) {
    & "$PSScriptRoot\format-locate-output.ps1" -inputCsvFilePath "$outFileName" 
}