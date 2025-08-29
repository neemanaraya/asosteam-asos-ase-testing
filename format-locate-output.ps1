#requires -module ImportExcel

param(
    [Parameter(Mandatory=$true)]
    [string]
    $inputCsvFilePath
)

$csvFile = $inputCsvFilePath
$xlFile = $inputCsvFilePath -replace "csv$", "xlsx"

if (-not (Test-Path -PathType Leaf $csvFile)) {
    Write-Host "Invalid CSV input file supplied:" $csvFile
    exit 1
}

if ($csvFile -eq $xlFile) {
    Write-Host "CSV file missing required extension:" $csvFile
    exit 1
}

if (Test-Path -PathType Leaf $xlFile) {
    Remove-Item $xlFile -ErrorAction SilentlyContinue
}

function HexToXlInt($hexCode){
    return [Int64]::Parse($hexCode, "HexNumber") + 1
}

#Excel hex to int colour conversion
$goodText = HexToXlInt("006100")
$goodBack = HexToXlInt("C6EFCE")

$badText = HexToXlInt("9C0006")
$badBack = HexToXlInt("FFC7CE")

#$warnText = HexToXlInt("9C6500")
#$warnBack = HexToXlInt("FFEB9C")

$infoText = HexToXlInt("203764")
$infoBack = HexToXlInt("D9E1F2")

# Read in the file
$data = Import-Csv -Path $csvFile
$data | Export-Excel $xlFile -NoHyperLinkConversion * -FreezeTopRow -AutoFilter -AutoSize -WorksheetName "ProductLocate"

$excel = Open-ExcelPackage $xlfile


# Formatting ranges + rules applied in order of preference (Top to Bottom)
$InfoRange = "AQ:AW"
$ResponseRange = "B:B"
$ProductStatusRange = "G:G"
$ProductPublishedStatusRange = "H:H"
$ProductPreReqsRange = "I:J"
$VariantStatusRange = "V:V"
$VariantPublishedStatusRange = "W:W"

$StoreRange = "K:K"

$IsStoreProductDataAvailableRange = "O:O"
$IsAvailableRange = "Y:Y"
$HasSizeRange = "AK:AK"
$HasPriceRange = "AL:AL"
$HasStockRange = "AM:AN"
$HasStockShellRange = "AO:AO"

$IsPrimaryCountryRestrictedRange = "P:P"
$IsStoreRestrictedRange = "Q:Q"
$IsHazmatRange = "R:R"
$IsOnQueryRisRange = "AC:AC"
$IsOnQueryPimRange = "AD:AD"
$IsOnQueryCatRange = "AE:AE"

$BadIfFalseConditions = $ProductPreReqsRange, $IsStoreProductDataAvailableRange, $IsAvailableRange, $HasSizeRange, $HasPriceRange, $HasStockRange, $HasStockShellRange
$BadIfTrueConditions = $IsPrimaryCountryRestrictedRange, $IsStoreRestrictedRange, $IsHazmatRange, $IsOnQueryRisRange, $IsOnQueryPimRange, $IsOnQueryCatRange


# Set everything initially to Good
Set-ExcelRange -Worksheet $excel.ProductLocate -Address $excel.ProductLocate.dimension.address -BackgroundColor $goodBack -FontColor $goodText

## Highlight info columns
Set-ExcelRange -Worksheet $excel.ProductLocate -Range $InfoRange -BackgroundColor $infoBack -FontColor $infoText

## Highlight header row
Add-ConditionalFormatting -Worksheet $excel.ProductLocate -Range "1:1" -RuleType NotEqual -ForegroundColor white -BackgroundColor black -ConditionValue "Format-Locate-Output"

## Highlight unsupported response codes
Add-ConditionalFormatting -Worksheet $excel.ProductLocate -RuleType NotEqual -Range $ResponseRange -ForegroundColor $badText -BackgroundColor $badBack -ConditionValue "200"

## Highlight unsupported statuses
Add-ConditionalFormatting -Worksheet $excel.ProductLocate -RuleType NotEqual -Range $ProductStatusRange -ForegroundColor $badText -BackgroundColor $badBack -ConditionValue "Sell"
Add-ConditionalFormatting -Worksheet $excel.ProductLocate -RuleType NotEqual -Range $VariantStatusRange -ForegroundColor $badText -BackgroundColor $badBack -ConditionValue "Sell"

Add-ConditionalFormatting -Worksheet $excel.ProductLocate -RuleType NotEqual -Range $ProductPublishedStatusRange -ForegroundColor $badText -BackgroundColor $badBack -ConditionValue "Published"
Add-ConditionalFormatting -Worksheet $excel.ProductLocate -RuleType NotEqual -Range $VariantPublishedStatusRange -ForegroundColor $badText -BackgroundColor $badBack -ConditionValue "Published"

## Highlight unsupported stores
Add-ConditionalFormatting -Worksheet $excel.ProductLocate -RuleType Equal -Range $StoreRange -ForegroundColor $badText -BackgroundColor $badBack -ConditionValue "RU"

## Highlight any bad cells with a value of False
$BadIfFalseConditions |
    ForEach-Object {
        Add-ConditionalFormatting -Worksheet $excel.ProductLocate -RuleType Equal -Range $_ -ForegroundColor $badText -BackgroundColor $badBack -ConditionValue "False"
    }

## Highlight any bad cells with a value of True
$BadIfTrueConditions |
    ForEach-Object {
        Add-ConditionalFormatting -Worksheet $excel.ProductLocate -RuleType Equal -Range $_ -ForegroundColor $badText -BackgroundColor $badBack -ConditionValue "True"
    }

## Highlight any blank cells
Add-ConditionalFormatting -Worksheet $excel.ProductLocate -Address $excel.ProductLocate.dimension.address -RuleType ContainsBlanks -ForegroundColor $badText -BackgroundColor $badBack

Close-ExcelPackage $excel -Show