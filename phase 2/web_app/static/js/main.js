/**
 * Cloud Learning Platform - Main JavaScript
 * Handles all frontend interactions and service communication
 */

// ============================================================================
// Global State Management
// ============================================================================

const AppState = {
    currentService: 'dashboard',
    userId: localStorage.getItem('userId') || 'User-' + Math.random().toString(36).substr(2, 9),
    services: {},
    chatMessages: [],
    documents: [],
    quizzes: [],
    currentConversationId: null,
    currentQuiz: null,
    currentQuizId: null,
    
    init() {
        localStorage.setItem('userId', this.userId);
        console.log('App initialized with User ID:', this.userId);
    }
};

// ============================================================================
// API Communication Layer
// ============================================================================

const API = {
    async request(endpoint, options = {}) {
        try {
            const method = options.method || 'GET';
            const headers = {
                'Content-Type': 'application/json',
                ...options.headers
            };

            const fetchOptions = {
                method,
                headers
            };

            if (options.body) {
                fetchOptions.body = typeof options.body === 'string' 
                    ? options.body 
                    : JSON.stringify(options.body);
            }

            const response = await fetch(endpoint, fetchOptions);
            
            if (!response.ok) {
                throw new Error(`HTTP ${response.status}: ${response.statusText}`);
            }

            // Handle different content types
            const contentType = response.headers.get('content-type');
            if (contentType?.includes('application/json')) {
                return await response.json();
            } else if (contentType?.includes('audio')) {
                return await response.blob();
            } else {
                return await response.text();
            }
        } catch (error) {
            console.error('API request error:', error);
            throw error;
        }
    },

    async getServices() {
        return this.request('/api/services');
    },

    // TTS Service
    tts: {
        synthesize(text, voice = 'Joanna') {
            return fetch('/api/tts/synthesize', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ text, voice })
            }).then(response => {
                if (!response.ok) {
                    return response.json().then(err => {
                        throw new Error(err.error || 'TTS synthesis failed');
                    });
                }
                return response.blob(); // Return audio as blob
            });
        },
        getVoices() {
            return API.request('/api/tts/voices');
        }
    },

    // STT Service
    stt: {
        transcribe(audioFile) {
            const formData = new FormData();
            formData.append('audio', audioFile);
            
            return fetch('/api/stt/transcribe', {
                method: 'POST',
                body: formData
            }).then(r => r.json());
        },
        getLanguages() {
            return API.request('/api/stt/languages');
        }
    },

    // Chat Service
    chat: {
        async createConversation(title = 'General Chat') {
            return API.request('/api/chat/conversations', {
                method: 'POST',
                body: {
                    user_id: AppState.userId,
                    title
                }
            });
        },
        sendMessage(conversationId, message) {
            return API.request(`/api/chat/conversations/${conversationId}/messages`, {
                method: 'POST',
                body: {
                    sender_id: AppState.userId,
                    content: message
                }
            });
        },
        getMessages(conversationId, limit = 50) {
            return API.request(`/api/chat/conversations/${conversationId}/messages?limit=${limit}`);
        },
        getConversations() {
            return API.request(`/api/chat/conversations?user_id=${AppState.userId}`);
        }
    },

    // Document Service
    documents: {
        upload(file, title) {
            const formData = new FormData();
            formData.append('document', file);
            formData.append('user_id', AppState.userId);
            formData.append('title', title || file.name);
            
            return fetch('/api/documents/upload', {
                method: 'POST',
                body: formData
            }).then(r => r.json());
        },
        list() {
            return API.request(`/api/documents?user_id=${AppState.userId}`);
        },
        get(docId) {
            return API.request(`/api/documents/${docId}`);
        },
        delete(docId) {
            return API.request(`/api/documents/${docId}`, { method: 'DELETE' });
        }
    },

    // Quiz Service
    quiz: {
        generate(docId, topic, difficulty = 'medium', numQuestions = 10) {
            return API.request('/api/quiz/generate', {
                method: 'POST',
                body: {
                    title: topic || 'Generated Quiz',
                    description: `A ${difficulty} difficulty quiz${topic ? ' about ' + topic : ''}`,
                    difficulty,
                    num_questions: numQuestions
                }
            });
        },
        get(quizId) {
            return API.request(`/quiz/${quizId}`);
        },
        submit(quizId, answers) {
            return API.request(`/api/quiz/${quizId}/submit`, {
                method: 'POST',
                body: {
                    user_id: AppState.userId,
                    answers
                }
            });
        },
        list() {
            return API.request(`/api/quiz/my-quizzes?user_id=${AppState.userId}`);
        }
    }
};

// ============================================================================
// UI Management
// ============================================================================

