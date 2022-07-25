$fileName = ".\outputs\pim-sku-results.csv"

function Get-Pim-Authorization-Token() {
    $grantType = "client_credentials"
    $clientId = "9cfc6c2d-33c2-4948-9333-76e0b05b37f0"
    $secret = "<insert-secret-here>"
    $resource = "https://api.asos.com"
    $tokenEndpoint = "https://login.microsoftonline.com/4af8322c-80ee-4819-a9ce-863d5afbea1c/oauth2/token"
    $form = @{
        "grant_type" = $grantType
        "client_id" = $clientId
        "client_secret" = $secret
        "resource" = $resource
    }

    $response = Invoke-RestMethod -Uri $tokenEndpoint -Method Post -Body $form
    $accessToken = ($response).psobject.properties.Where({$_.name -eq "access_token"}).value
    return $accessToken
}

function Write-FileHeader(){
    Write-Host "SkuId,PimStatusCode,ProductId,PimProductStatus,PimPublishStatus,PimDateOnStore"
    Write-Output "SkuId,PimStatusCode,ProductId,PimProductStatus,PimPublishStatus,PimDateOnStore" | Out-File -filepath ($fileName) -append
}

function Write-PimProduct-Information() {
    foreach($skuId in Get-Content .\inputs\skuids.txt) {
        $token = Get-Pim-Authorization-Token
        $headers = @{
            "asos-c-name"="Asos.Product.IncidentManagement.Tools.PimSkuStatusChecker"
            "asos-c-platform"="Product - dreamworks@asos.com"
            Authorization="Bearer $token"
            Accept= "*/*"
        }
        $pimSkuUrl = "https://api.asos.com/productmanagement/product/v1/variant/retailskuid/" + $skuId
        $skusResponse = Invoke-RestMethod -Uri $pimSkuUrl -Method Get -Headers $headers -StatusCodeVariable skusStatusCode
        $productId = $null
        $productStatus = $null
        $publishStatus = $null
        $dateOnStore = $null
        if ($skusStatusCode -eq "200") {
            $productId = $skusResponse.psobject.properties.Where({$_.name -eq "productID"}).value
            $productStatus = $skusResponse.psobject.properties.Where({$_.name -eq "productStatus"}).value
            $publishStatus = $skusResponse.psobject.properties.Where({$_.name -eq "publishStatus"}).value
            $pimProductUrl = "https://api.asos.com/productmanagement/product/v1/products/" + $productId
            $productResponse = Invoke-RestMethod -Uri $pimProductUrl -Method Get -Headers $headers -StatusCodeVariable productStatusCode
            if ($productStatusCode -eq "200") {
                $dateOnStore = $productResponse.psobject.properties.Where({$_.name -eq "dateOnStore"}).value
                if ($dateOnStore -eq $null) {
                    $dateOnStore = "Not Present"
                }
            }
        }

        Write-Host $SkuId","$skusStatusCode","$productId","$productStatus","$publishStatus","$dateOnStore
        Write-Output $SkuId","$skusStatusCode","$productId","$productStatus","$publishStatus","$dateOnStore  | Out-File -filepath ($fileName) -append
    }
}
Write-FileHeader
Write-PimProduct-Information