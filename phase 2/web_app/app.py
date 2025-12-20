"""
Cloud Learning Platform - Web Application
Central hub for all 5 microservices
Provides unified interface for TTS, STT, Chat, Document Reader, and Quiz Generator
"""

import os
import json
import requests
import logging
from typing import Dict, Any, Optional, Tuple
from datetime import datetime
from functools import wraps
from io import BytesIO
import mimetypes
import boto3
import random
from botocore.exceptions import ClientError

from flask import (
    Flask, render_template, request, jsonify, session, redirect, 
    url_for, send_file, send_from_directory, Response
)
from flask_cors import CORS
from flask_session import Session
from dotenv import load_dotenv
import requests
from werkzeug.utils import secure_filename

# Load environment variables
load_dotenv()

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

# Initialize Flask app
app = Flask(__name__, static_folder='static', template_folder='templates')
CORS(app)

# Configure session
app.config['SECRET_KEY'] = os.getenv('SECRET_KEY', 'your-secret-key-change-in-production')
app.config['SESSION_TYPE'] = 'filesystem'
Session(app)

# Upload configuration
UPLOAD_FOLDER = 'uploads'
ALLOWED_EXTENSIONS = {'pdf', 'txt', 'docx', 'doc', 'pptx', 'jpg', 'jpeg', 'png', 'mp3', 'wav', 'm4a'}
MAX_FILE_SIZE = 50 * 1024 * 1024  # 50MB

os.makedirs(UPLOAD_FOLDER, exist_ok=True)
app.config['UPLOAD_FOLDER'] = UPLOAD_FOLDER
app.config['MAX_CONTENT_LENGTH'] = MAX_FILE_SIZE


# ============================================================================
# Service Configuration
# ============================================================================

class ServiceRegistry:
    """Registry of all microservices with their endpoints"""
    
    def __init__(self):
        self.services = {
            'tts': {
                'name': 'Text-to-Speech',
                'url': os.getenv('TTS_SERVICE_URL', 'http://tts-service:8001'),
                'description': 'Convert text to natural-sounding speech',
                'icon': '🔊'
            },
            'stt': {
                'name': 'Speech-to-Text',
                'url': os.getenv('STT_SERVICE_URL', 'http://stt-service:8002'),
                'description': 'Transcribe audio files to text',
                'icon': '🎙️'
            },
            'chat': {
                'name': 'Chat Service',
                'url': os.getenv('CHAT_SERVICE_URL', 'http://chat-service:8003'),
                'description': 'Real-time messaging and chat',
                'icon': '💬'
            },
            'document': {
                'name': 'Document Reader',
                'url': os.getenv('DOCUMENT_SERVICE_URL', 'http://document-reader-service:8004'),
                'description': 'Extract and analyze document content',
                'icon': '📄'
            },
            'quiz': {
                'name': 'Quiz Generator',
                'url': os.getenv('QUIZ_SERVICE_URL', 'http://quiz-service:8005'),
                'description': 'Generate quizzes and assessments',
                'icon': '❓'
            }
        }
    
    def get_service_url(self, service_name: str) -> str:
        """Get service URL by name"""
        return self.services.get(service_name, {}).get('url', '')
    
    def get_all_services(self) -> Dict:
        """Get all services with their metadata"""
        return self.services
    
    def health_check(self) -> Dict[str, bool]:
        """Check health of all services"""
        health_status = {}
        for service_name, config in self.services.items():
            try:
                response = requests.get(
                    f"{config['url']}/health",
                    timeout=5
                )
                health_status[service_name] = response.status_code == 200
            except Exception as e:
                logger.warning(f"Health check failed for {service_name}: {str(e)}")
                health_status[service_name] = False
        return health_status


service_registry = ServiceRegistry()


# ============================================================================
# Utility Functions
# ============================================================================

def allowed_file(filename: str) -> bool:
    """Check if file extension is allowed"""
    return '.' in filename and filename.rsplit('.', 1)[1].lower() in ALLOWED_EXTENSIONS