const UI = {
    switchService(serviceName) {
        // Hide all views
        document.querySelectorAll('.view').forEach(v => v.classList.remove('active'));
        document.querySelectorAll('.nav-item').forEach(n => n.classList.remove('active'));
        
        // Show selected view
        const viewId = serviceName === 'dashboard' ? 'dashboard-view' : `${serviceName}-view`;
        const view = document.getElementById(viewId);
        if (view) {
            view.classList.add('active');
        }
        
        // Mark nav item as active
        const navItem = document.querySelector(`[data-service="${serviceName}"]`);
        if (navItem) {
            navItem.classList.add('active');
        }
        
        AppState.currentService = serviceName;
    },

    showLoading(selector) {
        const loading = document.querySelector(`${selector}-loading`);
        if (loading) loading.classList.remove('hidden');
    },

    hideLoading(selector) {
        const loading = document.querySelector(`${selector}-loading`);
        if (loading) loading.classList.add('hidden');
    },

    showSuccess(message) {
        console.log('✅ Success:', message);
        // You could add a toast notification here
    },

    showError(message) {
        console.error('❌ Error:', message);
        alert('Error: ' + message);
    },

    updateServiceGrid(services) {
        const grid = document.getElementById('services-grid');
        if (!grid) return;

        grid.innerHTML = services.map(service => `
            <div class="service-card" onclick="UI.switchService('${service.id}')">
                <div class="service-card-header">
                    <span class="service-card-icon">${service.icon}</span>
                    <div>
                        <div class="service-card-title">${service.name}</div>
                        <span class="service-card-status ${service.healthy ? 'healthy' : 'unhealthy'}">
                            <span class="status-dot" style="background: ${service.healthy ? '#10b981' : '#ef4444'}"></span>
                            ${service.healthy ? 'Healthy' : 'Offline'}
                        </span>
                    </div>
                </div>
                <p class="service-card-description">${service.description}</p>
            </div>
        `).join('');
    },

    updateStatusIndicator(healthStatus) {
        const healthyCount = Object.values(healthStatus).filter(h => h).length;
        const totalCount = Object.keys(healthStatus).length;
        const indicator = document.getElementById('status-indicator');
        const statusText = document.getElementById('status-text');
        const statusDot = indicator?.querySelector('.status-dot');

        if (indicator && statusText) {
            const allHealthy = healthyCount === totalCount;
            statusDot.style.backgroundColor = allHealthy ? '#10b981' : '#ef4444';
            statusText.textContent = `${healthyCount}/${totalCount} Services Online`;
        }
    }
};

// ============================================================================
// Service Initialization
// ============================================================================

async function initializeDashboard() {
    try {
        UI.showLoading('#dashboard');
        const response = await API.getServices();
        
        if (response.success) {
            UI.updateServiceGrid(response.services);
            AppState.services = response.services;
            
            // Get health status
            const healthStatus = {};
            response.services.forEach(s => {
                healthStatus[s.id] = s.healthy;
            });
            UI.updateStatusIndicator(healthStatus);
        }
    } catch (error) {
        UI.showError('Failed to load services: ' + error.message);
    } finally {
        UI.hideLoading('#dashboard');
    }
}

// ============================================================================
// TTS Service Handlers
// ============================================================================

function setupTTSHandlers() {
    const synthesizeBtn = document.getElementById('tts-synthesize-btn');
    const textInput = document.getElementById('tts-text');

    if (synthesizeBtn) {
        synthesizeBtn.addEventListener('click', async () => {
            const text = textInput?.value?.trim();
            const voice = document.getElementById('tts-voice')?.value || 'Joanna';

            if (!text) {
                UI.showError('Please enter text to synthesize');
                return;
            }

            UI.showLoading('#tts');
            try {
                const audioBlob = await API.tts.synthesize(text, voice);
                
                // Create URL from blob
                const audioUrl = URL.createObjectURL(audioBlob);
                const output = document.getElementById('tts-output');
                output.innerHTML = `
                    <div style="text-align: center;">
                        <p><strong>Synthesis Complete</strong></p>
                        <p>Voice: <em>${voice}</em></p>
                        <audio controls class="audio-player" autoplay>
                            <source src="${audioUrl}" type="audio/mpeg">
                            Your browser does not support audio playback.
                        </audio>
                        <br><br>
                        <a href="${audioUrl}" download="synthesized-audio.mp3" class="btn btn-secondary">
                            <i class="fas fa-download"></i> Download Audio
                        </a>
                    </div>
                `;
                UI.showSuccess('Text synthesized successfully');
            } catch (error) {
                UI.showError(error.message);
            } finally {
                UI.hideLoading('#tts');
            }
        });
    }
}

// ============================================================================
// STT Service Handlers
// ============================================================================

