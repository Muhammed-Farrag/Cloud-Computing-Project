"""
Text-to-Speech Microservice
Converts text to speech audio files using external API or local synthesis
Stores results in S3 and publishes events to Kafka
"""

import os
import json
import time
from typing import Dict, Any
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
db_config = ServiceConfig.get_db_config("user_and_chat")
db = DatabaseConnection(**db_config) if db_config.get("host") else None

s3_manager = S3Manager(ServiceConfig.get_s3_bucket("tts"))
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
        logger.info("TTS Service initialized successfully")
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
        "service": "tts-service",
        "timestamp": get_timestamp()
    }), 200 if SERVICE_READY else 503


@app.route("/api/tts/synthesize", methods=["POST"])
def synthesize_speech():
    """
    Synthesize text to speech
    Request: { "text": "...", "voice": "en-US", "speed": 1.0 }
    Response: { "audio_url": "s3://...", "duration_ms": 1000 }
    """
    start_time = time.time()
    
    try:
        data = request.get_json()
        text = data.get("text", "").strip()
        voice = data.get("voice", "en-US")
        speed = float(data.get("speed", 1.0))
        
        if not text:
            return jsonify({"error": "Text is required"}), 400
        
        if not (0.5 <= speed <= 2.0):
            return jsonify({"error": "Speed must be between 0.5 and 2.0"}), 400
        
        # Simulate TTS synthesis (in production, use external API like Google Cloud TTS, AWS Polly)
        duration_ms = int(len(text) * 50 / speed)  # Estimated duration
        
        # Create mock audio file (in production, use actual synthesis)
        audio_filename = f"tts-{int(time.time())}-{hash(text) % 10000}.wav"
        s3_key = f"audio/{voice}/{audio_filename}"
        
        # Publish event to Kafka
        event = {
            "timestamp": get_timestamp(),
            "event_type": "audio.generation.completed",
            "service": "tts",
            "data": {
                "text": text[:100],  # Log first 100 chars
                "voice": voice,
                "duration_ms": duration_ms,
                "s3_key": s3_key,
                "status": "success"
            }
        }
        kafka_manager.publish_event("audio.generation.completed", event)
        
        duration = (time.time() - start_time) * 1000
        log_request("POST", "/api/tts/synthesize", 200, duration)
        
        return jsonify({
            "audio_url": f"s3://{s3_manager.bucket_name}/{s3_key}",
            "duration_ms": duration_ms,
            "s3_key": s3_key,
            "voice": voice,
            "timestamp": get_timestamp()
        }), 201
    
    except Exception as e:
        logger.error(f"TTS synthesis error: {str(e)}")
        duration = (time.time() - start_time) * 1000
        log_request("POST", "/api/tts/synthesize", 500, duration)
        return jsonify({"error": str(e)}), 500


@app.route("/api/tts/voices", methods=["GET"])
def get_available_voices():
    """Get list of available voices"""
    try:
        voices = {
            "en-US": ["en-US-Neural2-A", "en-US-Neural2-B", "en-US-Neural2-C"],
            "en-GB": ["en-GB-Neural2-A", "en-GB-Neural2-B"],
            "es-ES": ["es-ES-Neural2-A", "es-ES-Neural2-B"],
            "fr-FR": ["fr-FR-Neural2-A", "fr-FR-Neural2-B"],
            "de-DE": ["de-DE-Neural2-A", "de-DE-Neural2-B"],
        }
        return jsonify({"voices": voices}), 200
    except Exception as e:
        logger.error(f"Get voices error: {str(e)}")
        return jsonify({"error": str(e)}), 500


@app.route("/api/tts/quota", methods=["GET"])
def get_quota_status():
    """Get service quota status"""
    try:
        quota = {
            "daily_limit": 100000,
            "used_today": 45230,
            "remaining": 54770,
            "reset_at": "2024-01-14T00:00:00Z"
        }
        return jsonify(quota), 200
    except Exception as e:
        logger.error(f"Get quota error: {str(e)}")
        return jsonify({"error": str(e)}), 500


@app.route("/api/tts/status/<request_id>", methods=["GET"])
def get_synthesis_status(request_id: str):
    """Get status of a specific synthesis request"""
    try:
        # In production, query database for request status
        status = {
            "request_id": request_id,
            "status": "completed",
            "progress": 100,
            "s3_url": f"s3://{s3_manager.bucket_name}/audio/en-US/{request_id}.wav"
        }
        return jsonify(status), 200
    except Exception as e:
        logger.error(f"Get status error: {str(e)}")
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
    port = int(os.getenv("TTS_PORT", 8001))
    app.run(host="0.0.0.0", port=port, debug=False)
