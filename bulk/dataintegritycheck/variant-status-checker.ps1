param([Parameter(mandatory=$true)][string]$store) 

$batchSize = 100
$throttleLimit = 10
$inFile = ".\dic-variantids.txt"
$timestamp = Get-Date -Format o | ForEach-Object { $_ -replace ":", "" } | ForEach-Object { $_ -replace "\.", "" } | ForEach-Object { $_ -replace "\+", "" }
$outFile = ".\${timestamp}-${store}-ops-dic-variant-results.csv"
$errFile = ".\${timestamp}-${store}-ops-dic-variant-errors.txt"

$headers = @{
    "asos-c-name"="Asos.Product.Support.Tools.CatalogueVariantStatusChecker"
    "asos-c-platform"="Product - dreamworks@asos.com"
    Accept= "*/*"
}

# $loopStart = Get-Date -Format o | ForEach-Object { $_ -replace ":", "" } | ForEach-Object { $_ -replace "\.", "" } | ForEach-Object { $_ -replace "\+", "" }
# Write-Output "Loop start: ${loopStart}"

Write-Output "store,variantId,skuId,retailOptionId,colourwayId,productId,translatedName,brandId,brandName,isDeadProduct,isStoreRestricted,isOnQuery,dateOnStore,hasSize,sizeDisplayText,hasAsosPrice,hasPartnerPrice,hasStockShell,hasReceivedStockUpdate,currentStockSupplier,currentStockLocation,currentStockQuantity" | Out-File -filepath ($outFile) -append
Get-Content -Path $inFile -ReadCount $batchSize | ForEach-Object -Parallel {
    # $iStart = Get-Date -Format o | ForEach-Object { $_ -replace ":", "" } | ForEach-Object { $_ -replace "\.", "" } | ForEach-Object { $_ -replace "\+", "" }
    # Write-Output "Iteration start: ${iStart}"

    $variantIds = $_ -join ","
    $url = "https://product-ops-v1-p4.asosdevelopment.com/ops/internal/catalogue/v1/datacheck/variants?variantIds=${variantIds}&store=$($using:store)"
    $response = Invoke-RestMethod -Uri $url -Method Get -Headers $headers -StatusCodeVariable statusCode

    if ($statusCode -ne 200) {
        $errMutex = new-object System.Threading.Mutex $false,'errFileMutexLock'
        $errMutex.WaitOne() > $null
            Write-Output $url | Out-File -filepath ($($using:errFile)) -append
        $errMutex.ReleaseMutex()
        return $null
    }
    
    $outMutex = new-object System.Threading.Mutex $false,'outFileMutexLock'
    $outMutex.WaitOne() > $null
        $response | ForEach-Object {
            $productName = ($null -ne $_.translatedName) ? $_.translatedName.Replace(",", "_") : $null
            Write-Output "$($_.store),$($_.variantId),$($_.skuId),$($_.retailOptionId),$($_.colourwayId),$($_.productId),$($productName),$($_.brandId),$($_.brandName),$($_.isDeadProduct),$($_.isStoreRestricted),$($_.isOnQuery),$($_.dateOnStore),$($_.hasSize),$($_.sizeDisplayText),$($_.hasAsosPrice),$($_.hasPartnerPrice),$($_.hasStockShell),$($_.hasReceivedStockUpdate),$($_.currentStockSupplier),$($_.currentStockLocation),$($_.currentStockQuantity)" | Out-File -filepath ($($using:outFile)) -append
        }
    $outMutex.ReleaseMutex()

    # $iEnd = Get-Date -Format o | ForEach-Object { $_ -replace ":", "" } | ForEach-Object { $_ -replace "\.", "" } | ForEach-Object { $_ -replace "\+", "" }
    # Write-Output "Iteration end:   ${iEnd}"
} -ThrottleLimit $throttleLimit

# $loopEnd = Get-TimeStamp
# Write-Output "Loop end: ${loopEnd}"
# Write-Output "-----------------"