param(
    [Parameter(Mandatory=$true)]
    [string]
    $inputCsvFilePath,

    [Parameter(Mandatory=$true)]
    [string]
    $filterBy
)

$filterFileName = ".\inputs\locate-filter-id-list.txt"
$csvFile = $inputCsvFilePath
$fileName = $inputCsvFilePath -replace ".csv$", "-filtered.csv"

if (-not (Test-Path -PathType Leaf $csvFile)) {
    Write-Host "Invalid CSV input file supplied:" $csvFile
    exit 1
}

# Read in the file
$data = Import-Csv -Path $csvFile

# Write the header
Export-Csv $fileName -InputObject $data[0] -Append

# Enumerate through each row and only include it if it is in the filter list
foreach ($row in $data) {
    $filterData = Get-Content $filterFileName
    foreach($id in $filterData) {
        # We cannot break early here as this may exclude rows where Options/Skus have been remapped by PIM
        if ($filterBy.ToLower() -eq "option" -and $row.OptionId -eq $id) {
            Export-Csv $fileName -InputObject $row -Append
        }

        if ($filterBy.ToLower() -eq "variant" -and $row.VariantId -eq $id) {
            Export-Csv $fileName -InputObject $row -Append
        }

        if ($filterBy.ToLower() -eq "sku" -and $row.RetailSkuId -eq $id) {
            Export-Csv $fileName -InputObject $row -Append
        }
    }
}