"""
Speech-to-Text Microservice v3
Transcribes audio files using Google Speech Recognition API (free tier)
"""

import os
import json
import time
import uuid
import tempfile
import speech_recognition as sr
from flask import Flask, request, jsonify
from flask_cors import CORS
from dotenv import load_dotenv
from pydub import AudioSegment

from base_service import (
    DatabaseConnection, S3Manager, KafkaManager, ServiceConfig,
    get_timestamp, log_request, logger
)

load_dotenv()
app = Flask(__name__)
CORS(app)

# Initialize
db_config = ServiceConfig.get_db_config("user_and_chat")
db = DatabaseConnection(**db_config) if db_config.get("host") else None

s3_manager = S3Manager(ServiceConfig.get_s3_bucket("stt"))
kafka_manager = KafkaManager(ServiceConfig.get_kafka_servers())

# Initialize speech recognizer
recognizer = sr.Recognizer()

SERVICE_READY = False


def initialize_service():
    """Initialize service"""
    global SERVICE_READY
    try:
        if db:
            try:
                db.connect()
            except Exception as e:
                logger.warning(f"Database connection failed (optional): {str(e)}")
        
        logger.info("STT Service initialized successfully")
        SERVICE_READY = True
    except Exception as e:
        logger.error(f"Service initialization error: {str(e)}")
        SERVICE_READY = False


def _transcribe_from_file(audio_file_path: str, language: str = "en-US") -> dict:
    """
    Transcribe audio file using Google Speech Recognition
    
    Args:
        audio_file_path: Path to audio file (MP3 or WAV)
        language: Language code (e.g., "en-US", "es-ES")
    
    Returns:
        {"text": "transcribed text", "confidence": 0.95, "timestamp": "2025-12-13..."}
    """
    try:
        start_time = time.time()
        
        # Convert MP3 to WAV if needed (Google SR needs WAV)
        wav_path = audio_file_path
        if audio_file_path.endswith('.mp3'):
            wav_path = audio_file_path.replace('.mp3', '.wav')
            logger.info(f"Converting MP3 to WAV: {audio_file_path} -> {wav_path}")
            audio = AudioSegment.from_mp3(audio_file_path)
            audio.export(wav_path, format="wav")
        
        # Load and transcribe
        logger.info(f"Loading audio file: {wav_path}")
        with sr.AudioFile(wav_path) as source:
            audio_data = recognizer.record(source)
        
        logger.info(f"Transcribing audio (language: {language})")
        # Map language codes for Google API
        lang_code = language.split('-')[0]  # "en-US" -> "en"
        
        text = recognizer.recognize_google(audio_data, language=lang_code)
        
        logger.info(f"Transcription successful: {text}")
        
        # Clean up temp WAV if we converted from MP3
        if wav_path != audio_file_path and os.path.exists(wav_path):
            os.remove(wav_path)
        
        # Calculate processing time
        duration = time.time() - start_time
        
        return {
            "text": text,
            "confidence": 0.95,  # Google API doesn't return explicit confidence
            "timestamp": get_timestamp(),
            "duration_ms": int(duration * 1000)
        }
    
    except sr.UnknownValueError:
        error_msg = "Could not understand audio - speech not recognizable"
        logger.warning(error_msg)
        raise ValueError(error_msg)
    except sr.RequestError as e:
        error_msg = f"Google Speech Recognition error: {str(e)}"
        logger.error(error_msg)
        raise Exception(error_msg)
    except Exception as e:
        error_msg = f"Transcription error: {str(e)}"
        logger.error(f"{error_msg}\n{type(e).__name__}")
        raise


@app.route("/health", methods=["GET"])
def health():
    """Health check endpoint"""
    return jsonify({
        "status": "healthy" if SERVICE_READY else "initializing",
        "service": "stt",
        "timestamp": get_timestamp()
    }), 200


@app.route("/api/stt/transcribe", methods=["POST"])
def transcribe_audio():
    """
    Transcribe audio file (multipart/form-data)
    Form: 'audio' (file), 'language' (optional, default: en-US)
    Response: { "text": "...", "confidence": 0.95, "timestamp": "..." }
    """
    start_time = time.time()
    
    try:
        # Check for audio file
        if 'audio' not in request.files:
            return jsonify({"error": "No audio file provided. Use form field 'audio'"}), 400
        
        audio_file = request.files['audio']
        if audio_file.filename == '':
            return jsonify({"error": "No file selected"}), 400
        
        language = request.form.get('language', 'en-US')
        logger.info(f"Transcribe request: {audio_file.filename}, language={language}")
        
        # Save file temporarily
        with tempfile.NamedTemporaryFile(suffix='.mp3', delete=False) as tmp:
            audio_file.save(tmp.name)
            temp_path = tmp.name
        
        try:
            # Transcribe using Google API
            result = _transcribe_from_file(temp_path, language)
            
            # Publish event to Kafka (optional, non-blocking)
            try:
                event = {
                    "type": "transcription_completed",
                    "filename": audio_file.filename,
                    "text": result["text"],
                    "confidence": result["confidence"],
                    "timestamp": result["timestamp"]
                }
                kafka_manager.publish_event("stt-events", event)
                logger.info("Event published to Kafka")
            except Exception as e:
                logger.warning(f"Kafka publish failed (non-critical): {str(e)}")
            
            duration_ms = int((time.time() - start_time) * 1000)
            log_request("POST", "/api/stt/transcribe", 200, duration_ms)
            
            return jsonify(result), 200
        
        except ValueError as e:
            # Audio not recognizable
            duration_ms = int((time.time() - start_time) * 1000)
            log_request("POST", "/api/stt/transcribe", 400, duration_ms)
            return jsonify({"error": str(e)}), 400
        
        except Exception as e:
            logger.error(f"Transcription error: {str(e)}")
            duration_ms = int((time.time() - start_time) * 1000)
            log_request("POST", "/api/stt/transcribe", 500, duration_ms)
            return jsonify({"error": f"Transcription failed: {str(e)}"}), 500
        
        finally:
            # Clean up temp file
            if os.path.exists(temp_path):
                try:
                    os.remove(temp_path)
                except:
                    pass

    except Exception as e:
        logger.error(f"Request handling error: {str(e)}")
        duration_ms = int((time.time() - start_time) * 1000)
        log_request("POST", "/api/stt/transcribe", 500, duration_ms)
        return jsonify({"error": "Internal server error"}), 500


@app.before_request
def before_request():
    """Request logging"""
    pass


@app.after_request
def after_request(response):
    """Response logging"""
    return response


if __name__ == "__main__":
    initialize_service()
    
    port = int(os.getenv("STT_PORT", 8002))
    logger.info(f"Starting STT Service on port {port}")
    
    app.run(host="0.0.0.0", port=port, debug=False)
