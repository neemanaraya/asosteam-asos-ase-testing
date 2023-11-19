# Asos.Product.IncidentManagement.Tools

## Pre-requisities

- PowerShell 7.x (winget install powershell -s winget)
- ImportExcel PS module (install-module ImportExcel), required for Excel Product Locate report export containing conditional formatting

## Description:
A small set of CLI tools to pull Product information from various sources and output to file/console.

## Tools include:
*pim-option-status-checker.ps1* - Given a line separated list of optionIds (stored in .\inputs\optionids.txt), pull out the PIM API Response status, Product Id, ProductStatus, PublishStatus, DateOnStore

*pim-product-status-checker.ps1* - Given a line separated list of productsIds (stored in .\inputs\productids.txt), pull out the PIM API Response status, Option Id, ProductStatus, PublishStatus, DateOnStore

*pim-sku-status-checker.ps1* - Given a line separated list of skuIds (stored in .\inputs\skuids.txt), pull out the PIM API Response status, Product Id, ProductStatus, PublishStatus, DateOnStore

*product-status-checker.ps1* - Given a line separated list of productIds (stored in .\inputs\productids.txt), pull out the Catalogue API ProductId, StatusCode, Additional (Error) Information

*locate-option-status-checker-v2.ps1* - Given a line separated list of optionIds (stored in .\inputs\locate-option-ids.txt), pull out the Locate v2 API response details in report format

*locate-product-status-checker-v2.ps1* - Given a line separated list of productIds (stored in .\inputs\locate-product-ids.txt), pull out the Locate v2 API response details in report format

*locate-sku-status-checker-v2.ps1* - Given a line separated list of skuIds (stored in .\inputs\locate-sku-ids.txt), pull out the Locate v2 API response details in report format

*format-locate-output.ps1* - If ImportExcel module is installed this will additionally generate a conditionally formatted Excel document alongside the CSV output from the Product Locate Status Checker scripts

## How to run:
1) Make sure your source input file has the necessary data, separating each item by a new line
2) For each script open the file and update the $secret = "" value (this can be taken from kv-pdt-devops-prod -> wimp-authorization-secret - Restricted to Product Platform members)