def make_request(
    method: str,
    service_url: str,
    endpoint: str,
    json_data: Optional[Dict] = None,
    files: Optional[Dict] = None,
    params: Optional[Dict] = None,
    timeout: int = 30
) -> Tuple[bool, Any]:
    """
    Make HTTP request to microservice
    Returns (success: bool, data: response or error message)
    """
    try:
        full_url = f"{service_url}{endpoint}"
        
        if method.upper() == 'GET':
            response = requests.get(full_url, params=params, timeout=timeout)
        elif method.upper() == 'POST':
            if files:
                response = requests.post(full_url, files=files, data=json_data, timeout=timeout)
            else:
                response = requests.post(full_url, json=json_data, timeout=timeout)
        elif method.upper() == 'PUT':
            response = requests.put(full_url, json=json_data, timeout=timeout)
        elif method.upper() == 'DELETE':
            response = requests.delete(full_url, timeout=timeout)
        else:
            return False, f"Unsupported HTTP method: {method}"
        
        response.raise_for_status()
        
        # Try to parse JSON response
        try:
            return True, response.json()
        except:
            return True, response.text
    
    except requests.exceptions.Timeout:
        error_msg = f"Request to {service_url} timed out"
        logger.error(error_msg)
        return False, error_msg
    except requests.exceptions.ConnectionError:
        error_msg = f"Failed to connect to {service_url}"
        logger.error(error_msg)
        return False, error_msg
    except requests.exceptions.HTTPError as e:
        error_msg = f"HTTP Error: {str(e)}"
        logger.error(error_msg)
        return False, error_msg
    except Exception as e:
        error_msg = f"Error making request: {str(e)}"
        logger.error(error_msg)
        return False, error_msg


# ============================================================================
# Routes - Dashboard
# ============================================================================

@app.route('/')
def index():
    """Main dashboard"""
    return render_template('index.html')


@app.route('/api/services', methods=['GET'])
def get_services():
    """Get all available services and their status"""
    services = service_registry.get_all_services()
    health_status = service_registry.health_check()
    
    services_info = []
    for key, service in services.items():
        services_info.append({
            'id': key,
            'name': service['name'],
            'description': service['description'],
            'icon': service['icon'],
            'healthy': health_status.get(key, False)
        })
    
    return jsonify({
        'success': True,
        'services': services_info,
        'timestamp': datetime.now().isoformat()
    })


# ============================================================================
# Routes - Text-to-Speech Service
# ============================================================================

@app.route('/api/tts/synthesize', methods=['POST'])
def tts_synthesize():
    """Synthesize text to speech - returns audio file"""
    try:
        data = request.get_json()
        text = data.get('text', '').strip()
        voice = data.get('voice', 'Joanna')
        
        if not text:
            return jsonify({'success': False, 'error': 'Text is required'}), 400
        
        tts_url = service_registry.get_service_url('tts')
        full_url = f"{tts_url}/api/tts/synthesize"
        
        # Make request to TTS service and get binary audio
        response = requests.post(
            full_url,
            json={'text': text, 'voice': voice, 'output_format': 'mp3'},
            timeout=30
        )
        response.raise_for_status()
        
        # Return the audio file directly with proper headers
        return Response(
            response.content,
            mimetype='audio/mpeg',
            headers={
                'Content-Disposition': f'attachment; filename="synthesized-audio.mp3"'
            }
        )
    
    except requests.exceptions.RequestException as e:
        logger.error(f"TTS service error: {str(e)}")
        return jsonify({'success': False, 'error': str(e)}), 500
    except Exception as e:
        logger.error(f"TTS synthesis error: {str(e)}")
        return jsonify({'success': False, 'error': str(e)}), 500


