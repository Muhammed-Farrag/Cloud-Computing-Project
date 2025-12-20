"""
Chat Service Microservice with AI Assistant
Uses Google Gemini to answer questions, query documents, and generate quizzes
Stores conversation history in RDS PostgreSQL database
"""

import os
import json
import time
import requests
from typing import Dict, Any, List
from flask import Flask, request, jsonify
from flask_cors import CORS
from dotenv import load_dotenv
import google.generativeai as genai

from base_service import (
    DatabaseConnection, S3Manager, KafkaManager, ServiceConfig,
    get_timestamp, log_request, logger
)

# Load environment variables
load_dotenv()

app = Flask(__name__)
CORS(app)

# Initialize Gemini AI
GEMINI_API_KEY = os.getenv("GEMINI_API_KEY")
if not GEMINI_API_KEY:
    raise ValueError("GEMINI_API_KEY environment variable is required but not set")
genai.configure(api_key=GEMINI_API_KEY)
model = genai.GenerativeModel('gemini-2.5-flash-lite')

# Service URLs for inter-service communication
DOCUMENT_SERVICE_URL = os.getenv("DOCUMENT_SERVICE_URL", "http://10.0.11.182:8004")
QUIZ_SERVICE_URL = os.getenv("QUIZ_SERVICE_URL", "http://10.0.10.26:8005")

# Initialize service components
db_config = ServiceConfig.get_db_config("user_and_chat")
db = DatabaseConnection(**db_config) if db_config.get("host") else None

kafka_manager = KafkaManager(ServiceConfig.get_kafka_servers())

# Health check flag
SERVICE_READY = False


def get_user_documents(user_id: str) -> List[Dict]:
    """Fetch user's documents from document service"""
    try:
        response = requests.get(
            f"{DOCUMENT_SERVICE_URL}/api/documents",
            params={"user_id": user_id},
            timeout=5
        )
        if response.status_code == 200:
            data = response.json()
            return data.get("documents", [])
    except Exception as e:
        logger.error(f"Error fetching documents: {str(e)}")
    return []


def generate_ai_response(user_message: str, user_id: str, conversation_history: List[Dict]) -> str:
    """Generate AI response using Gemini"""
    try:
        # Get user's documents for context
        documents = get_user_documents(user_id)
        
        # Build context
        context = "You are an AI Learning Assistant. You help students with their studies.\n\n"
        
        if documents:
            context += f"The user has {len(documents)} uploaded documents:\n"
            for doc in documents[:5]:  # Limit to 5 most recent
                context += f"- {doc.get('title', 'Untitled')} ({doc.get('type', 'unknown')})\n"
            context += "\n"
        
        # Add conversation history
        if conversation_history:
            context += "Recent conversation:\n"
            for msg in conversation_history[-5:]:  # Last 5 messages
                sender = "User" if msg.get("sender_name") != "AI Assistant" else "AI"
                context += f"{sender}: {msg.get('content', '')}\n"
            context += "\n"
        
        # Check if user wants to generate a quiz
        if any(keyword in user_message.lower() for keyword in ["quiz", "test", "questions", "generate quiz"]):
            context += "\nThe user is asking about quiz generation. You can help them create a quiz by explaining what topics they want to cover.\n"
        
        # Generate response
        prompt = f"{context}\nUser's question: {user_message}\n\nProvide a helpful, concise response:"
        
        response = model.generate_content(prompt)
        return response.text
        
    except Exception as e:
        logger.error(f"AI generation error: {str(e)}")
        return "I apologize, but I'm having trouble generating a response right now. Please try again."


