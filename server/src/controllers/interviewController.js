/**
 * Interview Controller
 * Handles interview-related API requests
 */

const { v4: uuidv4 } = require('uuid');
const groqService = require('../services/groqService');
const supabase = require('../services/supabaseService');

/**
 * Start a new interview - Generate questions
 * POST /api/ai-interview/start
 */
const startInterview = async (req, res, next) => {
    try {
        const { jobRole, targetCompany, skills, experienceYears, difficulty, interviewMode } = req.body || {};

        // Validate required fields
        if (!jobRole || !skills || experienceYears === undefined || !difficulty || !interviewMode) {
            return res.status(400).json({
                error: 'Missing required fields',
                required: ['jobRole', 'skills', 'experienceYears', 'difficulty', 'interviewMode'],
                received: req.body
            });
        }

        console.log(`[InterviewController] Starting interview for ${jobRole} - ${difficulty}`);

        // Generate questions using Groq
        const result = await groqService.generateQuestions({
            jobRole,
            targetCompany,
            skills: Array.isArray(skills) ? skills : [skills],
            experienceYears: parseInt(experienceYears, 10) || 0,
            difficulty,
            interviewMode,
        });

        // Ensure we have an interviewId
        if (!result.interviewId) {
            result.interviewId = uuidv4();
        }

        // Ensure each question has a questionId
        if (result.questions) {
            result.questions = result.questions.map((q, index) => ({
                questionId: q.questionId || `q${index + 1}`,
                question: q.question,
            }));
        }

        console.log(`[InterviewController] Generated ${result.questions?.length || 0} questions`);

        res.json(result);
    } catch (error) {
        console.error('[InterviewController] Error starting interview:', error);
        next(error);
    }
};

/**
 * Start interview with optional resume and JD uploads
 * POST /api/ai-interview/start-with-uploads
 */
const startInterviewWithUploads = async (req, res, next) => {
    const pdfService = require('../services/pdfService');
    const fs = require('fs').promises;

    let resumeFile = null;
    let jdFile = null;

    try {
        const { jobRole, targetCompany, skills, experienceYears, difficulty, interviewMode } = req.body || {};

        // Validate required fields
        if (!jobRole || !skills || experienceYears === undefined || !difficulty || !interviewMode) {
            return res.status(400).json({
                error: 'missing_input',
                message: 'Missing required fields',
                required: ['jobRole', 'skills', 'experienceYears', 'difficulty', 'interviewMode'],
            });
        }

        console.log(`[InterviewController] Starting interview with uploads for ${jobRole} - ${difficulty}`);

        let resumeText = null;
        let jobDescriptionText = null;

        // Extract text from resume if provided
        if (req.files && req.files.resume && req.files.resume[0]) {
            resumeFile = req.files.resume[0];
            console.log(`[InterviewController] Processing resume: ${resumeFile.originalname}`);

            try {
                const buffer = await fs.readFile(resumeFile.path);
                const fullText = await pdfService.extractText(buffer);
                resumeText = pdfService.trimText(fullText, 'resume');
                console.log(`[InterviewController] Extracted ${resumeText.length} chars from resume`);
            } catch (error) {
                // Cleanup and return error
                await pdfService.cleanup(resumeFile.path);
                return res.status(400).json({
                    error: 'bad_pdf',
                    message: 'Unable to extract text from uploaded resume',
                });
            }
        }

        // Extract text from job description if provided
        if (req.files && req.files.jobDescription && req.files.jobDescription[0]) {
            jdFile = req.files.jobDescription[0];
            console.log(`[InterviewController] Processing job description: ${jdFile.originalname}`);

            try {
                const buffer = await fs.readFile(jdFile.path);
                const fullText = await pdfService.extractText(buffer);
                jobDescriptionText = pdfService.trimText(fullText, 'jd');
                console.log(`[InterviewController] Extracted ${jobDescriptionText.length} chars from JD`);
            } catch (error) {
                // Cleanup both files and return error
                if (resumeFile) await pdfService.cleanup(resumeFile.path);
                await pdfService.cleanup(jdFile.path);
                return res.status(400).json({
                    error: 'bad_pdf',
                    message: 'Unable to extract text from uploaded job description',
                });
            }
        }

        // Generate questions using Groq with context
        const result = await groqService.generateQuestionsWithContext(
            {
                jobRole,
                targetCompany,
                skills: Array.isArray(skills) ? skills : JSON.parse(skills || '[]'),
                experienceYears: parseInt(experienceYears, 10) || 0,
                difficulty,
                interviewMode,
            },
            resumeText,
            jobDescriptionText
        );

        // Ensure we have an interviewId
        if (!result.interviewId) {
            result.interviewId = uuidv4();
        }

        // Ensure each question has a questionId
        if (result.questions) {
            result.questions = result.questions.map((q, index) => ({
                questionId: q.questionId || `q${index + 1}`,
                question: q.question,
            }));
        }

        console.log(`[InterviewController] Generated ${result.questions?.length || 0} questions with context`);

        // Cleanup uploaded files
        if (resumeFile) await pdfService.cleanup(resumeFile.path);
        if (jdFile) await pdfService.cleanup(jdFile.path);

        res.json(result);
    } catch (error) {
        console.error('[InterviewController] Error starting interview with uploads:', error);

        // Cleanup files in case of error
        try {
            if (resumeFile) await pdfService.cleanup(resumeFile.path);
            if (jdFile) await pdfService.cleanup(jdFile.path);
        } catch (cleanupError) {
            console.error('[InterviewController] Cleanup error:', cleanupError);
        }

        // Check if LLM failed to return valid JSON
        if (error.message.includes('parse') || error.message.includes('JSON')) {
            return res.status(500).json({
                error: 'llm_failed',
                message: 'LLM did not return valid JSON; try again',
            });
        }

        next(error);
    }
};

