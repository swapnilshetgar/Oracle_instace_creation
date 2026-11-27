$TENANCY_ID   = "   "
$SSH_KEY_FILE = "$HOME\.ssh\id_rsa.pub"
$DISPLAY_NAME = "Free-ARM-Server"
$SHAPE_CONFIG = '{"ocpus": 4, "memoryInGBs": 24}'

# Agar SSH key nahi hai toh automatic bana dega
if (-Not (Test-Path $SSH_KEY_FILE)) {
    Write-Host "SSH key banayi ja rahi hai..." -ForegroundColor Cyan
    mkdir -Force "$HOME\.ssh" | Out-Null
    ssh-keygen -t rsa -b 4096 -f "$HOME\.ssh\id_rsa" -N '""'
}

Write-Host "OCI account se AD, Subnet aur Ubuntu ARM Image IDs nikali ja rahi hain..." -ForegroundColor Cyan

$AD_NAME   = oci iam availability-domain list --compartment-id $TENANCY_ID --query "data[0].name" --raw-output
$SUBNET_ID = oci network subnet list --compartment-id $TENANCY_ID --query "data[0].id" --raw-output
$IMAGE_ID  = oci compute image list --compartment-id $TENANCY_ID --operating-system "Canonical Ubuntu" --shape "VM.Standard.A1.Flex" --limit 1 --query "data[0].id" --raw-output

Write-Host "AD Name   : $AD_NAME" -ForegroundColor Gray
Write-Host "Subnet ID : $SUBNET_ID" -ForegroundColor Gray
Write-Host "Image ID  : $IMAGE_ID" -ForegroundColor Gray

if ([string]::IsNullOrWhiteSpace($SUBNET_ID) -or [string]::IsNullOrWhiteSpace($IMAGE_ID)) {
    Write-Host "ERROR: Subnet ID ya Image ID empty hai! Pehle VCN/Subnet check karein." -ForegroundColor Red
    exit
}

while ($true) {
    $time = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Write-Host "[$time] Mumbai region mein Free ARM Server launch try kiya ja raha hai..." -ForegroundColor Yellow

    $result = oci compute instance launch `
        --availability-domain $AD_NAME `
        --compartment-id $TENANCY_ID `
        --shape "VM.Standard.A1.Flex" `
        --shape-config $SHAPE_CONFIG `
        --subnet-id $SUBNET_ID `
        --image-id $IMAGE_ID `
        --assign-public-ip true `
        --display-name $DISPLAY_NAME `
        --ssh-authorized-keys-file $SSH_KEY_FILE 2>&1

    if ($LASTEXITCODE -eq 0) {
        Write-Host "[$time] SUCCESS! Free ARM Server create ho gaya hai!" -ForegroundColor Green
        Write-Output $result
        break
    }
    else {
        Write-Host "[$time] Abhi capacity nahi hai. Error details:" -ForegroundColor Red
        Write-Host $result
        Write-Host "5 minute (300 seconds) baad dobara try hoga..." -ForegroundColor Gray
        Start-Sleep -Seconds 300
    }
}