@app.route('/api/tts/voices', methods=['GET'])
def tts_get_voices():
    """Get available TTS voices"""
    try:
        tts_url = service_registry.get_service_url('tts')
        success, response = make_request('GET', tts_url, '/api/tts/voices')
        
        if success:
            return jsonify({'success': True, 'voices': response})
        else:
            return jsonify({'success': False, 'error': response}), 500
    
    except Exception as e:
        logger.error(f"TTS voices error: {str(e)}")
        return jsonify({'success': False, 'error': str(e)}), 500


# ============================================================================
# Routes - Speech-to-Text Service
# ============================================================================

@app.route('/api/stt/transcribe', methods=['POST'])
def stt_transcribe():
    """Transcribe audio file to text"""
    try:
        if 'audio' not in request.files:
            return jsonify({'success': False, 'error': 'No audio file provided'}), 400
        
        audio_file = request.files['audio']
        language = request.form.get('language', 'en-US')
        
        stt_url = service_registry.get_service_url('stt')
        
        files = {'audio': (audio_file.filename, audio_file.stream, audio_file.content_type)}
        
        success, response = make_request(
            'POST',
            stt_url,
            '/api/stt/transcribe',
            files=files,
            json_data={'language': language}
        )
        
        if success:
            return jsonify({
                'success': True,
                'data': response
            })
        else:
            return jsonify({'success': False, 'error': response}), 500
    
    except Exception as e:
        logger.error(f"STT transcribe error: {str(e)}")
        return jsonify({'success': False, 'error': str(e)}), 500


@app.route('/api/stt/languages', methods=['GET'])
def stt_get_languages():
    """Get supported languages for STT"""
    try:
        stt_url = service_registry.get_service_url('stt')
        success, response = make_request('GET', stt_url, '/api/stt/languages')
        
        if success:
            return jsonify({'success': True, 'languages': response})
        else:
            return jsonify({'success': False, 'error': response}), 500
    
    except Exception as e:
        logger.error(f"STT languages error: {str(e)}")
        return jsonify({'success': False, 'error': str(e)}), 500


# ============================================================================
# Routes - Chat Service
# ============================================================================

@app.route('/api/chat/send', methods=['POST'])
def chat_send_message():
    """Send chat message"""
    try:
        data = request.get_json()
        user_id = data.get('user_id', 'anonymous')
        message = data.get('message', '').strip()
        room_id = data.get('room_id', 'general')
        
        if not message:
            return jsonify({'success': False, 'error': 'Message is required'}), 400
        
        chat_url = service_registry.get_service_url('chat')
        
        success, response = make_request(
            'POST',
            chat_url,
            '/messages/send',
            json_data={
                'user_id': user_id,
                'message': message,
                'room_id': room_id,
                'timestamp': datetime.now().isoformat()
            }
        )
        
        if success:
            return jsonify({
                'success': True,
                'data': response,
                'message': 'Message sent successfully'
            })
        else:
            return jsonify({'success': False, 'error': response}), 500
    
    except Exception as e:
        logger.error(f"Chat send error: {str(e)}")
        return jsonify({'success': False, 'error': str(e)}), 500


@app.route('/api/chat/history', methods=['GET'])
def chat_get_history():
    """Get chat history for a room"""
    try:
        room_id = request.args.get('room_id', 'general')
        limit = request.args.get('limit', 50, type=int)
        
        chat_url = service_registry.get_service_url('chat')
        
        success, response = make_request(
            'GET',
            chat_url,
            '/messages/history',
            params={'room_id': room_id, 'limit': limit}
        )
        
        if success:
            return jsonify({'success': True, 'messages': response})
        else:
            return jsonify({'success': False, 'error': response}), 500
    
    except Exception as e:
        logger.error(f"Chat history error: {str(e)}")
        return jsonify({'success': False, 'error': str(e)}), 500


