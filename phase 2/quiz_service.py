"""
Quiz Service Microservice
Manages quizzes, questions, attempts, and analytics
Integrates with document reader for study content
"""

import os
import json
import time
from typing import Dict, Any, List
from flask import Flask, request, jsonify
from flask_cors import CORS
from dotenv import load_dotenv

from base_service import (
    DatabaseConnection, S3Manager, KafkaManager, ServiceConfig,
    get_timestamp, log_request, logger
)

# Load environment variables
load_dotenv()

app = Flask(__name__)
CORS(app)

# Initialize service components
db_config = ServiceConfig.get_db_config("documents_and_quiz")
db = DatabaseConnection(**db_config) if db_config.get("host") else None

s3_manager = S3Manager(ServiceConfig.get_s3_bucket("quiz"))
kafka_manager = KafkaManager(ServiceConfig.get_kafka_servers())

# Health check flag
SERVICE_READY = False


def initialize_service():
    """Initialize service connections"""
    global SERVICE_READY
    try:
        if db:
            db.connect()
        SERVICE_READY = True
        logger.info("Quiz Service initialized successfully")
    except Exception as e:
        logger.error(f"Service initialization error: {str(e)}")
        SERVICE_READY = False


# Initialize on startup
with app.app_context():
    initialize_service()


@app.route("/health", methods=["GET"])
def health_check():
    """Health check endpoint"""
    return jsonify({
        "status": "healthy" if SERVICE_READY else "unhealthy",
        "service": "quiz-service",
        "timestamp": get_timestamp()
    }), 200 if SERVICE_READY else 503


@app.route("/api/quiz/quizzes", methods=["POST"])
@app.route("/quiz/generate", methods=["POST"])  # Legacy endpoint for web app compatibility
def create_quiz():
    """
    Create a new quiz
    Request: { "title": "...", "description": "...", "creator_id": "..." }
    Response: { "quiz_id": "...", "created_at": "..." }
    """
    start_time = time.time()
    
    try:
        data = request.get_json() or {}
        # Support multiple field name variations for compatibility
        title = data.get("title") or data.get("quiz_title") or "Generated Quiz"
        title = title.strip() if title else "Generated Quiz"
        description = data.get("description", "").strip()
        creator_id = data.get("creator_id") or data.get("user_id") or data.get("student_id") or "system"
        creator_id = creator_id.strip() if creator_id else "system"
        
        quiz_id = f"quiz-{int(time.time())}"
        
        # Publish quiz creation event
        event = {
            "timestamp": get_timestamp(),
            "event_type": "quiz.generated",
            "service": "quiz",
            "data": {
                "quiz_id": quiz_id,
                "title": title,
                "creator_id": creator_id,
                "status": "created"
            }
        }
        kafka_manager.publish_event("quiz.generated", event)
        
        duration = (time.time() - start_time) * 1000
        log_request("POST", "/api/quiz/quizzes", 201, duration)
        
        return jsonify({
            "quiz_id": quiz_id,
            "title": title,
            "description": description,
            "creator_id": creator_id,
            "status": "created",
            "created_at": get_timestamp()
        }), 201
    
    except Exception as e:
        logger.error(f"Create quiz error: {str(e)}")
        duration = (time.time() - start_time) * 1000
        log_request("POST", "/api/quiz/quizzes", 500, duration)
        return jsonify({"error": str(e)}), 500


@app.route("/api/quiz/quizzes/<quiz_id>", methods=["GET"])
def get_quiz(quiz_id: str):
    """Get quiz details and questions"""
    try:
        quiz = {
            "quiz_id": quiz_id,
            "title": f"Sample Quiz",
            "description": "A sample quiz for testing",
            "creator_id": "user-123",
            "question_count": 10,
            "passing_score": 70,
            "time_limit_minutes": 30,
            "created_at": get_timestamp()
        }
        return jsonify(quiz), 200
    
    except Exception as e:
        logger.error(f"Get quiz error: {str(e)}")
        return jsonify({"error": str(e)}), 500


@app.route("/api/quiz/quizzes/<quiz_id>/questions", methods=["POST"])
def add_question(quiz_id: str):
    """
    Add question to quiz
    Request: { "type": "multiple_choice", "text": "...", "choices": [...] }
    Response: { "question_id": "..." }
    """
    start_time = time.time()
    
    try:
        data = request.get_json()
        question_type = data.get("type", "multiple_choice")
        text = data.get("text", "").strip()
        choices = data.get("choices", [])
        correct_answer = data.get("correct_answer", "")
        
        if not text or not choices:
            return jsonify({"error": "Question text and choices required"}), 400
        
        question_id = f"q-{int(time.time())}"
        
        event = {
            "timestamp": get_timestamp(),
            "event_type": "quiz.generated",
            "service": "quiz",
            "data": {
                "quiz_id": quiz_id,
                "question_id": question_id,
                "type": question_type,
                "text": text,
                "choices_count": len(choices)
            }
        }
        kafka_manager.publish_event("quiz.generated", event)
        
        duration = (time.time() - start_time) * 1000
        log_request("POST", f"/api/quiz/quizzes/{quiz_id}/questions", 201, duration)
        
        return jsonify({
            "question_id": question_id,
            "quiz_id": quiz_id,
            "type": question_type,
            "created_at": get_timestamp()
        }), 201
    
    except Exception as e:
        logger.error(f"Add question error: {str(e)}")
        duration = (time.time() - start_time) * 1000
        log_request("POST", f"/api/quiz/quizzes/{quiz_id}/questions", 500, duration)
        return jsonify({"error": str(e)}), 500


