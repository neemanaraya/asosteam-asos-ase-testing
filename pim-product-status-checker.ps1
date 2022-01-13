$fileName = ".\outputs\pim-product-results.csv"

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
    Write-Host "PimStatusCode,OptionId,ProductId,Name,PimProductStatus,PimPublishStatus,PimDateOnStore"
    Write-Output "PimStatusCode,OptionId,ProductId,Name,PimProductStatus,PimPublishStatus,PimDateOnStore" | Out-File -filepath ($fileName) -append
}

function Write-PimProduct-Information() {
    foreach($productId in Get-Content .\inputs\productids.txt) {
        $token = Get-Pim-Authorization-Token
        $headers = @{
            "asos-c-name"="Asos.Product.IncidentManagement.Tools.PimProductStatusChecker"
            "asos-c-platform"="Product - dreamworks@asos.com"
            Authorization="Bearer $token"
            Accept= "*/*"
        }
        $productStatus = $null
        $productName = $null
        $publishStatus = $null
        $dateOnStore = $null
        $optionId = $null
        $pimProductUrl = "https://api.asos.com/productmanagement/product/v1/products/" + $productId
        $productResponse = Invoke-WebRequest -Uri $pimProductUrl -Method "GET" -Headers $headers -SkipCertificateCheck -SkipHttpErrorCheck
        $productStatusCode = $productResponse.StatusCode
        if ($productStatusCode -eq "200") {
            $productBody = ($productResponse | ConvertFrom-Json)
            $productName = $productBody.psobject.properties.Where({$_.name -eq "productName"}).value
            $productStatus = $productBody.psobject.properties.Where({$_.name -eq "productStatus"}).value
            $publishStatus = $productBody.psobject.properties.Where({$_.name -eq "productManagementPublishedStatus"}).value
            $dateOnStore = $productBody.psobject.properties.Where({$_.name -eq "dateOnStore"}).value
            $colourways = $productBody.psobject.properties.Where({$_.name -eq "colourways"}).value
            $optionId = $colourways[0].retailOptionID
            if ($dateOnStore -eq $null) {
                $dateOnStore = "Not Present"
            }
        }

        Write-Host $productStatusCode","$optionId","$productId",""$productName"","$productStatus","$publishStatus","$dateOnStore
        Write-Output $productStatusCode","$optionId","$productId",""$productName"","$productStatus","$publishStatus","$dateOnStore  | Out-File -filepath ($fileName) -append
    }
}
Write-FileHeader
Write-PimProduct-Information