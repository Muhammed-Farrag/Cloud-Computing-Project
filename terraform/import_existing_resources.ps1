# Import Existing Resources into Terraform State
# Run this script to import resources that were already created in AWS

# Import Secrets Manager Secrets
Write-Host "Importing Secrets Manager Secrets..." -ForegroundColor Green

terraform import aws_secretsmanager_secret.document_reader_db "/dev/document-reader/db-credentials"
terraform import aws_secretsmanager_secret.quiz_db "/dev/quiz/db-credentials"
terraform import aws_secretsmanager_secret.chat_db "/dev/chat/db-credentials"
terraform import aws_secretsmanager_secret.stt_db "/dev/stt/db-credentials"
terraform import aws_secretsmanager_secret.tts_db "/dev/tts/db-credentials"

Write-Host "Importing WAF Web ACL..." -ForegroundColor Green

# Get WAF Web ACL ID
$WAF_ID = aws wafv2 list-web-acls --scope REGIONAL --region us-east-1 --query "WebACLs[?Name=='cloud-learning-alb-waf'].Id" --output text
if ($WAF_ID) {
    terraform import "aws_wafv2_web_acl.alb_waf" "$WAF_ID/REGIONAL"
    Write-Host "WAF imported successfully (ID: $WAF_ID)" -ForegroundColor Green
} else {
    Write-Host "WAF not found, will create new one" -ForegroundColor Yellow
}

Write-Host "Import complete! Run 'terraform plan' to verify" -ForegroundColor Green