function setupSTTHandlers() {
    const fileInput = document.getElementById('stt-file');
    const transcribeBtn = document.getElementById('stt-transcribe-btn');
    const fileLabel = document.querySelector('[for="stt-file"]');

    if (fileInput) {
        fileInput.addEventListener('change', (e) => {
            transcribeBtn.disabled = !e.target.files.length;
            if (e.target.files.length) {
                fileLabel.innerHTML = `
                    <i class="fas fa-check"></i>
                    <span>${e.target.files[0].name}</span>
                `;
            }
        });

        // Drag and drop
        ['dragenter', 'dragover', 'dragleave', 'drop'].forEach(eventName => {
            fileLabel.addEventListener(eventName, preventDefaults, false);
        });

        ['dragenter', 'dragover'].forEach(eventName => {
            fileLabel.addEventListener(eventName, () => {
                fileLabel.style.borderColor = '#6366f1';
                fileLabel.style.backgroundColor = 'rgba(99, 102, 241, 0.1)';
            });
        });

        ['dragleave', 'drop'].forEach(eventName => {
            fileLabel.addEventListener(eventName, () => {
                fileLabel.style.borderColor = '';
                fileLabel.style.backgroundColor = '';
            });
        });

        fileLabel.addEventListener('drop', (e) => {
            const dt = e.dataTransfer;
            const files = dt.files;
            fileInput.files = files;
            transcribeBtn.disabled = !files.length;
        });
    }

    if (transcribeBtn) {
        transcribeBtn.addEventListener('click', async () => {
            const file = fileInput?.files[0];
            if (!file) return;

            UI.showLoading('#stt');
            try {
                const response = await API.stt.transcribe(file);
                
                if (response.success && response.data) {
                    const output = document.getElementById('stt-output');
                    const transcriptionText = response.data.text || 'No transcription available';
                    const confidence = response.data.confidence;
                    
                    output.innerHTML = `
                        <div>
                            <p><strong>Transcription:</strong></p>
                            <pre>${escapeHtml(transcriptionText)}</pre>
                            ${confidence ? `<p><small>Confidence: ${(confidence * 100).toFixed(1)}%</small></p>` : ''}
                        </div>
                    `;
                    UI.showSuccess('Audio transcribed successfully');
                    fileInput.value = '';
                    fileLabel.innerHTML = '<i class="fas fa-upload"></i><span>Drop audio file or click to browse</span>';
                    transcribeBtn.disabled = true;
                } else {
                    UI.showError(response.error || 'Failed to transcribe');
                }
            } catch (error) {
                UI.showError(error.message);
            } finally {
                UI.hideLoading('#stt');
            }
        });
    }
}

// ============================================================================
// Chat Service Handlers
// ============================================================================

function setupChatHandlers() {
    const sendBtn = document.getElementById('chat-send-btn');
    const messageInput = document.getElementById('chat-message');
    const userInput = document.getElementById('chat-user-id');

    if (sendBtn) {
        const sendMessage = async () => {
            const message = messageInput?.value?.trim();
            if (!message) return;

            try {
                // Ensure we have a conversation
                if (!AppState.currentConversationId) {
                    await loadChatHistory();
                }
                
                const response = await API.chat.sendMessage(AppState.currentConversationId, message);
                console.log('Chat service response:', response);
                
                // Web app wraps the response in {success: true, message: {...}}
                const messageData = response.message || response;
                
                console.log('Message data:', messageData);
                console.log('Has user_message_id?', !!messageData.user_message_id);
                console.log('Has ai_response?', !!messageData.ai_response);
                console.log('AI response content:', messageData.ai_response);
                
                if (messageData.user_message_id && messageData.ai_response) {
                    // Add user message
                    AppState.chatMessages.push({
                        message_id: messageData.user_message_id,
                        content: message,
                        sender_id: AppState.userId,
                        sender_name: messageData.sender_name || AppState.userId,
                        sent_at: messageData.sent_at || new Date().toISOString()
                    });
                    
                    // Add AI response
                    AppState.chatMessages.push({
                        message_id: messageData.ai_message_id,
                        content: messageData.ai_response,
                        sender_id: "AI Assistant",
                        sender_name: "AI Assistant",
                        sent_at: messageData.sent_at || new Date().toISOString()
                    });
                    
                    console.log('Messages added to AppState.chatMessages:', AppState.chatMessages);
                    messageInput.value = '';
                    updateChatDisplay();
                } else {
                    console.warn('Response missing required fields:', messageData);
                    UI.showError(messageData.error || 'Failed to send message');
                }
            } catch (error) {
                UI.showError(error.message);
            }
        };

        sendBtn.addEventListener('click', sendMessage);
        messageInput?.addEventListener('keypress', (e) => {
            if (e.key === 'Enter' && !e.shiftKey) {
                e.preventDefault();
                sendMessage();
            }
        });
    }

    // Load chat history
    loadChatHistory();
}

