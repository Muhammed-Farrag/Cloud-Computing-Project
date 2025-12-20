# Cloud Learning Platform - Web Application

Professional web application that connects to all 5 microservices of the Cloud Learning Platform. This is the central hub where users can access Text-to-Speech, Speech-to-Text, Chat, Document Reader, and Quiz Generator services through an intuitive web interface.

## 📋 Project Overview

The web application provides a unified frontend for a cloud-based learning platform with the following microservices:

| Service | Port | Description |
|---------|------|-------------|
| **Web App** | 5000 | Central hub (you are here) |
| **TTS** | 8001 | Text-to-Speech synthesis |
| **STT** | 8002 | Speech-to-Text transcription |
| **Chat** | 8003 | Real-time messaging |
| **Document Reader** | 8004 | Document processing & analysis |
| **Quiz** | 8005 | Quiz generation & assessment |

## 🎯 Features

### 🔊 Text-to-Speech
- Convert any text to natural-sounding speech
- Multiple voice options (Joanna, Matthew, Salli, Joey)
- MP3 audio output
- Real-time synthesis

### 🎙️ Speech-to-Text
- Transcribe audio files to text
- Support for MP3, WAV, M4A formats
- Drag-and-drop file upload
- Fast transcription

### 💬 Chat Service
- Real-time messaging
- Multi-room support
- Chat history
- User identification

### 📄 Document Reader
- Upload documents (PDF, DOCX, TXT, etc.)
- Extract text content
- Document summarization
- Generate quizzes from documents

### ❓ Quiz Generator
- Generate quizzes from documents or topics
- Adjustable difficulty levels
- Variable number of questions
- Track quiz results

## 🚀 Quick Start

### Prerequisites

- Docker & Docker Compose
- Python 3.11+ (for local development)
- All 5 microservices running (TTS, STT, Chat, Document Reader, Quiz)

### Local Development Setup

1. **Clone/Navigate to the web_app directory:**
```bash
cd phase\ 2/web_app
```

2. **Copy environment configuration:**
```bash
cp .env.example .env
```

3. **Install dependencies:**
```bash
pip install -r requirements.txt
```

4. **Run the Flask application:**
```bash
python app.py
```

5. **Access the web app:**
- Open browser: `http://localhost:5000`

### Docker Deployment

#### Option 1: With Updated docker-compose

```bash
cd phase\ 2

# Copy the new docker-compose file
cp docker-compose.with-webapp.yml docker-compose.yml

# Build and start all services
docker-compose build
docker-compose up -d

# View logs
docker-compose logs -f web-app

# Stop services
docker-compose down
```

#### Option 2: Build Only Web App Container

```bash
cd phase\ 2/web_app

# Build the web app image
docker build -t web-app:latest .

# Run the container
docker run -p 5000:5000 \
  -e TTS_SERVICE_URL=http://host.docker.internal:8001 \
  -e STT_SERVICE_URL=http://host.docker.internal:8002 \
  -e CHAT_SERVICE_URL=http://host.docker.internal:8003 \
  -e DOCUMENT_SERVICE_URL=http://host.docker.internal:8004 \
  -e QUIZ_SERVICE_URL=http://host.docker.internal:8005 \
  web-app:latest
```

## 📁 Project Structure

```
web_app/
├── app.py                      # Main Flask application
├── Dockerfile                  # Container configuration
├── requirements.txt            # Python dependencies
├── .env.example               # Environment template
├── README.md                  # This file
│
├── static/                    # Frontend assets
│   ├── css/
│   │   └── style.css         # Comprehensive styling
│   └── js/
│       └── main.js           # Frontend logic & API calls
│
└── templates/
    └── index.html            # Main HTML template
```

## 🔧 Configuration

### Environment Variables

Create a `.env` file from `.env.example`:

```env
# Application
WEB_APP_PORT=5000
DEBUG=False
SECRET_KEY=your-secret-key-change-in-production

# Service URLs (Docker)
TTS_SERVICE_URL=http://tts-service:8001
STT_SERVICE_URL=http://stt-service:8002
CHAT_SERVICE_URL=http://chat-service:8003
DOCUMENT_SERVICE_URL=http://document-reader-service:8004
QUIZ_SERVICE_URL=http://quiz-service:8005

# For AWS deployment, use:
# TTS_SERVICE_URL=http://[ALB-DNS]/api/tts
# STT_SERVICE_URL=http://[ALB-DNS]/api/stt
# etc.
```

## 🛠️ API Endpoints

### Dashboard
```
GET  /api/services              # Get all services and health status
```

### Text-to-Speech
```
POST /api/tts/synthesis         # Synthesize text to speech
GET  /api/tts/voices            # Get available voices
```

### Speech-to-Text
```
POST /api/stt/transcribe        # Transcribe audio file
GET  /api/stt/languages         # Get supported languages
```

### Chat
```
POST /api/chat/send             # Send message
GET  /api/chat/history          # Get chat history
```

### Documents
```
POST /api/documents/upload      # Upload document
GET  /api/documents/list        # List user's documents
GET  /api/documents/<id>/extract    # Extract text
GET  /api/documents/<id>/summarize  # Get summary
```

### Quiz
```
POST /api/quiz/generate         # Generate quiz
GET  /api/quiz/<id>             # Get quiz details
POST /api/quiz/<id>/submit      # Submit answers
GET  /api/quiz/my-quizzes       # List user's quizzes
```

## 🎨 UI/UX Features

### Dashboard
- Real-time service health monitoring
- Service status indicators
- Quick access to all features

### Responsive Design
- Works on desktop, tablet, and mobile
- Sidebar navigation with mobile menu
- Touch-friendly interface

### Modern Styling
- Clean, professional design
- Gradient headers
- Smooth animations and transitions
- Accessibility considerations

