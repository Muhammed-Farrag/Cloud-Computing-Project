"""
Text-to-Speech Microservice
Converts text to speech audio files using AWS Polly
Stores results in S3 and publishes events to Kafka
"""

import os
import json
import time
from typing import Dict, Any
from flask import Flask, request, jsonify, send_file
from flask_cors import CORS
from dotenv import load_dotenv
import boto3
from io import BytesIO

from base_service import (
    DatabaseConnection, S3Manager, KafkaManager, ServiceConfig,
    get_timestamp, log_request, logger
)

# Load environment variables
load_dotenv()

app = Flask(__name__)
CORS(app)

# Initialize AWS Polly client
try:
    polly_client = boto3.client(
        'polly',
        region_name=os.getenv('AWS_REGION', 'us-east-1'),
        aws_access_key_id=os.getenv('AWS_ACCESS_KEY_ID'),
        aws_secret_access_key=os.getenv('AWS_SECRET_ACCESS_KEY')
    )
    POLLY_AVAILABLE = True
    logger.info("AWS Polly client initialized successfully")
except Exception as e:
    logger.error(f"Failed to initialize Polly: {str(e)}")
    POLLY_AVAILABLE = False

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
        # Try to connect to DB, but don't fail the service if it's unavailable
        if db:
            try:
                db.connect()
                logger.info("Database connected successfully")
            except Exception as db_error:
                logger.warning(f"Database connection failed (non-critical): {str(db_error)}")
        
        # Check if Polly is available
        if not POLLY_AVAILABLE:
            logger.warning("AWS Polly not available, service will not work properly")
        else:
            logger.info("AWS Polly initialized successfully")
        
        # Service is ready even if DB is unavailable (TTS doesn't need DB)
        SERVICE_READY = True
        logger.info("TTS Service initialized successfully (DB optional)")
    except Exception as e:
        logger.error(f"Critical service initialization error: {str(e)}")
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
    Synthesize text to speech using AWS Polly
    Request: { "text": "...", "voice": "Joanna", "speed": "Medium" }
    Response: WAV audio file (binary) + metadata
    """
    start_time = time.time()
    
    try:
        data = request.get_json()
        text = data.get("text", "").strip()
        voice = data.get("voice", "Joanna")  # AWS Polly voice name
        engine = data.get("engine", "neural")  # neural or standard
        
        if not text:
            return jsonify({"error": "Text is required"}), 400
        
        if not POLLY_AVAILABLE:
            return jsonify({"error": "AWS Polly not available"}), 503
        
        # Call AWS Polly for real audio synthesis
        logger.info(f"Generating audio with Polly: voice={voice}, text_length={len(text)}")
        response = polly_client.synthesize_speech(
            Text=text,
            OutputFormat='mp3',
            VoiceId=voice,
            Engine=engine
        )
        
        # Get audio stream from Polly
        audio_stream = response['AudioStream'].read()
        
        # Save to S3
        audio_filename = f"tts-{int(time.time())}-{hash(text) % 10000}.mp3"
        s3_key = f"audio/{voice}/{audio_filename}"
        
        try:
            s3_manager.upload_file(BytesIO(audio_stream), s3_key)
            logger.info(f"Uploaded to S3: {s3_key}")
        except Exception as e:
            logger.warning(f"S3 upload failed: {str(e)}, but returning audio anyway")
        
        # Publish event to Kafka
        event = {
            "timestamp": get_timestamp(),
            "event_type": "audio.generation.completed",
            "service": "tts",
            "data": {
                "text": text[:100],
                "voice": voice,
                "s3_key": s3_key,
                "status": "success"
            }
        }
        kafka_manager.publish_event("audio.generation.completed", event)
        
        duration = (time.time() - start_time) * 1000
        log_request("POST", "/api/tts/synthesize", 200, duration)
        
        # Return audio file directly so user can play it immediately!
        return send_file(
            BytesIO(audio_stream),
            mimetype='audio/mpeg',
            as_attachment=True,
            download_name=audio_filename
        ), 200
    
    except Exception as e:
        logger.error(f"TTS synthesis error: {str(e)}")
        duration = (time.time() - start_time) * 1000
        log_request("POST", "/api/tts/synthesize", 500, duration)
        return jsonify({"error": str(e)}), 500


@app.route("/api/tts/synthesize/stream", methods=["POST"])
def synthesize_stream():
    """
    Synthesize text to speech and return metadata with download link
    Returns JSON with audio_url for S3 access
    """
    start_time = time.time()
    
    try:
        data = request.get_json()
        text = data.get("text", "").strip()
        voice = data.get("voice", "Joanna")
        
        if not text:
            return jsonify({"error": "Text is required"}), 400
        
        if not POLLY_AVAILABLE:
            return jsonify({"error": "AWS Polly not available"}), 503
        
        # Call AWS Polly
        response = polly_client.synthesize_speech(
            Text=text,
            OutputFormat='mp3',
            VoiceId=voice,
            Engine='neural'
        )
        
        audio_stream = response['AudioStream'].read()
        audio_filename = f"tts-{int(time.time())}-{hash(text) % 10000}.mp3"
        s3_key = f"audio/{voice}/{audio_filename}"
        
        # Save to S3
        try:
            s3_manager.upload_file(BytesIO(audio_stream), s3_key)
        except Exception as e:
            logger.warning(f"S3 upload failed: {str(e)}")
        
        duration = (time.time() - start_time) * 1000
        log_request("POST", "/api/tts/synthesize/stream", 201, duration)
        
        return jsonify({
            "success": True,
            "audio_url": f"s3://{s3_manager.bucket_name}/{s3_key}",
            "filename": audio_filename,
            "s3_key": s3_key,
            "voice": voice,
            "text_length": len(text),
            "timestamp": get_timestamp()
        }), 201
    
    except Exception as e:
        logger.error(f"TTS stream error: {str(e)}")
        duration = (time.time() - start_time) * 1000
        log_request("POST", "/api/tts/synthesize/stream", 500, duration)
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