async function loadChatHistory() {
    try {
        // First, get or create a conversation
        if (!AppState.currentConversationId) {
            const convResponse = await API.chat.getConversations();
            if (convResponse.conversations && convResponse.conversations.length > 0) {
                AppState.currentConversationId = convResponse.conversations[0].conversation_id;
            } else {
                // Create a new conversation
                const newConv = await API.chat.createConversation('My Chat');
                // Handle wrapped response from web app
                const conversation = newConv.conversation || newConv;
                if (conversation && conversation.conversation_id) {
                    AppState.currentConversationId = conversation.conversation_id;
                } else {
                    console.warn('Failed to create conversation', newConv);
                    AppState.chatMessages = [];
                    return;
                }
            }
        }
        
        // Load messages from the conversation
        const response = await API.chat.getMessages(AppState.currentConversationId);
        // Handle wrapped response
        const messages = response.messages || [];
        if (Array.isArray(messages)) {
            AppState.chatMessages = messages;
            updateChatDisplay();
        } else {
            AppState.chatMessages = [];
        }
    } catch (error) {
        console.warn('Could not load chat history:', error.message);
        AppState.chatMessages = [];
    }
}

function updateChatDisplay() {
    const messagesContainer = document.getElementById('chat-messages');
    if (!messagesContainer) return;

    if (!AppState.chatMessages.length) {
        messagesContainer.innerHTML = `
            <div class="message ai-message">
                <div class="message-avatar">🤖</div>
                <div class="message-content">
                    <div class="message-sender">AI Assistant</div>
                    <div class="message-text">Hello! I'm your AI Learning Assistant. Upload some documents and I can help answer questions about them, or ask me to generate a quiz!</div>
                    <div class="message-time">Just now</div>
                </div>
            </div>
        `;
        return;
    }

    messagesContainer.innerHTML = AppState.chatMessages.map(msg => {
        const isUser = msg.sender_id === AppState.userId || msg.sender_name === AppState.userId;
        const senderName = msg.sender_name || msg.sender_id || 'User';
        const messageClass = isUser ? 'user-message' : 'ai-message';
        const avatar = isUser ? '👤' : '🤖';
        const displayName = isUser ? 'You' : 'AI Assistant';
        const content = msg.message || msg.content || '';
        const timestamp = msg.sent_at || msg.timestamp || new Date().toISOString();
        const timeStr = new Date(timestamp).toLocaleTimeString([], {hour: '2-digit', minute:'2-digit'});
        
        return `
            <div class="message ${messageClass}">
                <div class="message-avatar">${avatar}</div>
                <div class="message-content">
                    <div class="message-sender">${displayName}</div>
                    <div class="message-text">${escapeHtml(content)}</div>
                    <div class="message-time">${timeStr}</div>
                </div>
            </div>
        `;
    }).join('');

    // Scroll to bottom
    messagesContainer.scrollTop = messagesContainer.scrollHeight;
}

// ============================================================================
// Document Service Handlers
// ============================================================================

function setupDocumentHandlers() {
    const fileInput = document.getElementById('doc-file');
    const uploadBtn = document.getElementById('doc-upload-btn');
    const titleInput = document.getElementById('doc-title');
    const fileLabel = document.querySelector('[for="doc-file"]');

    if (fileInput) {
        fileInput.addEventListener('change', (e) => {
            uploadBtn.disabled = !e.target.files.length;
            if (e.target.files.length) {
                titleInput.value = titleInput.value || e.target.files[0].name;
                fileLabel.innerHTML = `
                    <i class="fas fa-check"></i>
                    <span>${e.target.files[0].name}</span>
                `;
            }
        });

        // Drag and drop
        ['dragenter', 'dragover', 'dragleave', 'drop'].forEach(eventName => {
            fileLabel.addEventListener(eventName, preventDefaults, false);
        });

        fileLabel.addEventListener('drop', (e) => {
            fileInput.files = e.dataTransfer.files;
            uploadBtn.disabled = !e.dataTransfer.files.length;
        });
    }

    if (uploadBtn) {
        uploadBtn.addEventListener('click', async () => {
            const file = fileInput?.files[0];
            const title = titleInput?.value || file.name;

            if (!file) return;

            UI.showLoading('#doc');
            try {
                const response = await API.documents.upload(file, title);
                if (response.document_id || response.success) {
                    UI.showSuccess('Document uploaded successfully');
                    fileInput.value = '';
                    titleInput.value = '';
                    fileLabel.innerHTML = '<i class="fas fa-upload"></i><span>Drop document or click to browse</span>';
                    uploadBtn.disabled = true;
                    await loadDocuments();
                } else {
                    UI.showError(response.error || 'Upload failed');
                }
            } catch (error) {
                UI.showError(error.message);
            } finally {
                UI.hideLoading('#doc');
            }
        });
    }

    loadDocuments();
}

