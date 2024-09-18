$inFile = Get-Content .\inputs\locate-product-ids.txt
$identityDetails = Get-Content .\inputs\.locate-identity
$timestamp = Get-Date -Format o | ForEach-Object { $_ -replace ":", "" } | ForEach-Object { $_ -replace "\.", "" } | ForEach-Object { $_ -replace "\+", "" }
$outFileName = ".\outputs\$timestamp-locate-product-results.csv"
$pimUrl = "https://product-wimp-v1.asoscloud.com/product/locate/v2/product/pid/"

function Get-Locate-Identity() {
    return @{
        "scope" = $identityDetails[4]
        "grant_type" = $identityDetails[0]
        "client_secret" = $identityDetails[2]
        "client_info" = $identityDetails[3]
        "client_id" = $identityDetails[1]
    }
}

function Get-Authorization-Token() {
    $tokenEndpoint = "https://login.microsoftonline.com/4af8322c-80ee-4819-a9ce-863d5afbea1c/oauth2/v2.0/token"
    $form = Get-Locate-Identity
    $response = Invoke-RestMethod -Uri $tokenEndpoint -Method Post -Body $form
    $accessToken = ($response).psobject.properties.Where({$_.name -eq "access_token"}).value
    #Write-Host $accessToken
    #exit 0
    return $accessToken
}

function Write-FileHeader(){
    Write-Output "ReqId,Response,ProductId,Region,PrimaryCountryCode,PrimaryWarehouse,ProductStatus,ProductPublishedStatus,Store,RetailStoreId,Language,ProductName,IsStoreProductDataAvailable,IsPrimaryCountryRestricted,IsStoreRestricted,IsHazmat,OptionId,ColourwayId,VariantId,VariantStatus,VariantPublishedStatus,RetailSkuId,IsAvailable,AtsDate(RIS),AtsDate(PIM),AtsDate(CAT),OnQuery(RIS),OnQuery(PIM),OnQuery(CAT),DateOnStore(CAT),DateOnStore(PIM),DateOnStore(RIS),LastUpdate(PIM),LastUpdate(CAT),HasSize,HasPrice,HasStock,HasStockShell,FirstStockAvailableDate,HasRestockingFlag,PDPUrl,IssueType,IssueDescription,AssignmentGroup,RestrictedCountries" | Out-File -filepath ($outFileName) -append
}

