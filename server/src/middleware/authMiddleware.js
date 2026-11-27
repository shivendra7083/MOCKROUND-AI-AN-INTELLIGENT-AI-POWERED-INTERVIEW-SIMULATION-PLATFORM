/**
 * Authentication Middleware
 * Verifies Supabase JWT tokens for protected routes
 */

const config = require('../config/env');

// Supabase client
const supabase = require('../services/supabaseService');

/**
 * Required authentication middleware
 * Blocks request if no valid token
 */
const requireAuth = async (req, res, next) => {
    try {
        const authHeader = req.headers.authorization;

        if (!authHeader || !authHeader.startsWith('Bearer ')) {
            return res.status(401).json({
                success: false,
                error: 'No authorization token provided',
            });
        }

        const token = authHeader.split(' ')[1];

        if (!supabase) {
            // If Supabase not configured, reject protected routes
            return res.status(503).json({
                success: false,
                error: 'Authentication service unavailable',
            });
        }

        // Verify token with Supabase
        const { data: { user }, error } = await supabase.auth.getUser(token);

        if (error || !user) {
            return res.status(401).json({
                success: false,
                error: 'Invalid or expired token',
            });
        }

        // Attach user to request
        req.user = {
            id: user.id,
            email: user.email,
        };

        next();
    } catch (error) {
        console.error('[AuthMiddleware] Error:', error);
        return res.status(500).json({
            success: false,
            error: 'Authentication error',
        });
    }
};

/**
 * Optional authentication middleware
 * Attaches user if token provided, but allows anonymous access
 */
const optionalAuth = async (req, res, next) => {
    try {
        const authHeader = req.headers.authorization;

        if (!authHeader || !authHeader.startsWith('Bearer ')) {
            // No token - proceed without user
            req.user = null;
            return next();
        }

        const token = authHeader.split(' ')[1];

        if (!supabase) {
            // Supabase not configured - proceed without user
            req.user = null;
            return next();
        }

        // Verify token with Supabase
        const { data: { user }, error } = await supabase.auth.getUser(token);

        if (error || !user) {
            // Invalid token - proceed without user (don't block)
            req.user = null;
            return next();
        }

        // Attach user to request
        req.user = {
            id: user.id,
            email: user.email,
        };

        next();
    } catch (error) {
        // On error, proceed without user
        req.user = null;
        next();
    }
};

module.exports = {
    requireAuth,
    optionalAuth,
};
