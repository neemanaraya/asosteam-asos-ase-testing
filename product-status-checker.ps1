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
    
    $response = Invoke-RestMethod -Uri $catUrl -Method Get -Headers $headers -StatusCodeVariable statusCode

    $productName = $null
    $additionalInfo = $null
    if ($statusCode -eq "200") {
        $productName = $response.psobject.properties.Where({$_.name -eq "name"}).value
    } else {
        $additionalInfo = $response.psobject.properties.Where({$_.name -eq "errorMessage"}).value
    }
    
    Write-Output $productId",""$productName"","$statusCode",""$additionalInfo"""  | Out-File -filepath ($fileName) -append
}