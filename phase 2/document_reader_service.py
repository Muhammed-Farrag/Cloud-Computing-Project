"""
Document Reader Service Microservice
Manages document uploads, indexing, and reading
Supports PDF, DOCX, TXT, and other formats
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

s3_manager = S3Manager(ServiceConfig.get_s3_bucket("document_reader"))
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
        logger.info("Document Reader Service initialized successfully")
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
        "service": "document-reader-service",
        "timestamp": get_timestamp()
    }), 200 if SERVICE_READY else 503


@app.route("/api/documents/upload", methods=["POST"])
def upload_document():
    """
    Upload a document
    Request: multipart/form-data with file and metadata
    Response: { "document_id": "...", "s3_key": "..." }
    """
    start_time = time.time()
    
    try:
        if "file" not in request.files:
            return jsonify({"error": "No file provided"}), 400
        
        file = request.files["file"]
        if file.filename == "":
            return jsonify({"error": "No file selected"}), 400
        
        owner_id = request.form.get("owner_id", "unknown")
        title = request.form.get("title", file.filename)
        
        # Validate file type
        allowed_extensions = {".pdf", ".docx", ".txt", ".pptx", ".xlsx"}
        file_ext = os.path.splitext(file.filename)[1].lower()
        
        if file_ext not in allowed_extensions:
            return jsonify({"error": f"File type {file_ext} not allowed"}), 400
        
        document_id = f"doc-{int(time.time())}"
        s3_key = f"documents/{owner_id}/{document_id}/{file.filename}"
        file_size = len(file.read())
        file.seek(0)  # Reset file pointer
        
        # Save to database
        if db:
            query = """
                INSERT INTO documentreader.documents 
                (owner_user_id, document_title, document_type, file_path, file_size_bytes, processed_status)
                VALUES (%s, %s, %s, %s, %s, %s)
                RETURNING document_id
            """
            result = db.execute_query(query, (owner_id, title, file_ext[1:], s3_key, file_size, "completed"))
            if result:
                db_document_id = result[0][0]
                document_id = f"doc-{db_document_id}"
        
        # In production, save file to S3
        # s3_manager.upload_file(file_path, s3_key)
        
        # Publish document upload event
        event = {
            "timestamp": get_timestamp(),
            "event_type": "document.uploaded",
            "service": "document-reader",
            "data": {
                "document_id": document_id,
                "owner_id": owner_id,
                "title": title,
                "filename": file.filename,
                "size_bytes": file_size,
                "s3_key": s3_key,
                "status": "completed"
            }
        }
        kafka_manager.publish_event("document.uploaded", event)
        
        duration = (time.time() - start_time) * 1000
        log_request("POST", "/api/documents/upload", 201, duration)
        
        return jsonify({
            "document_id": document_id,
            "title": title,
            "s3_key": s3_key,
            "status": "completed",
            "uploaded_at": get_timestamp()
        }), 201
    
    except Exception as e:
        logger.error(f"Document upload error: {str(e)}")
        duration = (time.time() - start_time) * 1000
        log_request("POST", "/api/documents/upload", 500, duration)
        return jsonify({"error": str(e)}), 500


@app.route("/api/documents/<document_id>", methods=["GET"])
def get_document(document_id: str):
    """Get document metadata and content"""
    try:
        document = {
            "document_id": document_id,
            "title": f"Document {document_id}",
            "owner_id": "user-123",
            "pages": 15,
            "status": "processed",
            "uploaded_at": get_timestamp(),
            "processed_at": get_timestamp(),
            "s3_url": f"s3://{s3_manager.bucket_name}/documents/{document_id}"
        }
        return jsonify(document), 200
    
    except Exception as e:
        logger.error(f"Get document error: {str(e)}")
        return jsonify({"error": str(e)}), 500


@app.route("/api/documents/<document_id>/pages/<int:page_number>", methods=["GET"])
def get_page(document_id: str, page_number: int):
    """Get specific page from document"""
    try:
        page = {
            "document_id": document_id,
            "page_number": page_number,
            "content": f"Page {page_number} content...",
            "extracted_text": f"Extracted text from page {page_number}",
            "images_count": 2,
            "tables_count": 1
        }
        return jsonify(page), 200
    
    except Exception as e:
        logger.error(f"Get page error: {str(e)}")
        return jsonify({"error": str(e)}), 500


@app.route("/api/documents/<document_id>/search", methods=["GET"])
def search_document(document_id: str):
    """Search within a document"""
    try:
        query = request.args.get("q", "").strip()
        
        if not query:
            return jsonify({"error": "Search query required"}), 400
        
        results = [
            {
                "page_number": i + 1,
                "snippet": f"...match containing '{query}' on page {i + 1}...",
                "occurrence_count": i + 1
            }
            for i in range(3)
        ]
        
        return jsonify({
            "document_id": document_id,
            "query": query,
            "results": results,
            "total_matches": len(results)
        }), 200
    
    except Exception as e:
        logger.error(f"Search document error: {str(e)}")
        return jsonify({"error": str(e)}), 500


@app.route("/api/documents/<document_id>/notes", methods=["POST"])
def create_note(document_id: str):
    """Create a note for a document page"""
    try:
        data = request.get_json()
        page_number = data.get("page_number", 1)
        content = data.get("content", "").strip()
        user_id = data.get("user_id", "").strip()
        
        if not content or not user_id:
            return jsonify({"error": "Content and user ID required"}), 400
        
        note_id = f"note-{int(time.time())}"
        
        event = {
            "timestamp": get_timestamp(),
            "event_type": "notes.generated",
            "service": "document-reader",
            "data": {
                "note_id": note_id,
                "document_id": document_id,
                "page_number": page_number,
                "user_id": user_id,
                "content": content
            }
        }
        kafka_manager.publish_event("notes.generated", event)
        
        return jsonify({
            "note_id": note_id,
            "document_id": document_id,
            "page_number": page_number,
            "created_at": get_timestamp()
        }), 201
    
    except Exception as e:
        logger.error(f"Create note error: {str(e)}")
        return jsonify({"error": str(e)}), 500


@app.route("/api/documents", methods=["GET"])
def list_documents():
    """List documents for user"""
    try:
        user_id = request.args.get("user_id", "")
        
        if not user_id:
            return jsonify({"error": "User ID required"}), 400
        
        documents = []
        
        # Query database for user's documents
        if db:
            query = """
                SELECT document_id, document_title, document_type, file_size_bytes, 
                       page_count, upload_date, processed_status
                FROM documentreader.documents
                WHERE owner_user_id = %s
                ORDER BY upload_date DESC
            """
            results = db.execute_query(query, (user_id,))
            
            if results:
                for row in results:
                    documents.append({
                        "document_id": f"doc-{row[0]}",
                        "title": row[1],
                        "type": row[2],
                        "size_bytes": row[3],
                        "pages": row[4] or 0,
                        "uploaded_at": row[5].isoformat() if row[5] else get_timestamp(),
                        "status": row[6]
                    })
        
        return jsonify({
            "user_id": user_id,
            "documents": documents
        }), 200
    
    except Exception as e:
        logger.error(f"List documents error: {str(e)}")
        return jsonify({"error": str(e)}), 500


@app.route("/api/documents/<document_id>", methods=["DELETE"])
def delete_document(document_id: str):
    """Delete a document"""
    try:
        event = {
            "timestamp": get_timestamp(),
            "event_type": "document.deleted",
            "service": "document-reader",
            "data": {
                "document_id": document_id,
                "deleted_at": get_timestamp()
            }
        }
        kafka_manager.publish_event("document.processed", event)
        
        return jsonify({
            "document_id": document_id,
            "status": "deleted",
            "deleted_at": get_timestamp()
        }), 200
    
    except Exception as e:
        logger.error(f"Delete document error: {str(e)}")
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
    port = int(os.getenv("DOCUMENT_READER_PORT", 8004))
    app.run(host="0.0.0.0", port=port, debug=False)