def initialize_service():
    """Initialize service connections"""
    global SERVICE_READY
    try:
        if db:
            db.connect()
        SERVICE_READY = True
        logger.info("Chat Service with AI initialized successfully")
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
        user_id = data.get("user_id", "unknown")
        title = data.get("title", "New Conversation").strip()
        
        conversation_id = f"conv-{int(time.time())}"
        
        # Save to database
        if db:
            query = """
                INSERT INTO chatservice.conversations 
                (conversation_title, conversation_type, created_by)
                VALUES (%s, %s, %s)
                RETURNING conversation_id
            """
            logger.info(f"Executing INSERT with params: title={title}, user_id={user_id}")
            result = db.execute_query(query, (title, "direct", user_id))
            logger.info(f"INSERT result: {result}, type: {type(result)}, len: {len(result) if result else 'None'}")
            
            if result and len(result) > 0:
                db_conv_id = result[0]['conversation_id']  # Use column name for RealDictRow
                conversation_id = f"conv-{db_conv_id}"
                logger.info(f"Successfully created conversation with ID: {db_conv_id}")
                
                # Add creator as participant
                query = """
                    INSERT INTO chatservice.conversation_participants 
                    (conversation_id, user_id, role)
                    VALUES (%s, %s, %s)
                """
                db.execute_update(query, (db_conv_id, user_id, "creator"))
            else:
                logger.error(f"INSERT returned empty result: {result}")
                raise Exception("Failed to create conversation - no ID returned")
        
        # Publish event to Kafka
        event = {
            "timestamp": get_timestamp(),
            "event_type": "chat.message",
            "service": "chat",
            "data": {
                "conversation_id": conversation_id,
                "event_type": "conversation_created",
                "title": title,
                "user_id": user_id
            }
        }
        kafka_manager.publish_event("chat.message", event)
        
        duration = (time.time() - start_time) * 1000
        log_request("POST", "/api/chat/conversations", 201, duration)
        
        return jsonify({
            "conversation_id": conversation_id,
            "title": title,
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
    Send a message and get AI response
    Request: { "sender_id": "...", "sender_name": "...", "content": "..." }
    Response: { "user_message_id": "...", "ai_message_id": "...", "ai_response": "...", "sent_at": "..." }
    """
    start_time = time.time()
    
    try:
        data = request.get_json()
        sender_id = data.get("sender_id", "").strip()
        sender_name = data.get("sender_name", sender_id).strip()
        content = data.get("content", "").strip()
        
        if not sender_id or not content:
            return jsonify({"error": "Sender ID and content required"}), 400
        
        # Extract numeric ID from conversation_id
        conv_db_id = conversation_id.replace("conv-", "")
        
        user_message_id = f"msg-{int(time.time())}"
        ai_message_id = f"msg-{int(time.time()) + 1}"
        ai_response = ""
        
        # Get conversation history for context
        conversation_history = []
        if db and conv_db_id.isdigit():
            history_query = """
                SELECT sender_user_id, message_content, created_at
                FROM chatservice.messages
                WHERE conversation_id = %s AND deleted_at IS NULL
                ORDER BY created_at DESC
                LIMIT 10
            """
            history_result = db.execute_query(history_query, (int(conv_db_id),))
            if history_result:
                conversation_history = [
                    {
                        "sender_name": row['sender_user_id'], 
                        "content": row['message_content'], 
                        "created_at": row['created_at'].isoformat() if row['created_at'] else ""
                    }
                    for row in history_result
                ]
        
        # Generate AI response
        logger.info(f"Generating AI response for message: {content[:50]}...")
        ai_response = generate_ai_response(content, sender_id, conversation_history)
        logger.info(f"AI response generated: {ai_response[:100]}...")
        
        # Save user message to database
        if db and conv_db_id.isdigit():
            # Save user message
            query = """
                INSERT INTO chatservice.messages 
                (conversation_id, sender_user_id, message_content, message_type)
                VALUES (%s, %s, %s, %s)
                RETURNING message_id, created_at
            """
            result = db.execute_query(query, (int(conv_db_id), sender_name, content, "text"))
            if result:
                db_msg_id = result[0]['message_id']
                user_message_id = f"msg-{db_msg_id}"
            
            # Save AI response
            ai_query = """
                INSERT INTO chatservice.messages 
                (conversation_id, sender_user_id, message_content, message_type)
                VALUES (%s, %s, %s, %s)
                RETURNING message_id, created_at
            """
            ai_result = db.execute_query(ai_query, (int(conv_db_id), "AI Assistant", ai_response, "text"))
            if ai_result:
                ai_db_msg_id = ai_result[0]['message_id']
                ai_message_id = f"msg-{ai_db_msg_id}"
                
            # Update conversation's updated_at timestamp
            update_query = """
                UPDATE chatservice.conversations 
                SET updated_at = CURRENT_TIMESTAMP
                WHERE conversation_id = %s
            """
            db.execute_update(update_query, (int(conv_db_id),))
        
        # Publish events to Kafka
        event = {
            "timestamp": get_timestamp(),
            "event_type": "chat.message",
            "service": "chat",
            "data": {
                "user_message_id": user_message_id,
                "ai_message_id": ai_message_id,
                "conversation_id": conversation_id,
                "sender_id": sender_id,
                "sender_name": sender_name,
                "content": content,
                "ai_response": ai_response,
                "sent_at": get_timestamp()
            }
        }
        kafka_manager.publish_event("chat.message", event)
        
        duration = (time.time() - start_time) * 1000
        log_request("POST", f"/api/chat/conversations/{conversation_id}/messages", 201, duration)
        
        response_data = {
            "user_message_id": user_message_id,
            "ai_message_id": ai_message_id,
            "conversation_id": conversation_id,
            "sender_id": sender_id,
            "sender_name": sender_name,
            "content": content,
            "ai_response": ai_response,
            "sent_at": get_timestamp()
        }
        logger.info(f"Returning response with AI: {response_data.get('ai_response', '')[:50]}...")
        return jsonify(response_data), 201
    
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
        
        # Extract numeric ID from conversation_id
        conv_db_id = conversation_id.replace("conv-", "")
        
        messages = []
        total_count = 0
        
        # Query database for messages with sender name
        if db and conv_db_id.isdigit():
            query = """
                SELECT message_id, sender_user_id, message_content, created_at
                FROM chatservice.messages
                WHERE conversation_id = %s AND deleted_at IS NULL
                ORDER BY created_at ASC
                LIMIT %s OFFSET %s
            """
            results = db.execute_query(query, (int(conv_db_id), limit, offset))
            
            if results:
                for row in results:
                    messages.append({
                        "message_id": f"msg-{row['message_id']}",
                        "sender_name": str(row['sender_user_id']),
                        "sender_id": str(row['sender_user_id']),
                        "content": row['message_content'],
                        "sent_at": row['created_at'].isoformat() if row['created_at'] else get_timestamp()
                    })
            
            # Get total count
            count_query = """
                SELECT COUNT(*) FROM chatservice.messages
                WHERE conversation_id = %s AND deleted_at IS NULL
            """
            count_result = db.execute_query(count_query, (int(conv_db_id),))
            if count_result:
                total_count = count_result[0]['count']
        
        return jsonify({
            "conversation_id": conversation_id,
            "messages": messages,
            "total_count": total_count,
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
        
        conversations = []
        
        # Query database for user's conversations
        if db:
            query = """
                SELECT c.conversation_id, c.conversation_title, c.created_at, c.updated_at
                FROM chatservice.conversations c
                INNER JOIN chatservice.conversation_participants p 
                    ON c.conversation_id = p.conversation_id
                WHERE p.user_id = %s AND p.left_at IS NULL AND c.is_archived = FALSE
                ORDER BY c.updated_at DESC
            """
            results = db.execute_query(query, (user_id,))
            
            if results:
                for row in results:
                    conversations.append({
                        "conversation_id": f"conv-{row['conversation_id']}",
                        "title": row['conversation_title'],
                        "created_at": row['created_at'].isoformat() if row['created_at'] else get_timestamp(),
                        "last_message_at": row['updated_at'].isoformat() if row['updated_at'] else get_timestamp(),
                        "unread_count": 0
                    })
        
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
