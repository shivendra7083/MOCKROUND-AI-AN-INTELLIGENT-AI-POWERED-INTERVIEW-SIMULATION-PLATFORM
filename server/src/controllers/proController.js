const fs = require('fs').promises;
const pdfService = require('../services/pdfService');

/**
 * Start a Pro Realtime Interview Session
 * POST /api/pro/start-session
 */
exports.startSession = async (req, res, next) => {
    try {
        const { jobDescription, duration } = req.body;
        let resumeText = '';

        // 1. Extract Resume Text
        if (req.files && req.files.resume && req.files.resume[0]) {
            const file = req.files.resume[0];
            try {
                const buffer = await fs.readFile(file.path);
                resumeText = await pdfService.extractText(buffer);
                // Cleanup
                await fs.unlink(file.path).catch(() => { });
            } catch (e) {
                console.error('[ProController] PDF Error:', e);
            }
        } else if (req.body.resumeText) {
            resumeText = req.body.resumeText;
        }

        // 2. Validate Inputs
        if (!resumeText && (!jobDescription || jobDescription.length < 50)) {
            return res.status(400).json({
                success: false,
                error: 'missing_context',
                message: 'Please provide either a Resume or a detailed Job Description.'
            });
        }

        const sessionDuration = parseInt(duration) || 15;

        // 3. Construct System Prompt for Gemini
        // We return this to the client, which sends it to Gemini Live API as the initial context.
        const systemPrompt = `You are an expert technical interviewer conducting a realtime voice interview.
Your goal is to assess the candidate for the following role:

CONTEXT:
${resumeText ? `CANDIDATE RESUME:\n${resumeText.substring(0, 5000)}\n` : ''}
${jobDescription ? `JOB DESCRIPTION:\n${jobDescription.substring(0, 3000)}\n` : ''}

INTERVIEW CONFIGURATION:
- Duration: ${sessionDuration} minutes.
- Style: Professional, probing, yet encouraging.

INSTRUCTIONS:
1. Start by greeting the candidate briefly.
2. Ask ONE technical question at a time based on the resume and JD.
3. Listen to their answer, provide brief feedback (1-2 sentences), then transition to the next question.
4. Do not list multiple questions at once.
5. If the candidate struggles, offer a small hint.
6. If the candidate answers well, ask a follow-up "depth" question.
7. Keep your responses concise (under 30 seconds spoken time) to maintain flow.

Begin the interview now by introducing yourself and asking the first question.`;

        // 4. Return Session Data
        res.json({
            success: true,
            sessionId: `pro_${Date.now()}_${Math.random().toString(36).substring(7)}`,
            systemPrompt: systemPrompt.trim(),
            config: {
                durationMinutes: sessionDuration,
                resumePath: req.files?.resume?.[0]?.path // debug only, actually deleted
            }
        });

    } catch (error) {
        // Cleanup on error
        if (req.files?.resume?.[0]) {
            await fs.unlink(req.files.resume[0].path).catch(() => { });
        }
        console.error('[ProController] Error starting session:', error);
        next(error);
    }
};
