$timestamp = Get-Date -Format o | ForEach-Object { $_ -replace ":", "" } | ForEach-Object { $_ -replace "\.", "" } | ForEach-Object { $_ -replace "\+", "" }
$fileName = ".\outputs\$timestamp-nsc-results.csv"
$trackerFile = ".\outputs\$timestamp-nsc-progress.txt"

Write-Output "OptionId,ColourWayId,Language,Status"  | Out-File -filepath ($fileName) -append

$headers = @{
    "asos-c-name"="Asos.Product.IncidentManagement.Tools.NetStorageConsolidationCheck"
    "asos-c-platform"="Product - dreamworks@asos.com"
    Accept= "*/*"
}

# How to generate the input file contents...
## 1) Under WSL/Bash, download the index file https://www.asos.com/assets/legislation/index.<language-code>.json
## 2) cat index.<language-code>.json | tr "," "\n" | cut -d'"' -f2 > asset-names.txt
## 3) Place the output into the inputs folder and run the script

foreach($line in Get-Content .\inputs\asset-names.txt) {
    $fsToken = $line.Split("-", 2)
    $optionId = $fsToken[0]
    $ssToken = $fsToken[1].Split(".")
    $colourwayId = $ssToken[0]
    $language = $ssToken[1]

    $nsUrl = "https://www.asos.com/assets/legislation/" + $colourwayId + "." + $language + ".json"

    $response = Invoke-RestMethod -Uri $nsUrl -Method Get -Headers $headers -SkipHttpErrorCheck -StatusCodeVariable "statusCode"

    if ($statusCode -ne "200") {
        Write-Output "$optionId,$colourwayId,$language,$statusCode"  | Out-File -filepath ($fileName) -append
    }

    Write-Output "$line" | Out-File -filepath ($trackerFile)
}