async function loadDocuments() {
    try {
        const response = await API.documents.list();
        if (response.success || response.documents) {
            AppState.documents = response.documents || [];
            updateDocumentsList();
        }
    } catch (error) {
        console.warn('Could not load documents:', error.message);
        AppState.documents = [];
        updateDocumentsList();
    }
}

function updateDocumentsList() {
    const list = document.getElementById('doc-list');
    if (!list) return;

    if (!AppState.documents || !AppState.documents.length) {
        list.innerHTML = '<p class="placeholder">No documents uploaded yet...</p>';
        return;
    }

    list.innerHTML = AppState.documents.map(doc => `
        <div class="document-item">
            <div class="document-item-icon">📄</div>
            <div class="document-item-title">${escapeHtml(doc.title || doc.name || 'Untitled')}</div>
            <div class="document-item-date">${new Date(doc.uploaded_at || doc.created_at || Date.now()).toLocaleDateString()}</div>
            <div class="document-item-actions">
                <button class="btn btn-secondary" onclick="viewDocument('${doc.document_id || doc.id}')">
                    <i class="fas fa-eye"></i> View
                </button>
                <button class="btn btn-secondary" onclick="generateQuizFromDoc('${doc.document_id || doc.id}')">
                    <i class="fas fa-quiz"></i> Quiz
                </button>
                <button class="btn btn-danger" onclick="deleteDocument('${doc.document_id || doc.id}')">
                    <i class="fas fa-trash"></i> Delete
                </button>
            </div>
        </div>
    `).join('');
}

async function viewDocument(docId) {
    UI.showLoading('#doc');
    try {
        const response = await API.documents.get(docId);
        if (response.document_id || response.id) {
            const doc = response;
            UI.showSuccess(`Document: ${doc.title || 'Untitled'} - ${doc.page_count || 0} pages`);
            // Could display document viewer here
        } else {
            UI.showError('Failed to load document');
        }
    } catch (error) {
        UI.showError(error.message);
    } finally {
        UI.hideLoading('#doc');
    }
}

async function deleteDocument(docId) {
    if (!confirm('Are you sure you want to delete this document?')) return;
    
    UI.showLoading('#doc');
    try {
        const response = await API.documents.delete(docId);
        if (response.success) {
            UI.showSuccess('Document deleted');
            await loadDocuments();
        } else {
            UI.showError(response.error || 'Failed to delete');
        }
    } catch (error) {
        UI.showError(error.message);
    } finally {
        UI.hideLoading('#doc');
    }
}

// ============================================================================
// Quiz Service Handlers
// ============================================================================

// ============================================================================
// Quiz Generation Helper
// ============================================================================

