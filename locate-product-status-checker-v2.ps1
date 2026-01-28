param(
    [Parameter(Mandatory=$false, HelpMessage="Filter Product Locate output by sku, variant or option")]
    [string]
    $filterBy
)

$inFile = Get-Content .\inputs\locate-product-ids.txt
$identityDetails = Get-Content .\inputs\.locate-identity
$timestamp = Get-Date -Format o | ForEach-Object { $_ -replace ":", "" } | ForEach-Object { $_ -replace "\.", "" } | ForEach-Object { $_ -replace "\+", "" }
$outFileName = ".\outputs\$timestamp-locate-product-results.csv"
$locateBaseUrl = "https://product-wimp-v1.asoscloud.com/product/locate/v2/product/pid/"

'.\modules\locate-*.psm1' | Get-ChildItem | Import-Module -Force

Write-FileHeader -OutFileName $outFileName
Write-ProductInformation -InFile $inFile -IdentityDetails $identityDetails -LocateBaseUrl $locateBaseUrl -OutFileName $outFileName

if ($PSBoundParameters.ContainsKey('filterBy')) {
    & "$PSScriptRoot\post-locate-filter-output.ps1" -inputCsvFilePath "$outFileName" -filterBy $filterBy
    $outFileName = $outFileName -replace ".csv$", "-filtered.csv"
}

if (Get-Module -ListAvailable -Name ImportExcel) {
    & "$PSScriptRoot\format-locate-output.ps1" -inputCsvFilePath "$outFileName" 
}