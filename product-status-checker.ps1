$fileName = ".\outputs\cat-results.csv"

Write-Output "ProductId,ProductName,StatusCode,Additional Information"  | Out-File -filepath ($fileName) -append

$headers = @{
    "asos-c-name"="Asos.Product.IncidentManagement.Tools.CatalogueStatusChecker"
    "asos-c-platform"="Product - dreamworks@asos.com"
    Accept= "*/*"
}

foreach($productId in Get-Content .\inputs\productids.txt) {
    $antiCache = Get-Date -format "yyyyMMddHHmmssfff"
    $catUrl = "https://asos-prod-eun-pdt-catalogue-api.cloudapp.net/product/catalogue/v3/products/" + $productId + "?store=COM&anti-cache=" + $antiCache
    
    $response = Invoke-WebRequest -Uri $catUrl -Method "GET" -Headers $headers -SkipCertificateCheck -SkipHttpErrorCheck
    $statusCode = $response.StatusCode

    $productName = $null
    $additionalInfo = $null
    $body = ($response | ConvertFrom-Json)
    if ($statusCode -eq "200") {
        $productName = $body.psobject.properties.Where({$_.name -eq "name"}).value
    } else {
        $additionalInfo = $body.psobject.properties.Where({$_.name -eq "errorMessage"}).value
    }
    
    Write-Output $productId",""$productName"","$statusCode",""$additionalInfo"""  | Out-File -filepath ($fileName) -append
}