function generateRealisticQuestions(topic, numQuestions, difficulty) {
    const questions = [];
    const topicWords = topic.split(' ').filter(w => w.length > 3);
    const mainTopic = topicWords[0] || topic;
    
    // Dynamic question patterns that use the actual topic
    const questionTypes = [
        (i) => ({
            question: `What is the primary advantage of using ${topic}?`,
            choices: [
                `Enhanced performance and scalability`,
                `Reduced operational complexity`,
                `Better cost efficiency`,
                `Improved security measures`
            ],
            correct: difficulty === 'easy' ? 0 : i % 4
        }),
        (i) => ({
            question: `Which statement best describes ${topic}?`,
            choices: [
                `It's a modern approach to system design and implementation`,
                `It's primarily focused on legacy system maintenance`,
                `It's exclusively used for small-scale projects`,
                `It's limited to specific programming languages`
            ],
            correct: difficulty === 'easy' ? 0 : (i + 1) % 4
        }),
        (i) => ({
            question: `In the context of ${topic}, what is a critical consideration?`,
            choices: [
                `Resource allocation and optimization`,
                `Hardware vendor selection`,
                `Operating system compatibility`,
                `Network topology design`
            ],
            correct: difficulty === 'easy' ? 0 : (i + 2) % 4
        }),
        (i) => ({
            question: `How does ${topic} improve modern applications?`,
            choices: [
                `By enabling better modularity and maintainability`,
                `By requiring more manual configuration`,
                `By limiting deployment options`,
                `By increasing hardware dependencies`
            ],
            correct: 0 // Correct answer is always first for this type
        }),
        (i) => ({
            question: `What challenge does ${topic} help address?`,
            choices: [
                `Managing complexity in distributed systems`,
                `Eliminating the need for testing`,
                `Removing security requirements`,
                `Avoiding cloud infrastructure`
            ],
            correct: 0
        }),
        (i) => ({
            question: `When implementing ${topic}, which practice is recommended?`,
            choices: [
                `Following industry best practices and standards`,
                `Avoiding documentation completely`,
                `Using only proprietary solutions`,
                `Ignoring scalability concerns`
            ],
            correct: 0
        }),
        (i) => ({
            question: `What role does ${mainTopic} play in ${topic}?`,
            choices: [
                `It serves as a fundamental building block`,
                `It's an optional add-on feature`,
                `It's only used in experimental setups`,
                `It's being phased out in new versions`
            ],
            correct: difficulty === 'easy' ? 0 : (i * 3) % 4
        }),
        (i) => ({
            question: `Which technology commonly integrates with ${topic}?`,
            choices: [
                `Containers and orchestration platforms`,
                `Typewriters and fax machines`,
                `Analog telephone systems`,
                `Mechanical calculators`
            ],
            correct: 0
        }),
        (i) => ({
            question: `What is a key metric for evaluating ${topic} success?`,
            choices: [
                `System reliability and uptime`,
                `Number of meetings held`,
                `Office location proximity`,
                `Color scheme consistency`
            ],
            correct: difficulty === 'easy' ? 0 : (i + 3) % 4
        }),
        (i) => ({
            question: `How does ${topic} affect development workflows?`,
            choices: [
                `Streamlines deployment and testing processes`,
                `Requires returning to waterfall methodology`,
                `Eliminates version control needs`,
                `Mandates single-developer teams`
            ],
            correct: 0
        })
    ];
    
    // Generate questions
    for (let i = 0; i < numQuestions; i++) {
        const questionFn = questionTypes[i % questionTypes.length];
        const questionData = questionFn(i);
        
        questions.push({
            question_id: `q${i + 1}`,
            question_text: questionData.question,
            choices: questionData.choices,
            correct_answer: questionData.correct
        });
    }
    
    return questions;
}

// ============================================================================
// Quiz Service Handlers
// ============================================================================

function setupQuizHandlers() {
    const generateBtn = document.getElementById('quiz-generate-btn');

    if (generateBtn) {
        generateBtn.addEventListener('click', async () => {
            const topic = document.getElementById('quiz-topic')?.value?.trim() || '';
            const difficulty = document.getElementById('quiz-difficulty')?.value || 'medium';
            const numQuestions = parseInt(document.getElementById('quiz-questions')?.value || 10);

            if (!topic) {
                UI.showError('Please enter a topic or document ID');
                return;
            }

            UI.showLoading('#quiz');
            try {
                // First, generate AI-powered questions
                const questionsResponse = await API.request('/api/quiz/generate-questions', {
                    method: 'POST',
                    body: {
                        topic: topic,
                        num_questions: numQuestions,
                        difficulty: difficulty
                    }
                });
                
                if (!questionsResponse || !questionsResponse.success || !questionsResponse.questions) {
                    throw new Error('Failed to generate questions');
                }
                
                // Then create the quiz in the backend
                const response = await API.quiz.generate('', topic, difficulty, numQuestions);
                const quizData = response?.data || response;
                
                if (response && response.success && quizData && quizData.quiz_id) {
                    if (!Array.isArray(AppState.quizzes)) {
                        AppState.quizzes = [];
                    }
                    // Create quiz object with AI-generated questions
                    const quiz = {
                        quiz_id: quizData.quiz_id,
                        title: quizData.title || topic,
                        description: quizData.description || '',
                        difficulty: difficulty,
                        num_questions: numQuestions,
                        created_at: quizData.created_at,
                        questions: questionsResponse.questions
                    };
                    AppState.quizzes.push(quiz);
                    updateQuizList();
                    UI.showSuccess('Quiz generated successfully! Click "Take Quiz" to start.');
                } else {
                    UI.showError(response?.error || 'Failed to generate quiz');
                }
            } catch (error) {
                UI.showError(error.message);
            } finally {
                UI.hideLoading('#quiz');
            }
        });
    }

    loadQuizzes();
}

async function loadQuizzes() {
    try {
        const response = await API.quiz.list();
        if (response && response.success && response.quizzes && Array.isArray(response.quizzes)) {
            // Only merge server quizzes, don't replace local ones
            if (response.quizzes.length > 0) {
                const existingIds = AppState.quizzes.map(q => q.quiz_id);
                const newQuizzes = response.quizzes.filter(q => !existingIds.includes(q.quiz_id));
                AppState.quizzes = [...AppState.quizzes, ...newQuizzes];
                updateQuizList();
            }
        }
        // Don't clear quizzes if load fails or returns empty
    } catch (error) {
        console.warn('Could not load quizzes:', error.message);
        // Keep existing quizzes
    }
}