@app.route('/api/chat/conversations', methods=['GET', 'POST'])
def chat_conversations():
    """List or create chat conversations"""
    try:
        chat_url = service_registry.get_service_url('chat')
        
        if request.method == 'GET':
            user_id = request.args.get('user_id', 'anonymous')
            success, response = make_request(
                'GET',
                chat_url,
                '/api/chat/conversations',
                params={'user_id': user_id}
            )
            if success:
                return jsonify({'success': True, 'conversations': response if response else []})
            else:
                logger.warning(f"Chat service unavailable, returning empty conversations")
                return jsonify({'success': True, 'conversations': []})
        else:  # POST
            data = request.get_json()
            success, response = make_request(
                'POST',
                chat_url,
                '/api/chat/conversations',
                json_data=data
            )
            if success:
                return jsonify({'success': True, 'conversation': response})
            else:
                return jsonify({'success': False, 'error': response}), 500
    
    except Exception as e:
        logger.error(f"Chat conversations error: {str(e)}")
        if request.method == 'GET':
            return jsonify({'success': True, 'conversations': []})
        return jsonify({'success': False, 'error': str(e)}), 500


@app.route('/api/chat/conversations/<conversation_id>/messages', methods=['GET', 'POST'])
def chat_conversation_messages(conversation_id):
    """Get or send messages in a conversation"""
    try:
        chat_url = service_registry.get_service_url('chat')
        
        if request.method == 'GET':
            success, response = make_request(
                'GET',
                chat_url,
                f'/api/chat/conversations/{conversation_id}/messages'
            )
            if success:
                return jsonify({'success': True, 'messages': response if response else []})
            else:
                logger.warning(f"Could not get messages, returning empty list")
                return jsonify({'success': True, 'messages': []})
        else:  # POST
            data = request.get_json()
            success, response = make_request(
                'POST',
                chat_url,
                f'/api/chat/conversations/{conversation_id}/messages',
                json_data=data
            )
            if success:
                return jsonify({'success': True, 'message': response})
            else:
                return jsonify({'success': False, 'error': response}), 500
    
    except Exception as e:
        logger.error(f"Chat messages error: {str(e)}")
        if request.method == 'GET':
            return jsonify({'success': True, 'messages': []})
        return jsonify({'success': False, 'error': str(e)}), 500


# ============================================================================
# Routes - Document Reader Service
# ============================================================================

@app.route('/api/documents/upload', methods=['POST'])
def document_upload():
    """Upload and process document"""
    try:
        if 'document' not in request.files:
            return jsonify({'success': False, 'error': 'No document file provided'}), 400
        
        file = request.files['document']
        user_id = request.form.get('user_id', 'anonymous')
        title = request.form.get('title', file.filename)
        
        if file.filename == '':
            return jsonify({'success': False, 'error': 'No file selected'}), 400
        
        if not allowed_file(file.filename):
            return jsonify({'success': False, 'error': 'File type not allowed'}), 400
        
        document_url = service_registry.get_service_url('document')
        
        success, response = make_request(
            'POST',
            document_url,
            '/api/documents/upload',
            files={'file': (file.filename, file.read(), file.content_type)},
            json_data={'owner_id': user_id, 'title': title}
        )
        
        if success:
            return jsonify({
                'success': True,
                'data': response,
                'message': 'Document uploaded successfully'
            })
        else:
            return jsonify({'success': False, 'error': response}), 500
    
    except Exception as e:
        logger.error(f"Document upload error: {str(e)}")
        return jsonify({'success': False, 'error': str(e)}), 500


@app.route('/api/documents', methods=['GET'])
@app.route('/api/documents/list', methods=['GET'])
def document_list():
    """Get list of documents for user"""
    try:
        user_id = request.args.get('user_id', 'anonymous')
        
        document_url = service_registry.get_service_url('document')
        
        success, response = make_request(
            'GET',
            document_url,
            '/api/documents',
            params={'user_id': user_id}
        )
        
        if success:
            return jsonify({'success': True, 'documents': response if response else []})
        else:
            # Gracefully return empty array if backend unavailable
            logger.warning(f"Document service unavailable, returning empty list")
            return jsonify({'success': True, 'documents': []})
    
    except Exception as e:
        logger.error(f"Document list error: {str(e)}")
        return jsonify({'success': True, 'documents': []})