function Write-Product-Information() {
    foreach($line in $inFile) {
        $token = Get-Authorization-Token
        $headers = @{
            "asos-c-name"="Asos.Product.IncidentManagement.Tools.LocateStatusChecker"
            "asos-c-platform"="Product - dreamworks@asos.com"
            Authorization="Bearer $token"
            Accept= "*/*"
        }
        
        $lineTokens = $line.Split(",")
        $id = $lineTokens[0]
        $locateUrl = $pimUrl + $id
        
        $filterUrl = ""
        if ($lineTokens.Count -gt 1) {
            $filterValue = $lineTokens[1]
            if ($filterValue.StartsWith("FC", "InvariantCultureIgnoreCase")) {
                $filterUrl = "/fc/${filterValue}"
            } else {
                $filterUrl = "/store/${filterValue}"
            }
        }

        $locateUrl = "${locateUrl}${filterUrl}"

        $response = Invoke-RestMethod -Uri $locateUrl -Method Get -Headers $headers -StatusCodeVariable statusCode
        if ($statusCode -eq "200") {
            $productId = $response.psobject.properties.Where({$_.name -eq "productId"}).value
            $productStatus = $response.psobject.properties.Where({$_.name -eq "productStatus"}).value
            $productPublishedStatus = $response.psobject.properties.Where({$_.name -eq "productPublishedStatus"}).value
            $isHazmat = $response.psobject.properties.Where({$_.name -eq "isHazmat"}).value
            $dateOnStorePim = $response.psobject.properties.Where({$_.name -eq "productManagementDateOnStore"}).value
            $lastUpdatePim = $response.psobject.properties.Where({$_.name -eq "productManagementLastUpdatedDateTime"}).value
            $variantStoreData = $response.psobject.properties.Where({$_.name -eq "variantStoreData"}).value
            foreach ($variantStore in $variantStoreData) {
                $storeId = $variantStore.storeId
                $retailStoreId = $variantStore.retailStoreId
                $region = $variantStore.region
                $primaryWarehouse = $variantStore.primaryWarehouse
                $primaryCountryCode = $variantStore.primaryCountryCode
                $language = $variantStore.Language
                $productName = ($null -ne $variantStore.name) ? $variantStore.name.Replace(",", "_") : $null
                $lastUpdateCatalogue = $variantStore.catalogueLastUpdatedDateTime
                $isProductStoreDataAvailable = $variantStore.isProductStoreDataAvailable
                $isStoreRestricted = $variantStore.isStoreRestricted
                $pdpUrl = $variantStore.url
                foreach($variant in $variantStore.variants) {
                    $optionId = $variant.retailOptionId
                    $colourwayId = $variant.colourwayId
                    $variantId = $variant.variantId
                    $variantStatus = $variant.variantStatus
                    $variantPublishedStatus = $variant.variantPublishedStatus
                    $retailSkuId = $variant.retailSkuId
                    $isAvailable = $variant.isAvailable
                    $risAtsDate = $variant.retailIntegrationAvailableToSellDate
                    $isPrimaryCountryRestricted = $variant.isPrimaryCountryRestrictedRis
                    $risRestrictedCountries = ($null -ne $variant.retailIntegrationRestrictedCountryList) ? $variant.retailIntegrationRestrictedCountryList -join ";" : $null
                    $pimAtsDate = $variant.availableToSellDate
                    $pdtAtsDate = $variant.productAvailableToSellDate
                    $isOnQueryRis = $variant.isPrimaryCountryRestrictedRis
                    $isOnQueryCatalogue = $variant.productCatalogueIsOnQueryStatus
                    $isOnQueryPim = $variant.productManagementIsOnQueryStatus
                    $dateOnStoreCatalogue = $variant.catalogueDateOnStore
                    $dateOnStoreRis = $variant.retailIntegrationGoLiveDate
                    $hasSizeInfo = $variant.hasSize
                    $hasPrice = $variant.hasPrice
                    $hasRestockingFlag = $variant.hasRestockingFlag
                    $hasStock = $variant.hasStock
                    $hasStockShell = $variant.hasStockShell
                    $dateFirstStock = $variant.dateStockFirstStockAvailable
                    $currentIssue = $variant.currentIssue
                    $issueType = $currentIssue.type
                    $issueDescription = $currentIssue.description
                    $assignmentGroup = $currentIssue.issueResolver.assignmentGroup

                    Write-Output $id","$statusCode","$productId","$region","$primaryCountryCode","$primaryWarehouse","$productStatus","$productPublishedStatus","$storeId","$retailStoreId","$language","$productName","$isProductStoreDataAvailable","$isPrimaryCountryRestricted","$isStoreRestricted","$isHazmat","$optionId","$colourwayId","$variantId","$variantStatus","$variantPublishedStatus","$retailSkuId","$isAvailable","$risAtsDate","$pimAtsDate","$pdtAtsDate","$isOnQueryRis","$isOnQueryPim","$isOnQueryCatalogue","$dateOnStoreCatalogue","$dateOnStorePim","$dateOnStoreRis","$lastUpdatePim","$lastUpdateCatalogue","$hasSizeInfo","$hasPrice","$hasStock","$hasStockShell","$dateFirstStock","$hasRestockingFlag","$pdpUrl","$issueType","$issueDescription","$assignmentGroup","$risRestrictedCountries | Out-File -filepath ($outFileName) -append
                }
            }
        } else {
            Write-Output $id","$statusCode",,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,," | Out-File -filepath ($outFileName) -append
        }
    }
}

Write-FileHeader
Write-Product-Information

if (Get-Module -ListAvailable -Name ImportExcel) {
    & "$PSScriptRoot\format-locate-output.ps1" -inputCsvFilePath "$outFileName" 
}