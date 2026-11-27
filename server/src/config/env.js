/**
 * Environment Configuration
 * Loads and validates environment variables
 */

const config = {
    nodeEnv: process.env.NODE_ENV || 'development',
    port: parseInt(process.env.PORT, 10) || 3000,

    groq: {
        apiKey: process.env.GROQ_API_KEY,
        modelName: process.env.GROQ_MODEL_NAME || 'llama-3.3-70b-versatile',
    },

    supabase: {
        url: process.env.SUPABASE_URL,
        serviceRoleKey: process.env.SUPABASE_SERVICE_ROLE_KEY,
        anonKey: process.env.SUPABASE_ANON_KEY,
    },

    cors: {
        origin: process.env.CORS_ORIGIN || '*',
    },

    rateLimit: {
        windowMs: 15 * 60 * 1000, // 15 minutes
        max: process.env.RATE_LIMIT_MAX || 100, // Limit each IP
    },
};

// Validate required environment variables
const validateEnv = () => {
    const required = ['GROQ_API_KEY'];
    const missing = required.filter((key) => !process.env[key]);

    if (missing.length > 0) {
        throw new Error(`Missing required environment variables: ${missing.join(', ')}`);
    }

    // Warn about missing Supabase config (not required for basic operation)
    if (!process.env.SUPABASE_URL || !process.env.SUPABASE_SERVICE_ROLE_KEY) {
        console.warn('[Config] Supabase not configured. Leaderboard and user sync will use mock data.');
    }
};

// Only validate in non-test environments
if (config.nodeEnv !== 'test') {
    validateEnv();
}

module.exports = config;
