function Get-LocateIdentity {
    param([string[]] $IdentityDetails)

    return @{
        "scope" = $IdentityDetails[4]
        "grant_type" = $IdentityDetails[0]
        "client_secret" = $IdentityDetails[2]
        "client_info" = $IdentityDetails[3]
        "client_id" = $IdentityDetails[1]
    }
}

Export-ModuleMember -Function Get-LocateIdentity

function Get-AuthorizationToken {
    param([string[]] $IdentityDetails)

    $tokenEndpoint = "https://login.microsoftonline.com/4af8322c-80ee-4819-a9ce-863d5afbea1c/oauth2/v2.0/token"
    $form = Get-LocateIdentity -IdentityDetails $IdentityDetails
    $response = Invoke-RestMethod -Uri $tokenEndpoint -Method Post -Body $form
    $accessToken = ($response).psobject.properties.Where({$_.name -eq "access_token"}).value
    # Write-Host $accessToken
    # exit 0
    return $accessToken
}

Export-ModuleMember -Function Get-AuthorizationToken

function Write-FileHeader {
    param([string] $OutFileName)

    Write-Output "ReqId,Response,ProductId,Region,PrimaryCountryCode,PrimaryWarehouse,ProductStatus,ProductPublishedStatus,HasRetailProductComposition,HasFabricConstruction,Store,RetailStoreId,Language,ProductName,IsStoreProductDataAvailable,IsPrimaryCountryRestricted,IsStoreRestricted,IsHazmat,OptionId,ColourwayId,VariantId,VariantStatus,VariantPublishedStatus,RetailSkuId,IsAvailable,AtsDate(RIS),AtsDate(PIM),AtsDate(CAT),OnQuery(RIS),OnQuery(PIM),OnQuery(CAT),DateOnStore(CAT),DateOnStore(PIM),DateOnStore(RIS),LastUpdate(PIM),LastUpdate(CAT),HasSize,HasPrice,HasStock(CAT),HasStock(S&F),HasStockShell,FirstStockAvailableDate,HasRestockingFlag,SellerId(S&F),PDPUrl,IssueType,IssueDescription,AssignmentGroup,RestrictedCountries" | Out-File -filepath ($OutFileName) -append
}

Export-ModuleMember -Function Write-FileHeader

function Write-FileBlankLine {
    param(
        [string] $Id,
        [string] $StatusCode,
        [string] $OutFileName
    )

    Write-Output $id","$statusCode",,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,," | Out-File -filepath ($OutFileName) -append
}

Export-ModuleMember -Function Write-FileBlankLine

function Write-ProductInformation {
    param(
        [string[]] $InFile,
        [string[]] $IdentityDetails,
        [string] $LocateBaseUrl,
        [string] $OutFileName
    )
    foreach($line in $InFile) {
        $token = Get-AuthorizationToken -IdentityDetails $IdentityDetails
        $headers = @{
            "asos-c-name"="Asos.Product.IncidentManagement.Tools.LocateStatusChecker"
            "asos-c-platform"="Product - dreamworks@asos.com"
            "asos-c-user"=(Get-CimInstance Win32_ComputerSystem).username
            Authorization="Bearer $token"
            Accept= "*/*"
        }
        
        $lineTokens = $line.Split(",")
        $id = $lineTokens[0]
        $locateUrl = $LocateBaseUrl + $id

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
            $hasRetailProductComposition = $response.psobject.properties.Where({$_.name -eq "hasRetailProductComposition"}).value
            $hasFabricConstruction = $response.psobject.properties.Where({$_.name -eq "hasFabricConstruction"}).value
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
                    $risRestrictedCountries = ($variant.retailIntegrationRestrictedCountryList) ? $variant.retailIntegrationRestrictedCountryList -join ";" : "None"
                    $pimAtsDate = $variant.availableToSellDate
                    $pdtAtsDate = $variant.productAvailableToSellDate
                    $isOnQueryRis = $variant.retailIntegrationIsOnQueryStatus
                    $isOnQueryCatalogue = $variant.productCatalogueIsOnQueryStatus
                    $isOnQueryPim = $variant.productManagementIsOnQueryStatus
                    $dateOnStoreCatalogue = $variant.catalogueDateOnStore
                    $dateOnStoreRis = $variant.retailIntegrationGoLiveDate
                    $hasSizeInfo = $variant.hasSize
                    $hasPrice = $variant.hasPrice
                    $hasRestockingFlag = $variant.hasRestockingFlag
                    $hasStockCatalogue = $variant.hasStock
                    $hasStockSnF = $variant.stockAndFulfilmentHasStock
                    $hasStockShell = $variant.hasStockShell
                    $dateFirstStock = $variant.dateStockFirstStockAvailable
                    $sellerIdSnF = ($null -ne $variant.stockAndFulfilmentCurrentSellerId) ? $variant.stockAndFulfilmentCurrentSellerId : "None"
                    $currentIssue = $variant.currentIssue
                    $issueType = $currentIssue.type
                    $issueDescription = $currentIssue.description
                    $assignmentGroup = $currentIssue.issueResolver.assignmentGroup

                    Write-Output $id","$statusCode","$productId","$region","$primaryCountryCode","$primaryWarehouse","$productStatus","$productPublishedStatus","$hasRetailProductComposition","$hasFabricConstruction","$storeId","$retailStoreId","$language","$productName","$isProductStoreDataAvailable","$isPrimaryCountryRestricted","$isStoreRestricted","$isHazmat","$optionId","$colourwayId","$variantId","$variantStatus","$variantPublishedStatus","$retailSkuId","$isAvailable","$risAtsDate","$pimAtsDate","$pdtAtsDate","$isOnQueryRis","$isOnQueryPim","$isOnQueryCatalogue","$dateOnStoreCatalogue","$dateOnStorePim","$dateOnStoreRis","$lastUpdatePim","$lastUpdateCatalogue","$hasSizeInfo","$hasPrice","$hasStockCatalogue","$hasStockSnF","$hasStockShell","$dateFirstStock","$hasRestockingFlag","$sellerIdSnF","$pdpUrl","$issueType","$issueDescription","$assignmentGroup","$risRestrictedCountries | Out-File -filepath ($OutFileName) -append
                }
            }
        } else {
            Write-FileBlankLine -Id $id -StatusCode $statusCode -OutFileName $OutFileName 
        }
    }
}

Export-ModuleMember -Function Write-ProductInformation