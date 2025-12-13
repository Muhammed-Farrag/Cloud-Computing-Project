param([string]$CreatorId = "instructor-001", [string]$StudentId = "student-001")

Write-Host "Quiz Service Test" -ForegroundColor Cyan
Write-Host ""

# Create quiz
Write-Host "Step 1: Creating quiz..." -ForegroundColor Yellow
$quizBody = @{
    title = "Cloud Computing Fundamentals"
    description = "Test quiz for cloud concepts"
    creator_id = $CreatorId
    duration_minutes = 30
    passing_score = 70
} | ConvertTo-Json

$quizResp = Invoke-WebRequest -Uri http://localhost:8005/api/quiz/quizzes -Method POST -ContentType application/json -Body $quizBody -ErrorAction Stop
$quiz = $quizResp.Content | ConvertFrom-Json
$quizId = $quiz.quiz_id

Write-Host "✓ Quiz created: $quizId" -ForegroundColor Green
Write-Host "  Title: $($quiz.title)" -ForegroundColor Gray
Write-Host ""

# Add questions
Write-Host "Step 2: Adding questions..." -ForegroundColor Yellow
$q1Body = @{
    question_text = "What is cloud computing?"
    question_type = "multiple_choice"
    correct_answer = "Internet-based computing resources"
    points = 10
} | ConvertTo-Json

$q1Resp = Invoke-WebRequest -Uri "http://localhost:8005/api/quiz/quizzes/$quizId/questions" -Method POST -ContentType application/json -Body $q1Body -ErrorAction Stop
$q1 = $q1Resp.Content | ConvertFrom-Json
$q1Id = $q1.id
Write-Host "✓ Question 1 added" -ForegroundColor Green

$q2Body = @{
    question_text = "Which AWS service is used for storage?"
    question_type = "multiple_choice"
    correct_answer = "S3"
    points = 10
} | ConvertTo-Json

$q2Resp = Invoke-WebRequest -Uri "http://localhost:8005/api/quiz/quizzes/$quizId/questions" -Method POST -ContentType application/json -Body $q2Body -ErrorAction Stop
$q2 = $q2Resp.Content | ConvertFrom-Json
$q2Id = $q2.id
Write-Host "✓ Question 2 added" -ForegroundColor Green
Write-Host ""

# Retrieve quiz details
Write-Host "Step 3: Retrieving quiz details..." -ForegroundColor Yellow
$detailsResp = Invoke-WebRequest -Uri "http://localhost:8005/api/quiz/quizzes/$quizId" -Method GET -ErrorAction Stop
$details = $detailsResp.Content | ConvertFrom-Json
Write-Host "✓ Quiz details retrieved" -ForegroundColor Green
Write-Host "  Title: $($details.title)" -ForegroundColor Gray
Write-Host "  Duration: $($details.duration_minutes) minutes" -ForegroundColor Gray
Write-Host "  Passing Score: $($details.passing_score)%" -ForegroundColor Gray
Write-Host ""

# Start attempt
Write-Host "Step 4: Starting quiz attempt..." -ForegroundColor Yellow
$attemptBody = @{
    student_id = $StudentId
} | ConvertTo-Json

$attemptResp = Invoke-WebRequest -Uri "http://localhost:8005/api/quiz/quizzes/$quizId/attempt" -Method POST -ContentType application/json -Body $attemptBody -ErrorAction Stop
$attempt = $attemptResp.Content | ConvertFrom-Json
$attemptId = $attempt.id
Write-Host "✓ Attempt started: $attemptId" -ForegroundColor Green
Write-Host "  Student: $($attempt.student_id)" -ForegroundColor Gray
Write-Host "  Status: $($attempt.status)" -ForegroundColor Gray
Write-Host ""

# Submit answers
Write-Host "Step 5: Submitting answers..." -ForegroundColor Yellow
$answersBody = @{
    answers = @(
        @{ question_id = $q1Id; answer = "Internet-based computing resources" },
        @{ question_id = $q2Id; answer = "S3" }
    )
} | ConvertTo-Json

$submitResp = Invoke-WebRequest -Uri "http://localhost:8005/api/quiz/attempts/$attemptId/submit" -Method POST -ContentType application/json -Body $answersBody -ErrorAction Stop
$result = $submitResp.Content | ConvertFrom-Json
Write-Host "✓ Quiz submitted" -ForegroundColor Green
Write-Host "  Score: $($result.score) / $($result.total_points)" -ForegroundColor Green
$percent = if ($result.total_points -gt 0) { [math]::Round(($result.score / $result.total_points * 100), 1) } else { 0 }
Write-Host "  Percentage: $percent%" -ForegroundColor Green
Write-Host "  Passed: $(if ($result.passed) { 'Yes ✓' } else { 'No ✗' })" -ForegroundColor $(if ($result.passed) { 'Green' } else { 'Red' })
Write-Host ""

# Get analytics
Write-Host "Step 6: Retrieving analytics..." -ForegroundColor Yellow
try {
    $analyticsResp = Invoke-WebRequest -Uri "http://localhost:8005/api/quiz/student/$StudentId/analytics" -Method GET -ErrorAction Stop
    $analytics = $analyticsResp.Content | ConvertFrom-Json
    Write-Host "✓ Analytics retrieved" -ForegroundColor Green
    Write-Host "  Total Attempts: $($analytics.total_attempts)" -ForegroundColor Gray
    Write-Host "  Average Score: $($analytics.average_score)%" -ForegroundColor Gray
}
catch {
    Write-Host "  (Analytics not yet available)" -ForegroundColor Gray
}
Write-Host ""

# Get leaderboard
Write-Host "Step 7: Retrieving leaderboard..." -ForegroundColor Yellow
try {
    $leaderResp = Invoke-WebRequest -Uri http://localhost:8005/api/quiz/leaderboard -Method GET -ErrorAction Stop
    $leaderboard = $leaderResp.Content | ConvertFrom-Json
    Write-Host "✓ Leaderboard retrieved" -ForegroundColor Green
    if ($leaderboard.students -and $leaderboard.students.Count -gt 0) {
        Write-Host "  Top Students:" -ForegroundColor Gray
        for ($i = 0; $i -lt [Math]::Min(3, $leaderboard.students.Count); $i++) {
            Write-Host "    $($i+1). $($leaderboard.students[$i].student_id) - $($leaderboard.students[$i].average_score)%" -ForegroundColor Gray
        }
    }
}
catch {
    Write-Host "  (Leaderboard not yet available)" -ForegroundColor Gray
}

Write-Host ""
Write-Host "Quiz Service Testing Complete!" -ForegroundColor Cyan