@app.route('/api/documents/<doc_id>/extract', methods=['GET'])
def document_extract(doc_id):
    """Extract text from document"""
    try:
        document_url = service_registry.get_service_url('document')
        
        success, response = make_request(
            'GET',
            document_url,
            f'/api/documents/{doc_id}/extract'
        )
        
        if success:
            return jsonify({'success': True, 'content': response})
        else:
            return jsonify({'success': False, 'error': response}), 500
    
    except Exception as e:
        logger.error(f"Document extract error: {str(e)}")
        return jsonify({'success': False, 'error': str(e)}), 500


@app.route('/api/documents/<doc_id>/summarize', methods=['GET'])
def document_summarize(doc_id):
    """Get summary of document"""
    try:
        document_url = service_registry.get_service_url('document')
        
        success, response = make_request(
            'GET',
            document_url,
            f'/api/documents/{doc_id}/summarize'
        )
        
        if success:
            return jsonify({'success': True, 'summary': response})
        else:
            return jsonify({'success': False, 'error': response}), 500
    
    except Exception as e:
        logger.error(f"Document summarize error: {str(e)}")
        return jsonify({'success': False, 'error': str(e)}), 500


# ============================================================================
# Routes - Quiz Service
# ============================================================================

# ============================================================================
# AI Quiz Generation
# ============================================================================

def generate_quiz_questions_with_ai(topic: str, num_questions: int, difficulty: str) -> list:
    """Generate quiz questions using Amazon Bedrock AI"""
    try:
        bedrock = boto3.client('bedrock-runtime', region_name='us-east-1')
        
        prompt = f"""Generate exactly {num_questions} UNIQUE multiple choice quiz questions about {topic}.
Difficulty level: {difficulty}

IMPORTANT: Generate {num_questions} DIFFERENT questions. Each question must be unique and cover different aspects of {topic}.

For each question, provide:
1. A clear, specific question about {topic}
2. Four answer choices (A, B, C, D)
3. The correct answer (0 for A, 1 for B, 2 for C, 3 for D)

Return ONLY a valid JSON array with exactly {num_questions} questions in this format:
[
  {{
    "question": "What is the main benefit of...",
    "choices": ["Specific answer A", "Specific answer B", "Specific answer C", "Specific answer D"],
    "correct_answer": 0
  }},
  {{
    "question": "How does... work in {topic}?",
    "choices": ["Different answer A", "Different answer B", "Different answer C", "Different answer D"],
    "correct_answer": 1
  }}
]

Make each question educational, specific to {topic}, and appropriate for {difficulty} level. Ensure all {num_questions} questions are different."""

        body = json.dumps({
            "anthropic_version": "bedrock-2023-05-31",
            "max_tokens": 8000,
            "messages": [
                {
                    "role": "user",
                    "content": prompt
                }
            ],
            "temperature": 0.8
        })
        
        response = bedrock.invoke_model(
            modelId='anthropic.claude-3-sonnet-20240229-v1:0',
            body=body
        )
        
        response_body = json.loads(response['body'].read())
        content = response_body['content'][0]['text']
        
        logger.info(f"AI Response: {content[:200]}...")
        
        # Extract JSON from response
        start = content.find('[')
        end = content.rfind(']') + 1
        if start != -1 and end > start:
            json_str = content[start:end]
            questions_data = json.loads(json_str)
            
            # Format questions with randomized answer positions
            questions = []
            for i, q in enumerate(questions_data):
                if i >= num_questions:
                    break
                
                # Get original data
                choices = q['choices']
                correct_idx = q['correct_answer']
                
                # Create list of (choice, is_correct) tuples
                choices_with_flags = [(choice, idx == correct_idx) for idx, choice in enumerate(choices)]
                
                # Shuffle the choices
                random.shuffle(choices_with_flags)
                
                # Extract shuffled choices and find new correct answer position
                shuffled_choices = [choice for choice, _ in choices_with_flags]
                new_correct_idx = next(idx for idx, (_, is_correct) in enumerate(choices_with_flags) if is_correct)
                
                questions.append({
                    'question_id': f'q{i + 1}',
                    'question_text': q['question'],
                    'choices': shuffled_choices,
                    'correct_answer': new_correct_idx
                })
            
            logger.info(f"Successfully generated {len(questions)} questions")
            return questions
        
    except Exception as e:
        logger.error(f"AI question generation error: {str(e)}")
    
    # Fallback to basic questions if AI fails
    return generate_fallback_questions(topic, num_questions, difficulty)


