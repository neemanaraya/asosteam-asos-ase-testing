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
    #Write-Host $accessToken
    return $accessToken
}

function Write-FileHeader(){
    Write-Output "ReqId,Response,ProductId,OptionId,Region,PrimaryWarehouse,State,Store,ProductName,IsStoreRestricted,IsHazmat,VariantId,IsAvailable,AtsDate,OnQuery(PIM),OnQuery(CAT),DateOnStore(CAT),DateOnStore(PIM),LastUpdate(PIM),LastUpdate(CAT),HasSize,HasPrice,HasStock,FirstStockAvailableDate,PDPUrl" | Out-File -filepath ($outFileName) -append
}

function Write-WimpProduct-Information() {
    foreach($id in $inFile) {
        $token = Get-Wimp-Authorization-Token
        $headers = @{
            "asos-c-name"="Asos.Product.IncidentManagement.Tools.LocateStatusChecker"
            "asos-c-platform"="Product - dreamworks@asos.com"
            Authorization="Bearer $token"
            Accept= "*/*"
        }
        $locateUrl = $pimUrl + $id
        $response = Invoke-RestMethod -Uri $locateUrl -Method Get -Headers $headers -StatusCodeVariable statusCode
        if ($statusCode -eq "200") {
            $productId = $response.psobject.properties.Where({$_.name -eq "productId"}).value
            $optionId = $response.psobject.properties.Where({$_.name -eq "optionId"}).value
            $productStatus = $response.psobject.properties.Where({$_.name -eq "productStatus"}).value
            $isHazmat = $response.psobject.properties.Where({$_.name -eq "isHazmat"}).value
            $dateOnStorePim = $response.psobject.properties.Where({$_.name -eq "productManagementDateOnStore"}).value
            $lastUpdatePim = $response.psobject.properties.Where({$_.name -eq "productManagementLastUpdatedDateTime"}).value
            $variantStoreData = $response.psobject.properties.Where({$_.name -eq "variantStoreData"}).value
            foreach ($variantStore in $variantStoreData) {
                $storeId = $variantStore.storeId
                $region = $variantStore.region
                $primaryWarehouse = $variantStore.primaryWarehouse
                $productName = ($null -ne $variantStore.name) ? $variantStore.name.Replace(",", "_") : $null
                $lastUpdateCatalogue = $variantStore.catalogueLastUpdatedDateTime
                $isStoreRestricted = $variantStore.isStoreRestricted
                $pdpUrl = $variantStore.url
                foreach($variant in $variantStore.variants) {
                    $variantId = $variant.variantId
                    $isAvailable = $variant.isAvailable
                    $atsDate = $variant.availableToSellDate
                    $isOnQueryCatalogue = $variant.productCatalogueIsOnQueryStatus
                    $isOnQueryPim = $variant.productManagementIsOnQueryStatus
                    $dateOnStoreCatalogue = $variant.catalogueDateOnStore
                    $hasSizeInfo = $variant.hasSize
                    $hasPrice = $variant.hasPrice
                    $hasStock = $variant.hasStock
                    $dateFirstStock = $variant.dateStockFirstStockAvailable

                    Write-Output $id","$statusCode","$productId","$optionId","$region","$primaryWarehouse","$productStatus","$storeId","$productName","$isStoreRestricted","$isHazmat","$variantId","$isAvailable","$atsDate","$isOnQueryPim","$isOnQueryCatalogue","$dateOnStoreCatalogue","$dateOnStorePim","$lastUpdatePim","$lastUpdateCatalogue","$hasSizeInfo","$hasPrice","$hasStock","$dateFirstStock","$pdpUrl | Out-File -filepath ($outFileName) -append
                }
            }    
        } else {
            Write-Output $id","$statusCode",,,,,,,,,,,,,,,,,,,,,,," | Out-File -filepath ($outFileName) -append
        }
    }
}

Write-FileHeader
Write-WimpProduct-Information