/**
 * Evaluate interview answers
 * POST /api/ai-interview/evaluate
 */
const evaluateInterview = async (req, res, next) => {
    try {
        const { interviewId, jobRole, difficulty, interviewMode, questions } = req.body;

        // Validate required fields
        if (!interviewId || !jobRole || !difficulty || !interviewMode || !questions) {
            return res.status(400).json({
                error: 'Missing required fields',
                required: ['interviewId', 'jobRole', 'difficulty', 'interviewMode', 'questions'],
            });
        }

        console.log(`[InterviewController] Evaluating interview ${interviewId}`);

        // Evaluate using Groq
        const result = await groqService.evaluateInterview({
            interviewId,
            jobRole,
            difficulty,
            interviewMode,
            questions,
        });

        console.log(`[InterviewController] Evaluation complete - Score: ${result.overallPercentage}%`);

        // Save to Supabase if user is authenticated and Supabase is configured
        const userId = req.user?.id;
        if (userId && supabase) {
            try {
                // 1. Save interview record
                const { error: interviewError } = await supabase
                    .from('interviews')
                    .insert({
                        user_id: userId,
                        job_role: jobRole,
                        difficulty: difficulty,
                        interview_mode: interviewMode,
                        overall_score: result.overallPercentage,
                        result: result.overallPercentage >= 70 ? 'Pass' : 'Fail',
                        feedback: result, // Save full feedback JSON
                        created_at: new Date().toISOString()
                    });

                if (interviewError) {
                    console.error('[InterviewController] Failed to save interview:', interviewError);
                } else {
                    console.log('[InterviewController] Interview saved to database');

                    // 2. Update User Stats (XP and Interview Count)
                    // Calculate XP: Base 50 + (Score * Difficulty Multiplier)
                    // Easy: 1x, Medium: 1.5x, Hard: 2x
                    let multiplier = 1;
                    if (difficulty.toLowerCase() === 'medium') multiplier = 1.5;
                    if (difficulty.toLowerCase() === 'hard') multiplier = 2.0;

                    const earnedXp = Math.round(50 + (result.overallPercentage * multiplier));

                    // Fetch current stats first to handle atomic increment manually if needed, 
                    // or just use UPSERT with RPC if we had one. Simple UPSERT approach:
                    const { data: currentStats } = await supabase
                        .from('user_stats')
                        .select('total_xp, total_interviews')
                        .eq('user_id', userId)
                        .single();

                    const newTotalXp = (currentStats?.total_xp || 0) + earnedXp;
                    const newTotalInterviews = (currentStats?.total_interviews || 0) + 1;

                    const { error: statsError } = await supabase
                        .from('user_stats')
                        .upsert({
                            user_id: userId,
                            total_xp: newTotalXp,
                            total_interviews: newTotalInterviews,
                            updated_at: new Date().toISOString()
                        }, { onConflict: 'user_id' });

                    if (statsError) {
                        console.error('[InterviewController] Failed to update stats:', statsError);
                    } else {
                        console.log(`[InterviewController] User stats updated: +${earnedXp} XP`);
                        // Add earned XP to response so client can show it
                        result.earnedXp = earnedXp;
                    }
                }
            } catch (dbError) {
                console.error('[InterviewController] Database operation failed:', dbError);
            }
        }

        res.json(result);
    } catch (error) {
        console.error('[InterviewController] Error evaluating interview:', error);
        next(error);
    }
};