def generate_fallback_questions(topic: str, num_questions: int, difficulty: str) -> list:
    """Generate varied basic questions if AI is unavailable"""
    questions = []
    
    question_patterns = [
        f'What is the main purpose of {topic}?',
        f'Which of the following best describes {topic}?',
        f'How does {topic} improve system design?',
        f'What is a key benefit of using {topic}?',
        f'In what scenario is {topic} most useful?',
        f'What technology commonly integrates with {topic}?',
        f'What is a common challenge when implementing {topic}?',
        f'Which principle is fundamental to {topic}?',
        f'How does {topic} enhance application performance?',
        f'What is the relationship between {topic} and scalability?'
    ]
    
    for i in range(num_questions):
        pattern_index = i % len(question_patterns)
        choice_sets = [
            ['Enables better architecture and design', 'Adds unnecessary complexity', 'Only works in specific cases', 'Is no longer recommended'],
            ['Improves scalability and performance', 'Reduces system efficiency', 'Requires more resources', 'Limits deployment options'],
            ['Provides better modularity', 'Increases coupling between components', 'Makes testing harder', 'Reduces code reusability'],
            ['Enhances maintainability', 'Makes debugging more difficult', 'Increases development time', 'Reduces team collaboration']
        ]
        choice_index = i % len(choice_sets)
        
        # Get the correct answer (always first in the set)
        choices = choice_sets[choice_index].copy()
        correct_answer = choices[0]
        
        # Shuffle choices to randomize correct answer position
        random.shuffle(choices)
        
        # Find new position of correct answer
        new_correct_idx = choices.index(correct_answer)
        
        questions.append({
            'question_id': f'q{i + 1}',
            'question_text': question_patterns[pattern_index],
            'choices': choices,
            'correct_answer': new_correct_idx
        })
    return questions


@app.route('/api/quiz/generate-questions', methods=['POST'])
def generate_questions():
    """Generate AI-powered quiz questions"""
    try:
        data = request.get_json()
        topic = data.get('topic', '')
        num_questions = data.get('num_questions', 10)
        difficulty = data.get('difficulty', 'medium')
        
        if not topic:
            return jsonify({'success': False, 'error': 'Topic is required'}), 400
        
        questions = generate_quiz_questions_with_ai(topic, num_questions, difficulty)
        
        return jsonify({
            'success': True,
            'questions': questions
        })
    
    except Exception as e:
        logger.error(f"Question generation error: {str(e)}")
        return jsonify({'success': False, 'error': str(e)}), 500


@app.route('/api/quiz/generate', methods=['POST'])
def quiz_generate():
    """Generate quiz from document or topic"""
    try:
        data = request.get_json()
        title = data.get('title', 'Generated Quiz')
        description = data.get('description', '')
        difficulty = data.get('difficulty', 'medium')
        num_questions = data.get('num_questions', 10)
        
        if not title:
            return jsonify({'success': False, 'error': 'Title is required'}), 400
        
        quiz_url = service_registry.get_service_url('quiz')
        
        success, response = make_request(
            'POST',
            quiz_url,
            '/quiz/generate',
            json_data={
                'title': title,
                'description': description,
                'difficulty': difficulty,
                'num_questions': num_questions
            }
        )
        
        if success:
            return jsonify({
                'success': True,
                'data': response,
                'message': 'Quiz generated successfully'
            })
        else:
            return jsonify({'success': False, 'error': response}), 500
    
    except Exception as e:
        logger.error(f"Quiz generate error: {str(e)}")
        return jsonify({'success': False, 'error': str(e)}), 500