@app.route("/api/quiz/quizzes/<quiz_id>/attempt", methods=["POST"])
@app.route("/quiz/<quiz_id>", methods=["GET"])  # Legacy endpoint for web app
def start_attempt(quiz_id: str):
    """
    Start a quiz attempt
    Request: { "student_id": "..." }
    Response: { "attempt_id": "...", "expires_at": "..." }
    """
    start_time = time.time()
    
    # Handle GET request for quiz details
    if request.method == "GET":
        return jsonify({
            "quiz_id": quiz_id,
            "title": "Generated Quiz",
            "status": "available",
            "questions": []
        }), 200
    
    try:
        data = request.get_json() or {}
        student_id = data.get("student_id") or data.get("user_id") or "system"
        student_id = student_id.strip() if student_id else "system"
        
        attempt_id = f"attempt-{int(time.time())}"
        
        event = {
            "timestamp": get_timestamp(),
            "event_type": "quiz.requested",
            "service": "quiz",
            "data": {
                "attempt_id": attempt_id,
                "quiz_id": quiz_id,
                "student_id": student_id,
                "status": "started"
            }
        }
        kafka_manager.publish_event("quiz.requested", event)
        
        duration = (time.time() - start_time) * 1000
        log_request("POST", f"/api/quiz/quizzes/{quiz_id}/attempt", 201, duration)
        
        return jsonify({
            "attempt_id": attempt_id,
            "quiz_id": quiz_id,
            "student_id": student_id,
            "started_at": get_timestamp(),
            "expires_at": get_timestamp()  # Would add time limit in production
        }), 201
    
    except Exception as e:
        logger.error(f"Start attempt error: {str(e)}")
        duration = (time.time() - start_time) * 1000
        log_request("POST", f"/api/quiz/quizzes/{quiz_id}/attempt", 500, duration)
        return jsonify({"error": str(e)}), 500


@app.route("/api/quiz/attempts/<attempt_id>/submit", methods=["POST"])
def submit_attempt(attempt_id: str):
    """
    Submit quiz attempt with answers
    Request: { "answers": [{"question_id": "...", "selected": "..."}, ...] }
    Response: { "score": 85, "passed": True, "feedback": [...] }
    """
    start_time = time.time()
    
    try:
        data = request.get_json()
        answers = data.get("answers", [])
        
        if not answers:
            return jsonify({"error": "Answers required"}), 400
        
        # Calculate score (simulate)
        score = (len(answers) // 2) * 100 // len(answers)  # Random scoring
        passed = score >= 70
        
        event = {
            "timestamp": get_timestamp(),
            "event_type": "quiz.generated",
            "service": "quiz",
            "data": {
                "attempt_id": attempt_id,
                "score": score,
                "passed": passed,
                "submitted_at": get_timestamp()
            }
        }
        kafka_manager.publish_event("quiz.generated", event)
        
        duration = (time.time() - start_time) * 1000
        log_request("POST", f"/api/quiz/attempts/{attempt_id}/submit", 200, duration)
        
        return jsonify({
            "attempt_id": attempt_id,
            "score": score,
            "passed": passed,
            "feedback": "Good job!" if passed else "Try again",
            "submitted_at": get_timestamp()
        }), 200
    
    except Exception as e:
        logger.error(f"Submit attempt error: {str(e)}")
        duration = (time.time() - start_time) * 1000
        log_request("POST", f"/api/quiz/attempts/{attempt_id}/submit", 500, duration)
        return jsonify({"error": str(e)}), 500


@app.route("/api/quiz/student/<student_id>/analytics", methods=["GET"])
def get_student_analytics(student_id: str):
    """Get student's quiz analytics"""
    try:
        analytics = {
            "student_id": student_id,
            "quizzes_attempted": 12,
            "quizzes_passed": 10,
            "average_score": 82.5,
            "study_hours": 45,
            "last_activity": get_timestamp()
        }
        return jsonify(analytics), 200
    
    except Exception as e:
        logger.error(f"Get analytics error: {str(e)}")
        return jsonify({"error": str(e)}), 500


@app.route("/api/quiz/leaderboard", methods=["GET"])
def get_leaderboard():
    """Get quiz leaderboard"""
    try:
        quiz_id = request.args.get("quiz_id", "")
        
        if not quiz_id:
            return jsonify({"error": "Quiz ID required"}), 400
        
        leaderboard = [
            {
                "rank": i + 1,
                "student_id": f"student-{i}",
                "score": 100 - (i * 5),
                "completed_at": get_timestamp()
            }
            for i in range(10)
        ]
        
        return jsonify({
            "quiz_id": quiz_id,
            "leaderboard": leaderboard
        }), 200
    
    except Exception as e:
        logger.error(f"Get leaderboard error: {str(e)}")
        return jsonify({"error": str(e)}), 500


@app.errorhandler(404)
def not_found(error):
    """Handle 404 errors"""
    return jsonify({"error": "Endpoint not found"}), 404


@app.errorhandler(500)
def internal_error(error):
    """Handle 500 errors"""
    logger.error(f"Internal server error: {str(error)}")
    return jsonify({"error": "Internal server error"}), 500


if __name__ == "__main__":
    port = int(os.getenv("QUIZ_PORT", 8005))
    app.run(host="0.0.0.0", port=port, debug=False)
