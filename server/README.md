# MockRound Backend

Node.js/Express backend server for MockRound AI Interview Application. Uses Groq AI for intelligent question generation and answer evaluation.

## Tech Stack

- **Runtime**: Node.js 18+
- **Framework**: Express.js
- **AI Provider**: Groq (openai/gpt-oss-120b)
- **Security**: Helmet, CORS

## Quick Start

### 1. Install Dependencies

```bash
npm install
```

### 2. Configure Environment

Copy `.env.example` to `.env` and fill in your credentials:

```bash
copy .env.example .env  # Windows
# OR
cp .env.example .env    # Linux/Mac
```

Edit `.env`:

```env
PORT=3000
NODE_ENV=development
GROQ_API_KEY=your-groq-api-key-here
GROQ_MODEL_NAME=openai/gpt-oss-120b
CORS_ORIGIN=*
```

> [!IMPORTANT]
> Get your Groq API key from: https://console.groq.com/keys

### 3. Run the Server

**Development:**

```bash
npm run dev
```

**Production:**

```bash
npm start
```

## API Endpoints

### Health Check

```
GET /api/health
```

### Start Interview

```
POST /api/ai-interview/start
```

**Request Body:**

```json
{
  "jobRole": "Frontend Developer",
  "targetCompany": "Google",
  "skills": ["React", "JavaScript", "CSS"],
  "experienceYears": 3,
  "difficulty": "medium",
  "interviewMode": "technical"
}
```

### Evaluate Interview

```
POST /api/ai-interview/evaluate
```

**Request Body:**

```json
{
  "interviewId": "uuid-here",
  "jobRole": "Frontend Developer",
  "difficulty": "medium",
  "interviewMode": "technical",
  "questions": [
    {
      "questionId": "q1",
      "question": "What is React?",
      "userAnswer": "React is a JavaScript library..."
    }
  ]
}
```

## Project Structure

```
mockround-backend/
├── src/
│   ├── config/env.js           # Environment configuration
│   ├── services/groqService.js # Groq AI integration  
│   ├── controllers/            # Route handlers
│   ├── routes/                 # API routes
│   └── app.js                  # Express app
├── server.js                   # Entry point
├── .env                        # Environment variables (private)
└── .env.example                # Environment template
```

## Deployment

### Railway / Render / Heroku

1. Set environment variables in platform dashboard
2. Deploy from GitHub repository
3. Ensure `NODE_ENV=production`
4. Set appropriate `CORS_ORIGIN`

### Environment Variables for Production

```env
PORT=3000
NODE_ENV=production
GROQ_API_KEY=your-actual-groq-key
GROQ_MODEL_NAME=openai/gpt-oss-120b
CORS_ORIGIN=https://your-frontend-domain.com
```

## License

MIT