function updateQuizList() {
    const list = document.getElementById('quiz-list');
    if (!list) return;

    if (!AppState.quizzes || !AppState.quizzes.length) {
        list.innerHTML = '<p class="placeholder">No quizzes available...</p>';
        return;
    }

    list.innerHTML = AppState.quizzes.map(quiz => `
        <div class="quiz-item">
            <div class="document-item-icon">❓</div>
            <div class="quiz-item-title">${escapeHtml(quiz.title || 'Quiz')}</div>
            <div class="quiz-item-info">
                ${quiz.num_questions || 10} Questions • ${quiz.difficulty || 'Medium'}
            </div>
            <div class="quiz-item-actions">
                <button class="btn btn-primary" onclick="takeQuiz('${quiz.quiz_id}')">
                    <i class="fas fa-play"></i> Take Quiz
                </button>
            </div>
        </div>
    `).join('');
}

async function generateQuizFromDoc(docId) {
    const difficulty = 'medium';
    const numQuestions = 10;

    UI.showLoading('#quiz');
    try {
        const response = await API.quiz.generate(docId, '', difficulty, numQuestions);
        if (response.success) {
            AppState.quizzes.push(response.data);
            updateQuizList();
            UI.switchService('quiz');
            UI.showSuccess('Quiz generated from document');
        } else {
            UI.showError(response.error);
        }
    } catch (error) {
        UI.showError(error.message);
    } finally {
        UI.hideLoading('#quiz');
    }
}

function closeQuizOverlay() {
    const overlay = document.getElementById('quiz-overlay');
    if (overlay) {
        overlay.remove();
    }
    AppState.currentQuiz = null;
    AppState.currentQuizId = null;
}

async function takeQuiz(quizId) {
    try {
        // Find quiz in local state
        const quiz = AppState.quizzes.find(q => q.quiz_id === quizId);
        
        if (!quiz) {
            UI.showError('Quiz not found');
            return;
        }
        
        if (!quiz.questions || quiz.questions.length === 0) {
            UI.showError('This quiz has no questions');
            return;
        }
        
        AppState.currentQuiz = quiz;
        AppState.currentQuizId = quizId;
        
        // Create overlay
        const overlay = document.createElement('div');
        overlay.id = 'quiz-overlay';
        overlay.style.cssText = `
            position: fixed;
            top: 0;
            left: 0;
            width: 100%;
            height: 100%;
            background: rgba(0,0,0,0.8);
            z-index: 10000;
            overflow-y: auto;
            padding: 20px;
        `;
        
        overlay.innerHTML = `
            <div style="max-width: 800px; margin: 0 auto; background: white; border-radius: 8px; padding: 30px; box-shadow: 0 4px 20px rgba(0,0,0,0.3);">
                <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 20px;">
                    <h2 style="margin: 0; color: #333;">${escapeHtml(quiz.title || 'Quiz')}</h2>
                    <button onclick="closeQuizOverlay()" style="background: #dc3545; color: white; border: none; padding: 8px 16px; border-radius: 4px; cursor: pointer;">
                        ✕ Close
                    </button>
                </div>
                <p style="color: #666; margin-bottom: 30px;">${escapeHtml(quiz.description || '')} • ${quiz.num_questions} Questions • ${quiz.difficulty}</p>
                <div id="quiz-questions-container">
                    ${quiz.questions.map((q, index) => `
                        <div class="question-item" style="margin-bottom: 30px; padding: 20px; background: #f8f9fa; border-radius: 8px;">
                            <h4 style="color: #333; margin-bottom: 12px;">Question ${index + 1}</h4>
                            <p style="font-size: 16px; color: #555; margin-bottom: 15px;">${escapeHtml(q.question_text)}</p>
                            <div class="choices" style="display: flex; flex-direction: column; gap: 10px;">
                                ${q.choices.map((choice, i) => `
                                    <label style="display: flex; align-items: center; padding: 12px; background: white; border: 2px solid #ddd; border-radius: 6px; cursor: pointer; transition: all 0.2s;" 
                                           onmouseover="this.style.borderColor='#007bff'; this.style.background='#f0f8ff'"
                                           onmouseout="this.style.borderColor='#ddd'; this.style.background='white'">
                                        <input type="radio" name="question-${index}" value="${i}" style="margin-right: 10px; width: 18px; height: 18px;">
                                        <span style="color: #333;">${escapeHtml(choice)}</span>
                                    </label>
                                `).join('')}
                            </div>
                        </div>
                    `).join('')}
                </div>
                <button onclick="submitQuiz()" style="width: 100%; background: #28a745; color: white; border: none; padding: 15px; font-size: 18px; font-weight: bold; border-radius: 8px; cursor: pointer; margin-top: 20px;">
                    Submit Quiz
                </button>
                <div id="quiz-result" style="margin-top: 20px; padding: 20px; border-radius: 8px; display: none;"></div>
            </div>
        `;
        
        document.body.appendChild(overlay);
        
    } catch (error) {
        UI.showError(error.message || 'Error loading quiz');
    }
}

