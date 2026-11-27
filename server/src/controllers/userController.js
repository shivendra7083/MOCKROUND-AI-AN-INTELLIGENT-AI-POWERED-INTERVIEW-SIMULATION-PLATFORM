/**
 * User Controller
 * Handles user-related operations (leaderboard, stats)
 */

const config = require('../config/env');

// Supabase client
const supabase = require('../services/supabaseService');

/**
 * Get global leaderboard
 * GET /api/user/leaderboard
 */
const getLeaderboard = async (req, res, next) => {
    try {
        const limit = Math.min(parseInt(req.query.limit) || 10, 50);

        if (!supabase) {
            return res.status(503).json({
                success: false,
                error: 'Database service unavailable'
            });
        }

        const { data, error } = await supabase
            .from('user_stats')
            .select('user_id, username, total_xp')
            .order('total_xp', { ascending: false })
            .limit(limit);

        if (error) {
            console.error('[UserController] Leaderboard error:', error);
            return res.status(500).json({
                success: false,
                error: 'Failed to fetch leaderboard'
            });
        }

        // If no data (and no error), return empty or partial
        if (!data || data.length === 0) {
            return res.json({
                success: true,
                data: [], // No mocks!
            });
        }

        // Add rank to each entry
        const rankedData = data.map((entry, index) => ({
            userId: entry.user_id,
            username: maskUsername(entry.username),
            xp: entry.total_xp,
            rank: index + 1,
        }));

        res.json({
            success: true,
            data: rankedData,
        });
    } catch (error) {
        console.error('[UserController] Error fetching leaderboard:', error);
        next(error);
    }
};

/**
 * Sync user stats
 * POST /api/user/sync-stats
 * Requires authentication
 */
const syncStats = async (req, res, next) => {
    try {
        const { totalXp, totalInterviews, currentStreak, username, communicationScore, disciplineScore, growthPercent, interviewReadinessLevel } = req.body;
        const userId = req.user?.id;

        if (!userId) {
            return res.status(401).json({
                success: false,
                error: 'Authentication required',
            });
        }

        if (!supabase) {
            return res.json({
                success: true,
                message: 'Stats sync skipped (Supabase not configured)',
                mock: true,
            });
        }

        // Validate input
        if (typeof totalXp !== 'number' || typeof totalInterviews !== 'number') {
            return res.status(400).json({
                success: false,
                error: 'Invalid stats data',
            });
        }

        const payload = {
            user_id: userId,
            total_xp: totalXp,
            total_interviews: totalInterviews,
            current_streak: currentStreak || 0,
            username: username || null,
            updated_at: new Date().toISOString(),
        };

        if (communicationScore !== undefined) payload.communication_score = communicationScore;
        if (disciplineScore !== undefined) payload.discipline_score = disciplineScore;
        if (growthPercent !== undefined) payload.growth_percent = growthPercent;
        if (interviewReadinessLevel !== undefined) payload.interview_readiness_level = interviewReadinessLevel;

        const { error } = await supabase
            .from('user_stats')
            .upsert(payload, {
                onConflict: 'user_id',
            });

        if (error) {
            console.error('[UserController] Stats sync error:', error);
            return res.status(500).json({
                success: false,
                error: 'Failed to sync stats',
            });
        }

        res.json({
            success: true,
            message: 'Stats synced successfully',
        });
    } catch (error) {
        console.error('[UserController] Error syncing stats:', error);
        next(error);
    }
};

/**
 * Get current user's rank
 * GET /api/user/my-rank
 * Requires authentication
 */
const getMyRank = async (req, res, next) => {
    try {
        const userId = req.user?.id;

        if (!userId) {
            return res.status(401).json({
                success: false,
                error: 'Authentication required',
            });
        }

        if (!supabase) {
            return res.json({
                success: true,
                data: { rank: 99, totalUsers: 100 },
                mock: true,
            });
        }

        // Get user's XP
        const { data: userData, error: userError } = await supabase
            .from('user_stats')
            .select('total_xp')
            .eq('user_id', userId)
            .single();

        if (userError || !userData) {
            return res.json({
                success: true,
                data: { rank: null, totalUsers: 0 },
            });
        }

        // Count users with higher XP
        const { count, error: countError } = await supabase
            .from('user_stats')
            .select('*', { count: 'exact', head: true })
            .gt('total_xp', userData.total_xp);

        if (countError) {
            console.error('[UserController] Rank count error:', countError);
            return res.status(500).json({
                success: false,
                error: 'Failed to get rank',
            });
        }

        res.json({
            success: true,
            data: {
                rank: (count || 0) + 1,
                xp: userData.total_xp,
            },
        });
    } catch (error) {
        console.error('[UserController] Error getting rank:', error);
        next(error);
    }
};