@app.route('/api/quiz/<quiz_id>', methods=['GET'])
def quiz_get(quiz_id):
    """Get quiz by ID"""
    try:
        quiz_url = service_registry.get_service_url('quiz')
        
        success, response = make_request(
            'GET',
            quiz_url,
            f'/quiz/{quiz_id}'
        )
        
        if success:
            return jsonify({'success': True, 'quiz': response})
        else:
            return jsonify({'success': False, 'error': response}), 500
    
    except Exception as e:
        logger.error(f"Quiz get error: {str(e)}")
        return jsonify({'success': False, 'error': str(e)}), 500


@app.route('/api/quiz/<quiz_id>/submit', methods=['POST'])
def quiz_submit(quiz_id):
    """Submit quiz answers"""
    try:
        data = request.get_json()
        user_id = data.get('user_id', 'anonymous')
        answers = data.get('answers', {})
        
        quiz_url = service_registry.get_service_url('quiz')
        
        success, response = make_request(
            'POST',
            quiz_url,
            f'/quiz/{quiz_id}/submit',
            json_data={
                'user_id': user_id,
                'answers': answers,
                'submitted_at': datetime.now().isoformat()
            }
        )
        
        if success:
            return jsonify({
                'success': True,
                'data': response,
                'message': 'Quiz submitted successfully'
            })
        else:
            return jsonify({'success': False, 'error': response}), 500
    
    except Exception as e:
        logger.error(f"Quiz submit error: {str(e)}")
        return jsonify({'success': False, 'error': str(e)}), 500


@app.route('/api/quiz/my-quizzes', methods=['GET'])
def quiz_list_user():
    """Get user's quizzes - returns empty array if backend doesn't support this yet"""
    try:
        user_id = request.args.get('user_id', 'anonymous')
        
        quiz_url = service_registry.get_service_url('quiz')
        
        success, response = make_request(
            'GET',
            quiz_url,
            '/quiz/my-quizzes',
            params={'user_id': user_id}
        )
        
        if success:
            return jsonify({'success': True, 'quizzes': response if isinstance(response, list) else []})
        else:
            # Backend doesn't have this endpoint yet, return empty array
            return jsonify({'success': True, 'quizzes': []}), 200
    
    except Exception as e:
        logger.error(f"Quiz list error: {str(e)}")
        return jsonify({'success': True, 'quizzes': []}), 200


# ============================================================================
# Error Handlers
# ============================================================================

@app.errorhandler(404)
def not_found(error):
    """Handle 404 errors"""
    return jsonify({'success': False, 'error': 'Resource not found'}), 404


@app.errorhandler(500)
def server_error(error):
    """Handle 500 errors"""
    logger.error(f"Server error: {str(error)}")
    return jsonify({'success': False, 'error': 'Internal server error'}), 500


@app.errorhandler(413)
def request_entity_too_large(error):
    """Handle file too large errors"""
    return jsonify({'success': False, 'error': 'File is too large (max 50MB)'}), 413


# ============================================================================
# Application Entry Point
# ============================================================================

if __name__ == '__main__':
    port = int(os.getenv('WEB_APP_PORT', 5000))
    debug = os.getenv('DEBUG', 'False') == 'True'
    
    logger.info(f"Starting Cloud Learning Platform Web App on port {port}")
    logger.info(f"Services: {json.dumps({k: v['url'] for k, v in service_registry.get_all_services().items()}, indent=2)}")
    
    app.run(
        host='0.0.0.0',
        port=port,
        debug=debug,
        threaded=True
    )
