$inFile = Get-Content .\inputs\productids-wimp.txt
$outFileName = ".\outputs\wimp-product-results.csv"

function Get-Wimp-Authorization-Token() {
    $grantType = "client_credentials"
    $clientId = "9cfc6c2d-33c2-4948-9333-76e0b05b37f0"
    $applicationId = "830194ee-c723-4038-8052-f4f760487c93"
    $secret = ""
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
    $response = Invoke-WebRequest -Uri $tokenEndpoint -Method "POST" -Form $form -ContentType "multipart/form-data" -SkipCertificateCheck -SkipHttpErrorCheck
    $accessToken = ($response | ConvertFrom-Json).psobject.properties.Where({$_.name -eq "access_token"}).value
    return $accessToken
}

function Write-FileHeader(){
    #Write-Host "ProductId,WimpStatusCode,ProductId,WimpProductStatus,Store,Translations available?,Has prices?,Has stock?,Has sizing information?,Is Store restricted?"
    Write-Output "ProductId,WimpStatusCode,ProductId,WimpProductStatus,Store,Translations available?,Has prices?,Has stock?,Has sizing information?,Is Store restricted?" | Out-File -filepath ($outFileName) -append
}

function Write-WimpProduct-Information() {
    foreach($productId in $inFile) {
        $token = Get-Wimp-Authorization-Token
        $headers = @{
            "asos-c-name"="Asos.Product.IncidentManagement.Tools.WimpOptionStatusChecker"
            "asos-c-platform"="Product - dreamworks@asos.com"
            Authorization="Bearer $token"
            Accept= "*/*"
        }
        $wimpProductUrl = "https://product-wimp-v1.asoscloud.com/product/locate/v1/product/pid/" + $productId
        $wimpResponse = Invoke-WebRequest -Uri $wimpProductUrl -Method "GET" -Headers $headers -SkipCertificateCheck -SkipHttpErrorCheck
        $wimpResponseStatusCode = $wimpResponse.StatusCode
        $productId = $null
        $productStatus = $null
        $publishStatus = $null
        $dateOnStore = $null
        if ($wimpResponseStatusCode -eq "200") {
            $wimpBody = ($wimpResponse | ConvertFrom-Json)
            $productId = $wimpBody.psobject.properties.Where({$_.name -eq "productId"}).value
            $productStatus = $wimpBody.psobject.properties.Where({$_.name -eq "productStatus"}).value
            $storeData = $wimpBody.psobject.properties.Where({$_.name -eq "productStoreData"}).value
            foreach ($store in $storeData) {
                $storeId = $store.store
                $hasTranslations = $store.name
                $hasPrices = $store.price
                $hasStock = $store.stock
                $hasSizeInfo = $store.size
                $isStoreRestricted = $store.restriction
                #Write-Host $productId","$wimpResponseStatusCode","$productId","$productStatus","$storeId","$hasTranslations","$hasPrices","$hasStock","$hasSizeInfo","$isStoreRestricted
                Write-Output $productId","$wimpResponseStatusCode","$productId","$productStatus","$storeId","""$hasTranslations""","$hasPrices","$hasStock","$hasSizeInfo","$isStoreRestricted | Out-File -filepath ($outFileName) -append
            }
        } else {
            #Write-Host $productId","$wimpResponseStatusCode",,,,,,,"
            Write-Output $productId","$optionsSwimpResponseStatusCodetatusCode",,,,,,," | Out-File -filepath ($outFileName) -append
        }
    }
}

Write-FileHeader
Write-WimpProduct-Information