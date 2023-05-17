$inFile = Get-Content .\inputs\sqs-variant-ids.txt
$timestamp = Get-Date -Format o | ForEach-Object { $_ -replace ":", "" } | ForEach-Object { $_ -replace "\.", "" } | ForEach-Object { $_ -replace "\+", "" }
$outFileName = ".\outputs\$timestamp-sqs-variant-results.csv"
$targetUrl = "https://asos-pd-stk-stockquantity.asoscloud.com/stockquantity/v1/regionstock?regionId="

function Get-Authorization-Token() {
    $grantType = "client_credentials"
    $clientId = "2d85f33f-5326-4c79-b303-e5b11a630cc9"
    $applicationId = "dd3ff20d-4990-4ce3-9355-ebc4ff022f6d"
    $secret = "<insert-secret-here>"
    $clientInfo = "1"
    $scope = "api://$applicationId/.default"
    $resource = "https://asos-pd-stk-stockquantity.asoscloud.com"
    $tokenEndpoint = "https://login.microsoftonline.com/ASOS1.onmicrosoft.com/oauth2/token"
    $form = @{
        "scope" = $scope
        "grant_type" = $grantType
        "client_secret" = $secret
        "client_info" = $clientInfo
        "client_id" = $clientId
        "resource" = $resource
    }
    $response = Invoke-RestMethod -Uri $tokenEndpoint -Method Post -Body $form
    $accessToken = ($response).psobject.properties.Where({$_.name -eq "access_token"}).value
    # Write-Host $accessToken
    return $accessToken
}

function Write-FileHeader(){
    Write-Output "VariantId,Response,RegionId,StockLevel,StockStatus,Source,Seller,Warehouse,DateModified,Location,Quantity,Location,Quantity" | Out-File -filepath ($outFileName) -append
}

function Write-Stock-Information() {
    foreach($line in $inFile) {
        $token = Get-Authorization-Token
        $headers = @{
            "asos-c-name"="Asos.Product.IncidentManagement.Tools.SQSStockStatusChecker"
            "asos-c-platform"="Product - dreamworks@asos.com"
            Authorization="Bearer $token"
            Accept= "*/*"
        }
        
        $regionId, $variantIds = $line.Split(",")
        $variantIds =  $variantIds -join ","  
        $url = $targetUrl + $regionId + '&variantIds=' + $variantIds

        $response = Invoke-RestMethod -Uri $url -Method Get -Headers $headers -StatusCodeVariable statusCode

        if ($statusCode -eq "200") {
            $regionStocks = $response.psobject.properties.Where({$_.name -eq "RegionStocks"}).value
            foreach ($regionStock in $regionStocks) {
                $variantId = $regionStock.variantId
                $regionId = $regionStock.stockRegionId
                $level = $regionStock.stockLevel
                $status = $regionStock.status
                $source = $regionStock.source ?? "ASOS"
                $seller = $regionStock.seller ?? "ASOS"
                $warehouse = $regionStock.warehouse ?? "Primary"
                $dateModified = $regionStock.dateModified
                $locations = $regionStock.constituentLocationStock
                $locationData = ""
                if ($locations.Count -gt 0) {
                    for ($i=0; $i -le $locations.Count; $i++) {
                        if ($locations[$i].location -eq $null ) {
                            continue
                        }
                        $locationData = $locationData + "," + $locations[$i].location + "," + $locations[$i].quantity
                    }
                }
                Write-Output $variantId","$statusCode","$regionId","$level","$status","$source","$seller","$warehouse","$dateModified$locationData | Out-File -filepath ($outFileName) -append
            }    
        } else {
            Write-Output $variantId","$statusCode",,,,,,," | Out-File -filepath ($outFileName) -append
        }
    }
}

Write-FileHeader
Write-Stock-Information