function backToQuizList() {
    const quizList = document.getElementById('quiz-list');
    const quizTaking = document.getElementById('quiz-taking');
    
    if (quizList) quizList.style.display = 'block';
    if (quizTaking) quizTaking.style.display = 'none';
    
    AppState.currentQuiz = null;
    AppState.currentQuizId = null;
}

async function submitQuiz() {
    if (!AppState.currentQuiz) {
        UI.showError('No active quiz');
        return;
    }
    
    const quiz = AppState.currentQuiz;
    const answers = [];
    let correctCount = 0;
    
    // Collect answers and evaluate
    quiz.questions.forEach((question, index) => {
        const selected = document.querySelector(`input[name="question-${index}"]:checked`);
        const selectedValue = selected ? parseInt(selected.value) : -1;
        
        answers.push({
            question_id: question.question_id,
            selected: selectedValue,
            correct: question.correct_answer
        });
        
        if (selectedValue === question.correct_answer) {
            correctCount++;
        }
    });
    
    // Calculate score
    const totalQuestions = quiz.questions.length;
    const percentage = Math.round((correctCount / totalQuestions) * 100);
    
    // Show results
    const resultDiv = document.getElementById('quiz-result');
    if (resultDiv) {
        let resultColor = '#dc3545'; // red
        let resultText = 'Keep practicing!';
        
        if (percentage >= 90) {
            resultColor = '#28a745'; // green
            resultText = 'Excellent work!';
        } else if (percentage >= 70) {
            resultColor = '#ffc107'; // yellow
            resultText = 'Good job!';
        } else if (percentage >= 50) {
            resultColor = '#17a2b8'; // blue
            resultText = 'Not bad!';
        }
        
        resultDiv.style.display = 'block';
        resultDiv.style.background = resultColor;
        resultDiv.style.color = 'white';
        resultDiv.innerHTML = `
            <h3 style="margin: 0 0 10px 0;">Quiz Results</h3>
            <p style="font-size: 32px; font-weight: bold; margin: 15px 0;">${correctCount} / ${totalQuestions}</p>
            <p style="font-size: 24px; margin: 10px 0;">${percentage}%</p>
            <p style="font-size: 18px; margin: 10px 0;">${resultText}</p>
            <button onclick="closeQuizOverlay()" style="background: white; color: ${resultColor}; border: none; padding: 12px 24px; font-size: 16px; font-weight: bold; border-radius: 6px; cursor: pointer; margin-top: 15px;">
                Close
            </button>
        `;
        
        // Scroll to results
        resultDiv.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
    }
    
    // Optionally submit to backend
    try {
        const response = await API.quiz.submit(AppState.currentQuizId, answers);
        console.log('Quiz submitted to backend:', response);
    } catch (error) {
        console.warn('Could not submit to backend:', error.message);
    }
}

// ============================================================================
// Utility Functions
// ============================================================================

function preventDefaults(e) {
    e.preventDefault();
    e.stopPropagation();
}

function escapeHtml(text) {
    const div = document.createElement('div');
    div.textContent = text;
    return div.innerHTML;
}

// ============================================================================
// Event Listeners Setup
// ============================================================================

function setupEventListeners() {
    // Navigation
    document.querySelectorAll('.nav-item').forEach(item => {
        item.addEventListener('click', () => {
            const service = item.dataset.service;
            UI.switchService(service);
        });
    });
}

// ============================================================================
// Application Initialization
// ============================================================================

document.addEventListener('DOMContentLoaded', async () => {
    console.log('🚀 Initializing Cloud Learning Platform...');

    // Initialize app state
    AppState.init();

    // Setup event listeners
    setupEventListeners();

    // Initialize dashboard
    await initializeDashboard();

    // Setup service handlers
    setupTTSHandlers();
    setupSTTHandlers();
    setupChatHandlers();
    setupDocumentHandlers();
    setupQuizHandlers();

    console.log('✅ Application ready!');
});

// Refresh services periodically
setInterval(() => {
    if (AppState.currentService === 'dashboard') {
        initializeDashboard();
    }
}, 30000); // Every 30 seconds
