# Cloud Learning Platform - Web App Documentation Index

## 📚 Complete Documentation & File Guide

### Quick Links

- **🚀 [Get Started Now](#quick-start)** - 30 seconds to running web app
- **📖 [Full Documentation](#documentation)** - Complete guides
- **🔧 [Configuration](#configuration)** - Setup & customization
- **🐛 [Troubleshooting](#troubleshooting)** - Common issues & solutions
- **📊 [Architecture](#architecture)** - System design

---

## 🚀 Quick Start

### Option 1: PowerShell (Windows)
```powershell
cd "phase 2\web_app"
.\start.ps1
# Opens: http://localhost:5000
```

### Option 2: Bash (Linux/Mac)
```bash
cd "phase 2/web_app"
chmod +x start.sh
./start.sh
# Opens: http://localhost:5000
```

### Option 3: Manual Docker
```bash
cd "phase 2"
docker-compose -f docker-compose.with-webapp.yml up -d
# Web app: http://localhost:5000
```

### Option 4: Local Python
```bash
cd "phase 2/web_app"
pip install -r requirements.txt
python app.py
# Web app: http://localhost:5000
```

---

## 📖 Documentation

### Core Files

| File | Purpose | When to Read |
|------|---------|--------------|
| **README.md** | Complete project documentation | Starting with the project |
| **DEPLOYMENT_GUIDE.md** | Operations & deployment reference | Deploying to production |
| **INDEX.md** (this file) | Navigation guide | Finding what you need |

### Getting Started
1. **First time?** Start with [README.md](README.md)
2. **Deploying?** Read [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md)
3. **Need help?** See [Troubleshooting](#troubleshooting) section

---

## 📁 Project Structure

```
web_app/
├── 📄 app.py                    (700+ lines) Flask backend
├── 🐳 Dockerfile                Container configuration
├── 📦 requirements.txt           Python dependencies
├── ⚙️ .env.example              Configuration template
│
├── 📚 README.md                 Full documentation ⭐ START HERE
├── 📚 DEPLOYMENT_GUIDE.md       Operations guide
├── 📚 INDEX.md                  This file
│
├── 🚀 start.sh                  Quick start (Linux/Mac)
├── 🚀 start.ps1                 Quick start (Windows)
│
├── templates/
│   └── 🌐 index.html            (450+ lines) Main UI
│
└── static/
    ├── css/
    │   └── 🎨 style.css         (2500+ lines) Styling
    └── js/
        └── ⚙️ main.js           (1000+ lines) Frontend logic
```

---

## 🔧 Configuration

### First Run Setup

1. **Copy environment file:**
   ```bash
   cp .env.example .env
   ```

2. **Edit `.env` if needed:**
   - Change `SECRET_KEY` for production
   - Update service URLs if not using Docker
   - Adjust `WEB_APP_PORT` if 5000 is taken

3. **Start the application:**
   - Use `start.sh` / `start.ps1`, or
   - Run `docker-compose`, or
   - Run `python app.py` directly

### Environment Variables

```env
# Application Settings
WEB_APP_PORT=5000                # Port to run on
DEBUG=False                      # Development mode
SECRET_KEY=your-secret-key       # Change in production!

# Service URLs (Docker)
TTS_SERVICE_URL=http://tts-service:8001
STT_SERVICE_URL=http://stt-service:8002
CHAT_SERVICE_URL=http://chat-service:8003
DOCUMENT_SERVICE_URL=http://document-reader-service:8004
QUIZ_SERVICE_URL=http://quiz-service:8005

# For AWS/ALB, use:
# TTS_SERVICE_URL=http://[ALB-DNS]/api/tts
# STT_SERVICE_URL=http://[ALB-DNS]/api/stt
# etc.
```

---

## 🌐 Access Points

### After Starting

| Service | URL | Port | Purpose |
|---------|-----|------|---------|
| **Web App** | http://localhost:5000 | 5000 | Main interface ⭐ |
| **TTS** | http://localhost:8001 | 8001 | Text-to-Speech |
| **STT** | http://localhost:8002 | 8002 | Speech-to-Text |
| **Chat** | http://localhost:8003 | 8003 | Messaging |
| **Documents** | http://localhost:8004 | 8004 | File Processing |
| **Quiz** | http://localhost:8005 | 8005 | Assessments |

### Useful Endpoints

```
GET  http://localhost:5000/                    Dashboard
GET  http://localhost:5000/api/services        Service status
POST http://localhost:5000/api/tts/synthesis   Synthesize speech
POST http://localhost:5000/api/stt/transcribe  Transcribe audio
POST http://localhost:5000/api/chat/send       Send message
POST http://localhost:5000/api/documents/upload Upload document
POST http://localhost:5000/api/quiz/generate   Generate quiz
```

---

## 🐛 Troubleshooting

### "Port 5000 already in use"
```bash
# Option 1: Use different port
echo "WEB_APP_PORT=5001" >> .env

# Option 2: Kill process using port
# Windows (PowerShell):
Get-Process -Id (Get-NetTCPConnection -LocalPort 5000).OwningProcess | Stop-Process -Force

# Mac/Linux:
sudo lsof -ti :5000 | xargs kill -9
```

### "Cannot connect to services"
```bash
# Check if services are running
docker-compose ps

# View service logs
docker-compose logs tts-service    # for TTS, etc.

# Verify network
docker network inspect cloud-learning
```

### "Module not found" error
```bash
# Install dependencies
pip install -r requirements.txt

# Or in Docker
docker-compose build --no-cache web-app
```

### "CORS/Connection errors in browser"
- Check browser console (F12 → Console tab)
- Verify `.env` service URLs are correct
- Ensure all services are running
- Check network tab in dev tools

### Detailed Troubleshooting
See **[DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md#troubleshooting)** for comprehensive solutions.

---

## 📊 Architecture

### System Components

```
┌─────────────────────────────────────────────────────┐
│              User Browser (Web UI)                  │
│           HTML / CSS / JavaScript                   │
└────────────────────┬────────────────────────────────┘
                     │ HTTP/WebSockets
                     ▼
┌─────────────────────────────────────────────────────┐
│         Web App (Flask Backend)                     │
│              Port 5000                              │
│  • Service Registry  • API Layer  • Error Handler   │
└──────────┬──────────┬──────────┬──────────┬─────────┘
           │          │          │          │
    ┌──────▼──┐ ┌────▼────┐ ┌───▼────┐ ┌──▼────┐
    │ TTS:    │ │ STT:    │ │ Chat:  │ │ Docs: │
    │ 8001    │ │ 8002    │ │ 8003   │ │ 8004  │
    └─────────┘ └─────────┘ └────────┘ └───────┘
           ▲          ▲          ▲          ▲
           └──────────┴──────────┴──────────┘
                    │ Kafka
                    ▼
    ┌──────────────────────────────┐
    │   Message Broker (Kafka)     │
    │   Topic Management           │
    └──────────────────────────────┘
                    │
    ┌───────────────┴───────────────┐
    ▼                               ▼
 ┌──────────────┐          ┌─────────────────┐
 │   RDS Db    │          │   S3 Storage    │
 │ PostgreSQL  │          │   (Documents)   │
 └─────────────┘          └─────────────────┘
```

### Data Flow Example: TTS

```
1. User enters text & selects voice in web UI
   ↓
2. Frontend calls: POST /api/tts/synthesis
   ↓
3. Web app validates & forwards to TTS service
   ↓
4. TTS uses AWS Polly to generate audio
   ↓
5. Audio stored in S3 bucket
   ↓
6. Service returns audio URL to web app
   ↓
7. Web app returns URL to frontend
   ↓
8. Browser plays audio via HTML5 audio player
```

---

## 🎯 Features Overview

### 🔊 Text-to-Speech
- ✅ Convert text to speech
- ✅ Multiple voice options
- ✅ MP3 audio output
- ✅ Real-time synthesis

### 🎙️ Speech-to-Text
- ✅ Transcribe audio files
- ✅ Support for multiple formats
- ✅ Drag-and-drop upload
- ✅ Fast processing

### 💬 Chat
- ✅ Real-time messaging
- ✅ Multi-room support
- ✅ Message history
- ✅ User tracking

### 📄 Documents
- ✅ Upload documents
- ✅ Extract content
- ✅ Summarization
- ✅ Generate quizzes

### ❓ Quiz
- ✅ Generate quizzes
- ✅ Adjustable difficulty
- ✅ Question variety
- ✅ Results tracking

---

## 🚀 Deployment Options

### Local Development
```bash
python app.py
```

### Docker (Recommended)
```bash
docker-compose -f docker-compose.with-webapp.yml up -d
```

### AWS Deployment
See **[DEPLOYMENT_GUIDE.md - AWS Section](DEPLOYMENT_GUIDE.md#production-deployment)**

### Other Platforms
- Heroku
- Google Cloud Run
- Microsoft Azure Container Instances
- DigitalOcean

---

## 📈 Performance & Monitoring

### Health Check
```bash
curl http://localhost:5000/api/services
```

### View Logs
```bash
docker-compose logs -f web-app
```

### Monitor Resources
```bash
docker stats web-app
```

---

## 🔐 Security

✅ **File Upload Security**
- Extension whitelist
- Size limit (50MB)
- Secure filename handling

✅ **Configuration**
- Secrets in `.env`
- Environment-specific configs
- Production flags

✅ **Error Handling**
- No sensitive data exposure
- Proper logging
- User-friendly messages

✅ **Best Practices**
- CORS configuration
- Session management
- Input validation

---

## 📚 Technology Stack

| Layer | Technology | Version |
|-------|-----------|---------|
| **Backend** | Python | 3.11+ |
| **Web Framework** | Flask | 3.0.0 |
| **Frontend** | HTML5/CSS3/JS | Modern |
| **Containerization** | Docker | Latest |
| **Orchestration** | Docker Compose | 3.9 |
| **Messaging** | Kafka | 7.5.0 |
| **Database** | PostgreSQL | RDS |
| **Storage** | S3 | AWS |

---

## 📞 Getting Help

### Documentation Priority
1. **Quick Help** → [Troubleshooting](#troubleshooting) section
2. **Setup Issues** → [README.md](README.md#troubleshooting)
3. **Operations** → [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md)
4. **Code Questions** → Check inline comments in source files

### Common Tasks

| Task | Where to Go |
|------|------------|
| Start web app | Top of this file (Quick Start) |
| Deploy to AWS | DEPLOYMENT_GUIDE.md - AWS Section |
| Fix connection error | DEPLOYMENT_GUIDE.md - Troubleshooting |
| Configure services | .env.example & README.md |
| Check API endpoints | README.md - API Endpoints section |
| Scale application | DEPLOYMENT_GUIDE.md - Scaling section |

---

## ✅ Verification Checklist

After starting, verify:

- [ ] Web app accessible at http://localhost:5000
- [ ] Dashboard loads without errors
- [ ] All 5 services show as "Healthy"
- [ ] Can synthesize text to speech
- [ ] Can upload and transcribe audio
- [ ] Chat messages send successfully
- [ ] Documents upload without errors
- [ ] Quiz generation works

---

## 🎓 Next Steps

### Just Starting?
1. Read [README.md](README.md) - 5 min read
2. Run `start.sh` or `start.ps1`
3. Visit http://localhost:5000
4. Try each service

### Ready to Deploy?
1. Read [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) - 10 min read
2. Follow AWS deployment section
3. Update .env with ALB DNS
4. Deploy to production

### Want to Customize?
1. Check app.py for backend routes
2. Edit templates/index.html for UI
3. Modify static/css/style.css for styling
4. Update static/js/main.js for logic

---

## 📞 Support

**Documentation Files:**
- README.md - Full documentation
- DEPLOYMENT_GUIDE.md - Operations guide
- INDEX.md - This navigation file
- app.py - Source code with comments
- static/js/main.js - Frontend code with comments

**Quick Commands:**
```bash
# View logs
docker-compose logs -f web-app

# Restart services
docker-compose restart

# Stop everything
docker-compose down

# See all containers
docker-compose ps
```

---

## 🎉 You're All Set!

Your Cloud Learning Platform web app is ready to use. Start with the Quick Start section above, or read the full README.md for comprehensive documentation.

**Happy learning!** 🚀

---

**Last Updated:** December 2025  
**Web App Version:** 1.0.0  
**Status:** Production Ready ✅
