const groqService = require('../services/groqService');
const supabase = require('../services/supabaseService');

const startSession = async (req, res, next) => {
    try {
        const { personality, userName } = req.body;
        const greetingData = await groqService.generateCoachingGreeting(personality, userName || 'there');
        res.json({ success: true, data: greetingData });
    } catch (error) {
        console.error('[CoachController] Error starting session:', error);
        next(error);
    }
};

const evaluateSession = async (req, res, next) => {
    try {
        const { transcript, personality, durationSeconds } = req.body;
        const userId = req.user?.id;

        if (!transcript) {
            return res.status(400).json({ success: false, error: 'Transcript is required' });
        }

        const evaluation = await groqService.evaluateCoachingSession(transcript, personality);

        let sessionId = null;

        if (supabase && userId) {
            // Save to coaching_sessions
            const { data: sessionData, error: sessionError } = await supabase
                .from('coaching_sessions')
                .insert({
                    user_id: userId,
                    date: new Date().toISOString(),
                    duration_seconds: durationSeconds || 0,
                    communication_score: evaluation.communicationScore || 0,
                    discipline_score: evaluation.disciplineScore || 0,
                    growth_percent: evaluation.growthPercent || 0,
                    transcript: transcript,
                    feedback_json: evaluation,
                    personality: personality
                })
                .select('id')
                .single();

            if (sessionError) {
                console.error('[CoachController] Error saving session to DB:', sessionError);
            } else if (sessionData) {
                sessionId = sessionData.id;

                // Save homework if any
                if (evaluation.homeworkAssignments && evaluation.homeworkAssignments.length > 0) {
                    const homeworkInserts = evaluation.homeworkAssignments.map(hw => ({
                        user_id: userId,
                        session_id: sessionId,
                        task_type: hw.type,
                        task_description: hw.task,
                        status: 'pending',
                        assigned_at: new Date().toISOString()
                    }));
                    await supabase.from('homework').insert(homeworkInserts);
                }
            }
        }

        res.json({ success: true, data: { sessionId, ...evaluation } });
    } catch (error) {
        console.error('[CoachController] Error evaluating session:', error);
        next(error);
    }
};

const getHomework = async (req, res, next) => {
    try {
        const userId = req.user?.id;

        if (!userId) return res.status(401).json({ success: false, error: 'Authentication required' });

        if (!supabase) return res.json({ success: true, data: [] });

        const { data, error } = await supabase
            .from('homework')
            .select('*')
            .eq('user_id', userId)
            .order('assigned_at', { ascending: false });

        if (error) {
            console.error('[CoachController] Error getting homework:', error);
            return res.status(500).json({ success: false, error: 'Failed to get homework' });
        }

        res.json({ success: true, data });
    } catch (error) {
        next(error);
    }
};

const completeHomework = async (req, res, next) => {
    try {
        const userId = req.user?.id;
        const { homeworkId } = req.body;

        if (!userId) return res.status(401).json({ success: false, error: 'Authentication required' });

        if (!supabase) return res.json({ success: true });

        const { error } = await supabase
            .from('homework')
            .update({ status: 'completed', completed_at: new Date().toISOString() })
            .eq('id', homeworkId)
            .eq('user_id', userId);

        if (error) {
            console.error('[CoachController] Error completing homework:', error);
            return res.status(500).json({ success: false, error: 'Failed to complete homework' });
        }

        // Updating discipline score in user_stats
        // We do it simply: +10 discipline points for each completed homework.
        const { data: statsData } = await supabase.from('user_stats').select('discipline_score').eq('user_id', userId).single();
        if (statsData) {
            await supabase.from('user_stats').update({ discipline_score: (statsData.discipline_score || 0) + 10 }).eq('user_id', userId);
        }

        res.json({ success: true });
    } catch (error) {
        next(error);
    }
};

const getScores = async (req, res, next) => {
    try {
        const userId = req.user?.id;
        if (!userId) return res.status(401).json({ success: false, error: 'Authentication required' });

        if (!supabase) return res.json({ success: true, data: {} });

        const { data, error } = await supabase
            .from('user_stats')
            .select('communication_score, discipline_score, growth_percent, interview_readiness_level')
            .eq('user_id', userId)
            .single();

        if (error) {
            return res.json({ success: true, data: {} });
        }
        res.json({ success: true, data });
    } catch (error) {
        next(error);
    }
};

module.exports = {
    startSession,
    evaluateSession,
    getHomework,
    completeHomework,
    getScores
};