### Interactive Components
- Drag-and-drop file uploads
- Real-time chat display
- Document management
- Quiz creation and submission

## 📊 Frontend Architecture

### JavaScript Structure

**AppState** - Global state management
- User ID tracking
- Service registry
- Message/document/quiz caching

**API Layer** - Service communication
- HTTP request handling
- Error management
- Response parsing

**UI Management** - Interface updates
- Service switching
- Loading states
- Data rendering

## 🔐 Security Considerations

1. **CORS**: Configured to allow requests from web app to services
2. **File Upload**: 
   - Size limit: 50MB
   - Allowed extensions: pdf, txt, docx, doc, pptx, jpg, jpeg, png, mp3, wav, m4a
3. **Session Management**: Client-side user ID tracking
4. **Secret Key**: Change `SECRET_KEY` in production

## 📈 Performance Optimization

- Lazy loading of services
- Efficient API caching
- Responsive image loading
- Optimized CSS and JavaScript

## 🚨 Troubleshooting

### Services Not Connecting

1. **Verify Services Running:**
```bash
# Check if services are running
docker-compose ps

# Check service health
curl http://localhost:8001/health
curl http://localhost:8002/health
curl http://localhost:8003/health
curl http://localhost:8004/health
curl http://localhost:8005/health
```

2. **Check Service URLs:**
Verify `TTS_SERVICE_URL`, `STT_SERVICE_URL`, etc. in `.env` are correct for your environment.

3. **View Logs:**
```bash
docker-compose logs web-app
docker-compose logs tts-service
# etc.
```

### Port Conflicts

If port 5000 is already in use:
```bash
# In .env
WEB_APP_PORT=5001

# Or in docker-compose
ports:
  - "5001:5000"
```

### File Upload Issues

- Ensure `uploads/` directory exists and is writable
- Check file size doesn't exceed 50MB
- Verify file extension is allowed

## 📚 Integration with Microservices

### TTS Service Integration
```javascript
// Sends text and voice preference to TTS service
// Receives MP3 audio URL
API.tts.synthesize("Hello world", "Joanna")
```

### STT Service Integration
```javascript
// Sends audio file to STT service
// Receives transcribed text
API.stt.transcribe(audioFile)
```

### Chat Integration
```javascript
// Sends messages to chat service
// Retrieves message history
API.chat.sendMessage(message)
API.chat.getHistory()
```

### Document Integration
```javascript
// Uploads documents, extracts content
// Generates summaries
API.documents.upload(file, title)
API.documents.extract(docId)
```

### Quiz Integration
```javascript
// Generates quizzes, submits answers
// Retrieves results
API.quiz.generate(docId, topic, difficulty, numQuestions)
API.quiz.submit(quizId, answers)
```

## 🚀 AWS Deployment

### Updating Service URLs for AWS

Update `.env` with your ALB (Application Load Balancer) DNS:

```env
TTS_SERVICE_URL=http://api-gateway-alb.us-east-1.elb.amazonaws.com/api/tts
STT_SERVICE_URL=http://api-gateway-alb.us-east-1.elb.amazonaws.com/api/stt
CHAT_SERVICE_URL=http://api-gateway-alb.us-east-1.elb.amazonaws.com/api/chat
DOCUMENT_SERVICE_URL=http://api-gateway-alb.us-east-1.elb.amazonaws.com/api/documents
QUIZ_SERVICE_URL=http://api-gateway-alb.us-east-1.elb.amazonaws.com/api/quiz
```

### Deploy to ECS

```bash
# Build and push image
docker build -t web-app:latest .
docker tag web-app:latest 123456789.dkr.ecr.us-east-1.amazonaws.com/web-app:latest
docker push 123456789.dkr.ecr.us-east-1.amazonaws.com/web-app:latest

# Update ECS task definition with new image
# Then update ECS service
```

## 📝 Development Guidelines

### Adding New Features

1. **Backend (Flask)**
   - Add route in `app.py`
   - Use `make_request()` helper for service calls
   - Return JSON responses

2. **Frontend (HTML/CSS/JS)**
   - Add UI elements in `templates/index.html`
   - Style in `static/css/style.css`
   - Add JavaScript handlers in `static/js/main.js`

### Code Standards

- Use semantic HTML
- Follow CSS custom properties for theming
- Use async/await for API calls
- Add error handling for all requests

## 🧪 Testing

### Manual Testing

1. **Test Service Health:**
```bash
# Visit dashboard and verify all services show as "Healthy"
curl http://localhost:5000/api/services
```

2. **Test Each Service:**
- Use the web UI to test each service
- Check console logs for errors
- Verify responses from microservices

### Automated Testing

```bash
# Run health checks
python -c "import urllib.request; urllib.request.urlopen('http://localhost:5000/').close()"
```

## 📦 Dependencies

- **Flask 3.0.0** - Web framework
- **Flask-CORS 4.0.0** - CORS handling
- **Flask-Session 0.5.0** - Session management
- **requests 2.31.0** - HTTP client
- **python-dotenv 1.0.0** - Environment configuration
- **Werkzeug 3.0.0** - WSGI utilities

## 📄 License

Part of Cloud Learning Platform project - Semester 7 Cloud Computing

## 👥 Support

For issues or questions:
1. Check the troubleshooting section
2. Review microservice logs
3. Verify environment configuration
4. Check network connectivity between services

## 🎓 Learning Resources

- [Flask Documentation](https://flask.palletsprojects.com/)
- [Modern JavaScript](https://javascript.info/)
- [Docker Compose](https://docs.docker.com/compose/)
- [RESTful API Design](https://restfulapi.net/)

---

**Built with ❤️ for Cloud Computing Education**
