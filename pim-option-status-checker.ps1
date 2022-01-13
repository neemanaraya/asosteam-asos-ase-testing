$fileName = ".\outputs\pim-option-results.csv"

function Get-Pim-Authorization-Token() {
    $grantType = "client_credentials"
    $clientId = "9cfc6c2d-33c2-4948-9333-76e0b05b37f0"
    $secret = ""
    $resource = "https://api.asos.com"
    $tokenEndpoint = "https://login.microsoftonline.com/4af8322c-80ee-4819-a9ce-863d5afbea1c/oauth2/token"
    $form = @{
        "grant_type" = $grantType
        "client_id" = $clientId
        "client_secret" = $secret
        "resource" = $resource
    }
    $response = Invoke-WebRequest -Uri $tokenEndpoint -Method "POST" -Form $form -ContentType "multipart/form-data" -SkipCertificateCheck -SkipHttpErrorCheck
    $accessToken = ($response | ConvertFrom-Json).psobject.properties.Where({$_.name -eq "access_token"}).value
    return $accessToken
}

function Write-FileHeader(){
    Write-Host "OptionId,PimStatusCode,ProductId,PimProductStatus,PimPublishStatus,PimDateOnStore"
    Write-Output "OptionId,PimStatusCode,ProductId,PimProductStatus,PimPublishStatus,PimDateOnStore" | Out-File -filepath ($fileName) -append
}

function Write-PimProduct-Information() {
    foreach($optionId in Get-Content .\inputs\optionids.txt) {
        $token = Get-Pim-Authorization-Token
        $headers = @{
            "asos-c-name"="Asos.Product.IncidentManagement.Tools.PimOptionStatusChecker"
            "asos-c-platform"="Product - dreamworks@asos.com"
            Authorization="Bearer $token"
            Accept= "*/*"
        }
        $pimOptionUrl = "https://api.asos.com/productmanagement/product/v1/colourway/retailOptionID/" + $optionId
        $optionsResponse = Invoke-WebRequest -Uri $pimOptionUrl -Method "GET" -Headers $headers -SkipCertificateCheck -SkipHttpErrorCheck
        $optionsStatusCode = $optionsResponse.StatusCode
        $productId = $null
        $productStatus = $null
        $publishStatus = $null
        $dateOnStore = $null
        if ($optionsStatusCode -eq "200") {
            $optionsBody = ($optionsResponse | ConvertFrom-Json)
            $productId = $optionsBody.psobject.properties.Where({$_.name -eq "productID"}).value
            $productStatus = $optionsBody.psobject.properties.Where({$_.name -eq "productStatus"}).value
            $publishStatus = $optionsBody.psobject.properties.Where({$_.name -eq "publishStatus"}).value
            $pimProductUrl = "https://api.asos.com/productmanagement/product/v1/products/" + $productId
            $productResponse = Invoke-WebRequest -Uri $pimProductUrl -Method "GET" -Headers $headers -SkipCertificateCheck -SkipHttpErrorCheck
            $productStatusCode = $productResponse.StatusCode
            if ($productStatusCode -eq "200") {
                $productBody = ($productResponse | ConvertFrom-Json)
                $dateOnStore = $productBody.psobject.properties.Where({$_.name -eq "dateOnStore"}).value
                if ($dateOnStore -eq $null) {
                    $dateOnStore = "Not Present"
                }
            }
        }

        Write-Host $optionId","$optionsStatusCode","$productId","$productStatus","$publishStatus","$dateOnStore
        Write-Output $optionId","$optionsStatusCode","$productId","$productStatus","$publishStatus","$dateOnStore  | Out-File -filepath ($fileName) -append
    }
}
Write-FileHeader
Write-PimProduct-Information