require('dotenv').config();

const app = require('./src/app');
const config = require('./src/config/env');

const PORT = config.port;

app.listen(PORT, '0.0.0.0', () => {
    console.log(`🚀 MockRound Backend running on port ${PORT}`);
    console.log(`📍 Environment: ${config.nodeEnv}`);
    console.log(`🤖 Using Groq model: ${config.groq.modelName}`);
    console.log(`\n📌 Available endpoints:`);
    console.log(`   POST /api/ai-interview/start`);
    console.log(`   POST /api/ai-interview/start-with-uploads`);
    console.log(`   POST /api/ai-interview/evaluate`);
    console.log(`   POST /api/user/history`);
    console.log(`   GET  /api/user/history`);
    console.log(`   GET  /api/health`);
    console.log(`   POST /api/pro/start-session`);
});
