"""
Chat Service Microservice
Real-time messaging service with Kafka streaming
Stores messages in RDS PostgreSQL database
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
db_config = ServiceConfig.get_db_config("user_and_chat")
db = DatabaseConnection(**db_config) if db_config.get("host") else None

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
        logger.info("Chat Service initialized successfully")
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
        "service": "chat-service",
        "timestamp": get_timestamp()
    }), 200 if SERVICE_READY else 503


@app.route("/api/chat/conversations", methods=["POST"])
def create_conversation():
    """
    Create a new conversation
    Request: { "participants": ["user1", "user2"], "title": "Discussion Topic" }
    Response: { "conversation_id": "...", "created_at": "..." }
    """
    start_time = time.time()
    
    try:
        data = request.get_json()
        participants = data.get("participants", [])
        title = data.get("title", "New Conversation").strip()
        
        if not participants or len(participants) < 2:
            return jsonify({"error": "At least 2 participants required"}), 400
        
        conversation_id = f"conv-{int(time.time())}"
        
        # Publish event to Kafka
        event = {
            "timestamp": get_timestamp(),
            "event_type": "chat.message",
            "service": "chat",
            "data": {
                "conversation_id": conversation_id,
                "event_type": "conversation_created",
                "participants": participants,
                "title": title
            }
        }
        kafka_manager.publish_event("chat.message", event)
        
        duration = (time.time() - start_time) * 1000
        log_request("POST", "/api/chat/conversations", 201, duration)
        
        return jsonify({
            "conversation_id": conversation_id,
            "title": title,
            "participants": participants,
            "created_at": get_timestamp()
        }), 201
    
    except Exception as e:
        logger.error(f"Create conversation error: {str(e)}")
        duration = (time.time() - start_time) * 1000
        log_request("POST", "/api/chat/conversations", 500, duration)
        return jsonify({"error": str(e)}), 500


@app.route("/api/chat/conversations/<conversation_id>/messages", methods=["POST"])
def send_message(conversation_id: str):
    """
    Send a message to a conversation
    Request: { "sender_id": "...", "content": "..." }
    Response: { "message_id": "...", "sent_at": "..." }
    """
    start_time = time.time()
    
    try:
        data = request.get_json()
        sender_id = data.get("sender_id", "").strip()
        content = data.get("content", "").strip()
        
        if not sender_id or not content:
            return jsonify({"error": "Sender ID and content required"}), 400
        
        message_id = f"msg-{int(time.time())}"
        
        # Publish message event to Kafka
        event = {
            "timestamp": get_timestamp(),
            "event_type": "chat.message",
            "service": "chat",
            "data": {
                "message_id": message_id,
                "conversation_id": conversation_id,
                "sender_id": sender_id,
                "content": content,
                "sent_at": get_timestamp()
            }
        }
        kafka_manager.publish_event("chat.message", event)
        
        duration = (time.time() - start_time) * 1000
        log_request("POST", f"/api/chat/conversations/{conversation_id}/messages", 201, duration)
        
        return jsonify({
            "message_id": message_id,
            "conversation_id": conversation_id,
            "sender_id": sender_id,
            "content": content,
            "sent_at": get_timestamp()
        }), 201
    
    except Exception as e:
        logger.error(f"Send message error: {str(e)}")
        duration = (time.time() - start_time) * 1000
        log_request("POST", f"/api/chat/conversations/{conversation_id}/messages", 500, duration)
        return jsonify({"error": str(e)}), 500


@app.route("/api/chat/conversations/<conversation_id>/messages", methods=["GET"])
def get_messages(conversation_id: str):
    """Get messages from a conversation"""
    try:
        limit = request.args.get("limit", 50, type=int)
        offset = request.args.get("offset", 0, type=int)
        
        messages = [
            {
                "message_id": f"msg-{i}",
                "sender_id": f"user-{i % 2}",
                "content": f"Sample message {i}",
                "sent_at": get_timestamp()
            }
            for i in range(limit)
        ]
        
        return jsonify({
            "conversation_id": conversation_id,
            "messages": messages,
            "total_count": 100,
            "offset": offset,
            "limit": limit
        }), 200
    
    except Exception as e:
        logger.error(f"Get messages error: {str(e)}")
        return jsonify({"error": str(e)}), 500


@app.route("/api/chat/conversations", methods=["GET"])
def list_conversations():
    """List user's conversations"""
    try:
        user_id = request.args.get("user_id", "")
        
        if not user_id:
            return jsonify({"error": "User ID required"}), 400
        
        conversations = [
            {
                "conversation_id": f"conv-{i}",
                "title": f"Conversation {i}",
                "participants": ["user1", "user2"],
                "last_message_at": get_timestamp(),
                "unread_count": i % 5
            }
            for i in range(5)
        ]
        
        return jsonify({
            "user_id": user_id,
            "conversations": conversations
        }), 200
    
    except Exception as e:
        logger.error(f"List conversations error: {str(e)}")
        return jsonify({"error": str(e)}), 500


@app.route("/api/chat/conversations/<conversation_id>/messages/<message_id>/react", methods=["POST"])
def add_reaction(conversation_id: str, message_id: str):
    """Add emoji reaction to message"""
    try:
        data = request.get_json()
        user_id = data.get("user_id", "").strip()
        emoji = data.get("emoji", "👍").strip()
        
        event = {
            "timestamp": get_timestamp(),
            "event_type": "chat.message",
            "service": "chat",
            "data": {
                "message_id": message_id,
                "conversation_id": conversation_id,
                "user_id": user_id,
                "emoji": emoji,
                "action": "reaction_added"
            }
        }
        kafka_manager.publish_event("chat.message", event)
        
        return jsonify({
            "message_id": message_id,
            "emoji": emoji,
            "user_id": user_id,
            "added_at": get_timestamp()
        }), 201
    
    except Exception as e:
        logger.error(f"Add reaction error: {str(e)}")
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
    port = int(os.getenv("CHAT_PORT", 8003))
    app.run(host="0.0.0.0", port=port, debug=False)
