$inFile = Get-Content .\inputs\locate-product-ids.txt
$timestamp = Get-Date -Format o | ForEach-Object { $_ -replace ":", "" } | ForEach-Object { $_ -replace "\.", "" } | ForEach-Object { $_ -replace "\+", "" }
$outFileName = ".\outputs\$timestamp-locate-product-results.csv"
$pimUrl = "https://product-wimp-v1.asoscloud.com/product/locate/v2/product/pid/"

function Get-Wimp-Authorization-Token() {
    $grantType = "client_credentials"
    $clientId = "9cfc6c2d-33c2-4948-9333-76e0b05b37f0"
    $applicationId = "830194ee-c723-4038-8052-f4f760487c93"
    $secret = "<insert-secret-here>"
    $clientInfo = "1"
    $scope = "api://$applicationId/.default"
    $tokenEndpoint = "https://login.microsoftonline.com/4af8322c-80ee-4819-a9ce-863d5afbea1c/oauth2/v2.0/token"
    $form = @{
        "scope" = $scope
        "grant_type" = $grantType
        "client_secret" = $secret
        "client_info" = $clientInfo
        "client_id" = $clientId
    }
    $response = Invoke-RestMethod -Uri $tokenEndpoint -Method Post -Body $form
    $accessToken = ($response).psobject.properties.Where({$_.name -eq "access_token"}).value
    # Write-Host $accessToken
    return $accessToken
}

function Write-FileHeader(){
    Write-Output "ReqId,Response,ProductId,Region,PrimaryWarehouse,State,Store,RetailStoreId,Language,ProductName,IsStoreProductDataAvailable,IsStoreRestricted,IsHazmat,OptionId,ColourwayId,VariantId,RetailSkuId,IsAvailable,AtsDate,OnQuery(PIM),OnQuery(CAT),DateOnStore(CAT),DateOnStore(PIM),LastUpdate(PIM),LastUpdate(CAT),HasSize,HasPrice,HasStock,HasStockShell,FirstStockAvailableDate,PDPUrl,IssueType,IssueDescription,AssignmentGroup" | Out-File -filepath ($outFileName) -append
}

function Write-WimpProduct-Information() {
    foreach($line in $inFile) {
        $token = Get-Wimp-Authorization-Token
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
            $isHazmat = $response.psobject.properties.Where({$_.name -eq "isHazmat"}).value
            $dateOnStorePim = $response.psobject.properties.Where({$_.name -eq "productManagementDateOnStore"}).value
            $lastUpdatePim = $response.psobject.properties.Where({$_.name -eq "productManagementLastUpdatedDateTime"}).value
            $variantStoreData = $response.psobject.properties.Where({$_.name -eq "variantStoreData"}).value
            foreach ($variantStore in $variantStoreData) {
                $storeId = $variantStore.storeId
                $retailStoreId = $variantStore.retailStoreId
                $region = $variantStore.region
                $primaryWarehouse = $variantStore.primaryWarehouse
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
                    $retailSkuId = $variant.retailSkuId
                    $isAvailable = $variant.isAvailable
                    $atsDate = $variant.availableToSellDate
                    $isOnQueryCatalogue = $variant.productCatalogueIsOnQueryStatus
                    $isOnQueryPim = $variant.productManagementIsOnQueryStatus
                    $dateOnStoreCatalogue = $variant.catalogueDateOnStore
                    $hasSizeInfo = $variant.hasSize
                    $hasPrice = $variant.hasPrice
                    $hasStock = $variant.hasStock
                    $hasStockShell = $variant.hasStockShell
                    $dateFirstStock = $variant.dateStockFirstStockAvailable
                    $currentIssue = $variant.currentIssue
                    $issueType = $currentIssue.type
                    $issueDescription = $currentIssue.description
                    $assignmentGroup = $currentIssue.issueResolver.assignmentGroup

                    Write-Output $id","$statusCode","$productId","$region","$primaryWarehouse","$productStatus","$storeId","$retailStoreId","$language","$productName","$isProductStoreDataAvailable","$isStoreRestricted","$isHazmat","$optionId","$colourwayId","$variantId","$retailSkuId","$isAvailable","$atsDate","$isOnQueryPim","$isOnQueryCatalogue","$dateOnStoreCatalogue","$dateOnStorePim","$lastUpdatePim","$lastUpdateCatalogue","$hasSizeInfo","$hasPrice","$hasStock","$hasStockShell","$dateFirstStock","$pdpUrl","$issueType","$issueDescription","$assignmentGroup | Out-File -filepath ($outFileName) -append
                }
            }    
        } else {
            Write-Output $id","$statusCode",,,,,,,,,,,,,,,,,,,,,,,,,,,,,," | Out-File -filepath ($outFileName) -append
        }
    }
}

Write-FileHeader
Write-WimpProduct-Information

if (Get-Module -ListAvailable -Name ImportExcel) {
    & "$PSScriptRoot\format-locate-output.ps1" -inputCsvFilePath "$outFileName" 
}