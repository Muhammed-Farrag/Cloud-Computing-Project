param(
    [string]$QuizTitle = "Cloud Computing Fundamentals",
    [string]$BucketName = "quiz-service-storage-dev-04e8d60e",
    [string]$AwsRegion = "us-east-1"
)

Write-Host "Quiz Upload to S3" -ForegroundColor Cyan
Write-Host ""

$quizId = "quiz-$(Get-Random -Minimum 1000000000 -Maximum 9999999999)"

$quizData = @{
    quiz_id = $quizId
    title = $QuizTitle
    description = "A comprehensive quiz on AWS and cloud concepts"
    creator_id = "instructor-001"
    duration_minutes = 30
    passing_score = 70
    questions = @(
        @{
            question_id = "q-1"
            type = "multiple_choice"
            text = "What does AWS stand for?"
            choices = @("Amazon Web Services", "Advanced Web System", "Amazon Web Solutions")
            correct_answer = "Amazon Web Services"
            points = 10
        },
        @{
            question_id = "q-2"
            type = "multiple_choice"
            text = "Which AWS service provides storage?"
            choices = @("EC2", "S3", "RDS", "Lambda")
            correct_answer = "S3"
            points = 10
        },
        @{
            question_id = "q-3"
            type = "multiple_choice"
            text = "What is the primary use of EC2?"
            choices = @("Storage", "Compute", "Database", "Networking")
            correct_answer = "Compute"
            points = 10
        },
        @{
            question_id = "q-4"
            type = "multiple_choice"
            text = "Which service is used for relational databases in AWS?"
            choices = @("DynamoDB", "RDS", "S3", "ElastiCache")
            correct_answer = "RDS"
            points = 10
        },
        @{
            question_id = "q-5"
            type = "multiple_choice"
            text = "What is cloud computing?"
            choices = @("Computing on-premise", "Delivery of computing services over the internet", "Using a local server")
            correct_answer = "Delivery of computing services over the internet"
            points = 10
        }
    )
    created_at = (Get-Date).ToUniversalTime().ToString("o")
    status = "published"
}

$quizJson = $quizData | ConvertTo-Json -Depth 10
$tempFile = Join-Path $env:TEMP "quiz-upload-$quizId.json"
$quizJson | Out-File -FilePath $tempFile -Encoding UTF8

Write-Host "Quiz Created:" -ForegroundColor Yellow
Write-Host "  ID: $quizId" -ForegroundColor Green
Write-Host "  Title: $($quizData.title)" -ForegroundColor Green
Write-Host "  Creator: $($quizData.creator_id)" -ForegroundColor Gray
Write-Host "  Questions: $($quizData.questions.Count)" -ForegroundColor Gray
Write-Host "  Size: $(([math]::Round((Get-Item $tempFile).Length / 1KB, 2))) KB" -ForegroundColor Gray
Write-Host ""

Write-Host "Uploading to S3..." -ForegroundColor Yellow
Write-Host "  Bucket: $BucketName" -ForegroundColor Gray
Write-Host "  Region: $AwsRegion" -ForegroundColor Gray
Write-Host ""

$s3Key = "quizzes/$quizId.json"

$result = aws s3 cp $tempFile "s3://$BucketName/$s3Key" --region $AwsRegion 2>&1

if ($LASTEXITCODE -eq 0) {
    Write-Host "Upload Successful!" -ForegroundColor Green
    Write-Host "  S3 Location: s3://$BucketName/$s3Key" -ForegroundColor Green
    Write-Host ""
    Write-Host "Quiz Structure:" -ForegroundColor Yellow
    Write-Host $quizJson -ForegroundColor Gray
    Write-Host ""
    
    Write-Host "Verifying in S3..." -ForegroundColor Yellow
    $listResult = aws s3 ls "s3://$BucketName/quizzes/" --region $AwsRegion
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Recent files in S3:" -ForegroundColor Green
        $listResult | Select-Object -Last 5 | ForEach-Object { Write-Host "  $_" -ForegroundColor Gray }
    }
}
else {
    Write-Host "Upload Failed: $result" -ForegroundColor Red
}

if (Test-Path $tempFile) {
    Remove-Item $tempFile -Force
}
