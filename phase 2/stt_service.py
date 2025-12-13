"""
Speech-to-Text Microservice
Converts audio files to text using external API or local recognition
Retrieves from S3 and publishes results to Kafka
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

s3_manager = S3Manager(ServiceConfig.get_s3_bucket("stt"))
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
        logger.info("STT Service initialized successfully")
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
        "service": "stt-service",
        "timestamp": get_timestamp()
    }), 200 if SERVICE_READY else 503


@app.route("/api/stt/transcribe", methods=["POST"])
def transcribe_audio():
    """
    Transcribe audio to text
    Request: { "audio_url": "s3://...", "language": "en-US" }
    Response: { "text": "...", "confidence": 0.95, "duration_seconds": 10 }
    """
    start_time = time.time()
    
    try:
        data = request.get_json()
        audio_url = data.get("audio_url", "").strip()
        language = data.get("language", "en-US")
        
        if not audio_url:
            return jsonify({"error": "Audio URL is required"}), 400
        
        # In production, download from S3 and use speech recognition API
        # For now, simulate transcription
        
        # Publish event to Kafka
        event = {
            "timestamp": get_timestamp(),
            "event_type": "audio.transcription.completed",
            "service": "stt",
            "data": {
                "audio_url": audio_url,
                "language": language,
                "text": "This is a sample transcription from the audio file",
                "confidence": 0.92,
                "duration_seconds": 15,
                "status": "success"
            }
        }
        kafka_manager.publish_event("audio.transcription.completed", event)
        
        duration = (time.time() - start_time) * 1000
        log_request("POST", "/api/stt/transcribe", 200, duration)
        
        return jsonify({
            "text": "This is a sample transcription from the audio file",
            "confidence": 0.92,
            "duration_seconds": 15,
            "language": language,
            "timestamp": get_timestamp()
        }), 201
    
    except Exception as e:
        logger.error(f"STT transcription error: {str(e)}")
        duration = (time.time() - start_time) * 1000
        log_request("POST", "/api/stt/transcribe", 500, duration)
        return jsonify({"error": str(e)}), 500


@app.route("/api/stt/supported-languages", methods=["GET"])
def get_supported_languages():
    """Get list of supported languages"""
    try:
        languages = {
            "en-US": "English (US)",
            "en-GB": "English (UK)",
            "es-ES": "Spanish",
            "fr-FR": "French",
            "de-DE": "German",
            "it-IT": "Italian",
            "ja-JP": "Japanese",
            "zh-CN": "Mandarin Chinese",
        }
        return jsonify({"languages": languages}), 200
    except Exception as e:
        logger.error(f"Get languages error: {str(e)}")
        return jsonify({"error": str(e)}), 500


@app.route("/api/stt/batch", methods=["POST"])
def batch_transcribe():
    """
    Transcribe multiple audio files in batch
    Request: { "audio_urls": ["s3://...", "s3://..."], "language": "en-US" }
    Response: { "job_id": "...", "status": "processing", "files_count": 2 }
    """
    start_time = time.time()
    
    try:
        data = request.get_json()
        audio_urls = data.get("audio_urls", [])
        language = data.get("language", "en-US")
        
        if not audio_urls or len(audio_urls) == 0:
            return jsonify({"error": "Audio URLs list is required"}), 400
        
        job_id = f"batch-{int(time.time())}"
        
        # Publish batch job event to Kafka
        event = {
            "timestamp": get_timestamp(),
            "event_type": "audio.transcription.requested",
            "service": "stt",
            "data": {
                "job_id": job_id,
                "audio_urls": audio_urls,
                "language": language,
                "file_count": len(audio_urls),
                "status": "processing"
            }
        }
        kafka_manager.publish_event("audio.transcription.requested", event)
        
        duration = (time.time() - start_time) * 1000
        log_request("POST", "/api/stt/batch", 202, duration)
        
        return jsonify({
            "job_id": job_id,
            "status": "processing",
            "files_count": len(audio_urls),
            "timestamp": get_timestamp()
        }), 202
    
    except Exception as e:
        logger.error(f"Batch transcription error: {str(e)}")
        duration = (time.time() - start_time) * 1000
        log_request("POST", "/api/stt/batch", 500, duration)
        return jsonify({"error": str(e)}), 500


@app.route("/api/stt/job/<job_id>", methods=["GET"])
def get_job_status(job_id: str):
    """Get status of a batch transcription job"""
    try:
        status = {
            "job_id": job_id,
            "status": "completed",
            "progress": 100,
            "files_processed": 5,
            "results_url": f"s3://{s3_manager.bucket_name}/results/{job_id}"
        }
        return jsonify(status), 200
    except Exception as e:
        logger.error(f"Get job status error: {str(e)}")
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
    port = int(os.getenv("STT_PORT", 8002))
    app.run(host="0.0.0.0", port=port, debug=False)