/**
 * Get Daily Challenge
 * GET /api/ai-interview/daily-challenge
 */
// In-memory cache for daily challenge (fallback if DB fails)
let dailyChallengeCache = null;
let dailyChallengeCacheDate = null;

const getDailyChallenge = async (req, res, next) => {
    try {
        const today = new Date().toISOString().split('T')[0];

        // Check in-memory cache first
        if (dailyChallengeCache && dailyChallengeCacheDate === today) {
            console.log('[InterviewController] Returning cached daily challenge');
            return res.json({ success: true, data: dailyChallengeCache });
        }

        // If Supabase not configured, generate and cache
        if (!supabase) {
            console.log('[InterviewController] Supabase not configured, generating challenge...');
            const challenge = await groqService.generateDailyChallenge();
            dailyChallengeCache = { ...challenge, date: today };
            dailyChallengeCacheDate = today;
            return res.json({ success: true, data: dailyChallengeCache });
        }

        // 1. Check DB for today's challenge
        const { data: existing, error } = await supabase
            .from('daily_challenges')
            .select('*')
            .eq('date', today)
            .single();

        if (existing && !error) {
            // Cache it and return
            dailyChallengeCache = existing;
            dailyChallengeCacheDate = today;
            return res.json({ success: true, data: existing });
        }

        // 2. Generate New Challenge via AI
        console.log('[InterviewController] Generating new Daily Challenge...');
        const challenge = await groqService.generateDailyChallenge();

        // 3. Try to save to DB
        const { data: newChallenge, error: insertError } = await supabase
            .from('daily_challenges')
            .insert({
                date: today,
                topic: challenge.topic,
                question: challenge.question,
                difficulty: challenge.difficulty
            })
            .select()
            .single();

        // Cache the result (DB or generated)
        const result = newChallenge || { ...challenge, date: today };
        dailyChallengeCache = result;
        dailyChallengeCacheDate = today;

        if (insertError) {
            console.warn('[InterviewController] Failed to save daily challenge:', insertError.message);
        }

        res.json({ success: true, data: result });

    } catch (error) {
        console.error('[InterviewController] Error getting daily challenge:', error);
        next(error);
    }
};

/**
 * Roast a resume with brutal AI feedback
 * POST /api/ai-interview/roast
 */
const roastResume = async (req, res, next) => {
    const pdfService = require('../services/pdfService');
    const fs = require('fs').promises;

    let resumeFile = null;

    try {
        // Check if resume file was uploaded
        if (!req.files || !req.files.resume || !req.files.resume[0]) {
            return res.status(400).json({
                success: false,
                error: 'missing_resume',
                message: 'Resume file is required for roasting! Upload your resume to get roasted.'
            });
        }

        resumeFile = req.files.resume[0];
        console.log(`[InterviewController] Roasting resume: ${resumeFile.originalname}`);

        // Extract text from resume
        const buffer = await fs.readFile(resumeFile.path);
        const resumeText = await pdfService.extractText(buffer);

        if (!resumeText || resumeText.length < 100) {
            return res.status(400).json({
                success: false,
                error: 'invalid_resume',
                message: 'Could not extract enough text from resume. Please upload a valid PDF.'
            });
        }

        // Generate roast using Groq
        const roast = await groqService.roastResume(resumeText);

        // Cleanup uploaded file
        try {
            await fs.unlink(resumeFile.path);
        } catch (e) {
            console.warn('[InterviewController] Failed to cleanup resume file:', e);
        }

        res.json({
            success: true,
            data: roast
        });

    } catch (error) {
        // Cleanup on error
        if (resumeFile) {
            try {
                await require('fs').promises.unlink(resumeFile.path);
            } catch (e) { /* ignore */ }
        }
        console.error('[InterviewController] Error roasting resume:', error);
        next(error);
    }
};

module.exports = {
    startInterview,
    startInterviewWithUploads,
    evaluateInterview,
    getDailyChallenge,
    roastResume,
};