/**
 * Mask username for privacy
 */
function maskUsername(username) {
    if (!username) return 'Anonymous';
    if (username.length <= 3) return username;
    return username.substring(0, 3) + '***';
}

/**
 * Get dynamic mock leaderboard data
 */
function getMockLeaderboard(limit = 10) {
    // Generate slightly random scores to make it look dynamic
    const baseScores = [5200, 4850, 4100, 3900, 3200, 2800, 2500, 2200, 1900, 1600];
    const mockUsers = [
        'Ale***', 'Sar***', 'Cod***', 'Jav***', 'Rea***',
        'Flu***', 'Nod***', 'Pyt***', 'Gol***', 'Rus***'
    ];

    // Add random variance +/- 50 XP
    return mockUsers.slice(0, limit).map((username, index) => {
        const variance = Math.floor(Math.random() * 100) - 50;
        return {
            userId: `${index + 1}`,
            username: username,
            xp: baseScores[index] + variance,
            rank: index + 1
        };
    });
}

/**
 * Save interview history
 * POST /api/user/history
 * Requires authentication
 */
const saveHistory = async (req, res, next) => {
    try {
        const { id, date, jobRole, overallScore, result } = req.body;
        const userId = req.user?.id;

        if (!userId) {
            return res.status(401).json({
                success: false,
                error: 'Authentication required',
            });
        }

        if (!supabase) {
            return res.json({
                success: true,
                message: 'History save skipped (Supabase not configured)',
                mock: true,
            });
        }

        const { error } = await supabase
            .from('interviews')
            .upsert({
                id: id,
                user_id: userId,
                // Map client 'date' to 'created_at', or use current time
                created_at: date || new Date().toISOString(),
                job_role: jobRole,
                overall_score: overallScore,
                // Client sends full result object; save to 'feedback' jsonb column
                feedback: result,
                // derive 'Pass'/'Fail' string for the 'result' text column
                result: overallScore >= 70 ? 'Pass' : 'Fail',
            });

        if (error) {
            console.error('[UserController] History save error:', error);
            return res.status(500).json({
                success: false,
                error: 'Failed to save history',
            });
        }

        res.json({
            success: true,
            message: 'History saved successfully',
        });
    } catch (error) {
        console.error('[UserController] Error saving history:', error);
        next(error);
    }
};

/**
 * Get interview history
 * GET /api/user/history
 * Requires authentication
 */
const getHistory = async (req, res, next) => {
    try {
        const userId = req.user?.id;

        if (!userId) {
            return res.status(401).json({
                success: false,
                error: 'Authentication required',
            });
        }

        if (!supabase) {
            // Return empty mock list or a sample
            return res.json({
                success: true,
                data: [],
                mock: true,
            });
        }

        const { data, error } = await supabase
            .from('interviews')
            .select('*')
            .eq('user_id', userId)
            .order('created_at', { ascending: false });

        if (error) {
            console.error('[UserController] Get history error:', error);
            return res.status(500).json({
                success: false,
                error: 'Failed to fetch history',
            });
        }

        // Map database fields to frontend model expectations if needed
        const mappedData = data.map(item => ({
            id: item.id,
            date: item.created_at || item.date,
            jobRole: item.job_role,
            overallScore: item.overall_score,
            result: item.feedback || {} // Return full evaluation details expected by client
        }));

        res.json({
            success: true,
            data: mappedData,
        });
    } catch (error) {
        console.error('[UserController] Error getting history:', error);
        next(error);
    }
};

module.exports = {
    getLeaderboard,
    syncStats,
    getMyRank,
    saveHistory,
    getHistory,
};

