# MockRound AI - AI Interview Practice App

An AI-powered interview practice application built with Flutter and Node.js. Practice technical interviews with AI-generated questions and get instant feedback powered by Groq AI.

## Features

- 🎯 **Role-based Questions** - AI generates questions specific to your job role
- 🎤 **Voice Interview** - Listen to questions (TTS) and answer using voice (STT)
- ⌨️ **Text Mode** - Type your answers if you prefer
- 📊 **Detailed Feedback** - Get AI-powered evaluation with scores and tips
- 🌐 **Web & Mobile** - Works on both web browsers and Android/iOS
- ⚡ **Custom Backend** - Node.js backend with Groq AI integration

## Architecture

- **Frontend**: Flutter (Web, Android, iOS)
- **Backend**: Node.js + Express + Groq AI
- **AI Model**: openai/gpt-oss-120b via Groq

## Setup

### Backend Setup

1. Navigate to backend folder:
```bash
cd mockround-backend
npm install
```

2. Configure environment:
```bash
copy .env.example .env  # Windows
# OR
cp .env.example .env    # Linux/Mac
```

3. Add your Groq API key to `.env`:
```env
GROQ_API_KEY=your-groq-api-key-here
```

Get your API key from: https://console.groq.com/keys

4. Start the backend:
```bash
npm run dev
```

Backend runs on: `http://localhost:3000`

### Frontend Setup

1. Install Flutter dependencies:
```bash
flutter pub get
```

2. Configure environment (`.env` in root):
```env
API_BASE_URL=http://localhost:3000/api
API_TIMEOUT=60
```

3. Run the app:
```bash
# For web
flutter run -d chrome

# For Android/iOS
flutter run
```

## Project Structure

```
MockRound AI/
├── lib/                 # Flutter frontend
│   ├── core/           # Shared utilities and constants
│   ├── data/           # Data layer (models, services, repos)
│   └── presentation/   # UI layer (screens, state)
├── mockround-backend/   # Node.js backend
│   ├── src/
│   │   ├── config/     # Environment config
│   │   ├── services/   # Groq AI integration
│   │   ├── controllers/# Route handlers
│   │   └── routes/     # API routes
│   └── server.js       # Entry point
└── .env                # Frontend environment
```

## Voice Features

- **Text-to-Speech**: Questions are read aloud in Indian English (configurable)
- **Speech-to-Text**: Speak your answers naturally
- **Dual Mode**: Use voice, typing, or both together

## Permissions

### Android
- `RECORD_AUDIO` - For voice input
- `INTERNET` - For API calls

## Technologies

### Frontend
- Flutter 3.10+
- Provider (state management)
- flutter_tts (text-to-speech)
- speech_to_text (voice recognition)
- flutter_dotenv (environment config)
- google_fonts (typography)

### Backend
- Node.js + Express
- Groq SDK (AI)
- Helmet (security)
- CORS

## License

MIT License - feel free to use and modify!
