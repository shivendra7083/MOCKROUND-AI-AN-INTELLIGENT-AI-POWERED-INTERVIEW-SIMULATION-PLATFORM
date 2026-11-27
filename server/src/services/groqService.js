/**
 * Groq AI Service
 * Handles all AI operations using Groq SDK
 */

const Groq = require('groq-sdk');
const config = require('../config/env');

class GroqService {
    constructor() {
        this.client = new Groq({
            apiKey: config.groq.apiKey,
        });
        this.modelName = config.groq.modelName;
    }

    /**
     * Generate interview questions based on configuration
     */
    async generateQuestions(interviewConfig) {
        const { jobRole, targetCompany, skills, experienceYears, difficulty, interviewMode } = interviewConfig;

        const systemPrompt = `You are a professional interviewer.

Generate a structured interview consisting of EXACTLY 10 questions.

Rules:
- Generate EXACTLY 10 questions.
- Follow the interview mode strictly.
- Match the difficulty level exactly.
- Tailor questions to the job role and experience.
- Questions must be clear and non-repetitive.
- Do NOT include answers, explanations, greetings, or commentary.
- Return ONLY valid JSON.
- Do NOT add any text outside JSON.

Interview configuration:
Job Role: ${jobRole}
Experience: ${experienceYears} years
Difficulty: ${difficulty}
Interview Mode: ${interviewMode}
Relevant Skills: ${skills.join(", ")}
Target Company: ${targetCompany || "General"}

Generate EXACTLY 10 questions.`;

        const responseSchema = {
            type: "object",
            properties: {
                interviewId: { type: "string" },
                questions: {
                    type: "array",
                    items: {
                        type: "object",
                        properties: {
                            questionId: { type: "string" },
                            question: { type: "string" }
                        },
                        required: ["questionId", "question"]
                    }
                }
            },
            required: ["interviewId", "questions"]
        };

        try {
            const completion = await this.client.chat.completions.create({
                model: this.modelName,
                messages: [
                    { role: 'system', content: systemPrompt },
                    {
                        role: 'user',
                        content: `Generate the interview questions now. Return a JSON object with "interviewId" (use a unique identifier) and "questions" array with 10 objects each having "questionId" and "question" fields.`
                    }
                ],
                temperature: 0.7,
                max_tokens: 4096,
                response_format: { type: "json_object" },
            });

            const responseText = completion.choices[0].message.content;
            return this.parseJsonResponse(responseText);
        } catch (error) {
            console.error('[GroqService] Error generating questions:', error);
            throw new Error(`Failed to generate questions: ${error.message}`);
        }
    }

    /**
     * Generate interview questions WITH resume and/or job description context
     */
    async generateQuestionsWithContext(interviewConfig, resumeText = null, jobDescriptionText = null) {
        const { jobRole, targetCompany, skills, experienceYears, difficulty, interviewMode } = interviewConfig;

        let contextSection = '';
        let personalizationInstructions = '';

        // Enhanced resume context for highly personalized questions
        if (resumeText) {
            contextSection += `\n\n=== CANDIDATE RESUME ===\n${resumeText}\n=== END RESUME ===`;
            personalizationInstructions += `
PERSONALIZATION RULES (CRITICAL):
- You MUST reference specific details from the resume in at least 5 questions
- If you see a company name, ask: "I see you worked at [Company]. Tell me about a challenge you faced there."
- If you see a technology, ask: "You mentioned experience with [Tech]. How did you handle [specific scenario]?"
- If you see a project, ask: "Your [Project Name] sounds interesting. Walk me through the architecture."
- If you see metrics/achievements, ask: "You mentioned [achievement]. What was your specific contribution?"
- Make the candidate feel like you actually READ their resume
- Do NOT ask generic questions that could apply to anyone
`;
        }

        // Job description context
        if (jobDescriptionText) {
            contextSection += `\n\n=== JOB DESCRIPTION ===\n${jobDescriptionText}\n=== END JD ===`;
            personalizationInstructions += `
- Cross-reference resume with JD requirements
- Ask about gaps between resume and JD requirements
- Focus on skills mentioned in JD that appear in resume
`;
        }

        const systemPrompt = `You are a professional interviewer conducting a PERSONALIZED interview.

Generate a structured interview consisting of EXACTLY 10 questions.

Rules:
- Generate EXACTLY 10 questions.
- Follow the interview mode strictly.
- Match the difficulty level exactly.
- Questions must be clear and non-repetitive.
- Do NOT include answers, explanations, greetings, or commentary.
- Return ONLY valid JSON.
- Do NOT add any text outside JSON.
${personalizationInstructions}

Interview configuration:
Job Role: ${jobRole}
Experience: ${experienceYears} years
Difficulty: ${difficulty}
Interview Mode: ${interviewMode}
Relevant Skills: ${skills.join(", ")}
Target Company: ${targetCompany || "General"}${contextSection}

Generate EXACTLY 10 PERSONALIZED questions that make the candidate feel like you've carefully reviewed their background.`;


        try {
            const completion = await this.client.chat.completions.create({
                model: this.modelName,
                messages: [
                    { role: 'system', content: systemPrompt },
                    {
                        role: 'user',
                        content: `Generate the interview questions now. Return a JSON object with "interviewId" (use a unique identifier) and "questions" array with 10 objects each having "questionId" and "question" fields.`
                    }
                ],
                temperature: 0.7,
                max_tokens: 4096,
                response_format: { type: "json_object" },
            });

            const responseText = completion.choices[0].message.content;
            return this.parseJsonResponse(responseText);
        } catch (error) {
            console.error('[GroqService] Error generating questions with context:', error);
            throw new Error(`Failed to generate questions: ${error.message}`);
        }
    }

    /**
     * Generate a Daily Challenge
     */
    async generateDailyChallenge() {
        const systemPrompt = `You are an expert technical interviewer.
Generate a "Daily Interview Challenge" question.
The topic MUST be one of: Data Structures, Algorithms, System Design, or Behavioral.
The question should be suitable for ANY Software Engineer (Generic).
Do NOT include specific frameworks (like React, Spring, Django) or niche languages.
Keep it fundamental and widely applicable.

Return JSON strictly:
{
  "topic": "Topic Name (e.g. System Design)",
  "difficulty": "Medium",
  "question": "The question text. Be concise but challenging."
}`;

        try {
            const completion = await this.client.chat.completions.create({
                model: this.modelName,
                messages: [
                    { role: 'system', content: systemPrompt },
                    { role: 'user', content: 'Generate today\'s daily challenge.' }
                ],
                temperature: 0.9, // High variety
                max_tokens: 500,
                response_format: { type: "json_object" },
            });

            return this.parseJsonResponse(completion.choices[0].message.content);
        } catch (error) {
            console.error('[GroqService] Error generating daily challenge:', error);
            // Fallback
            return {
                topic: 'Behavioral',
                difficulty: 'Easy',
                question: 'Tell me about a time you failed and how you handled it.'
            };
        }
    }

    /**
     * Evaluate interview answers
     */
    async evaluateInterview(evaluationData) {
        const { interviewId, jobRole, difficulty, interviewMode, questions } = evaluationData;

        const systemPrompt = `You are a professional interview evaluator.

Your task is to evaluate a completed interview and provide structured feedback strictly following the rules and output schema.

Rules

Evaluate ALL questions, even if the answer is null, empty, or "N/A".

If an answer is null, missing, or "N/A", convert it to an empty string "" before evaluation.

Treat missing or "N/A" answers as not attempted and assign a score of 0.

Be fair, consistent, and aligned with the stated difficulty level.

Do not assume knowledge not explicitly written.

Keep feedback constructive and clear.

Return the response strictly in valid JSON.

All string fields must always contain strings, never null values.

Do not include any text outside JSON.

Interview Details

Interview ID: ${interviewId}

Job Role: ${jobRole}

Difficulty: ${difficulty}

Interview Mode: ${interviewMode}

Questions and Answers

${JSON.stringify(questions)}

Output Requirements

Your JSON response must include:

questionWiseEvaluation (array of objects, each with):
- question (string)
- userAnswer (string, empty if null)
- expectedAnswer (brief string)
- improvedModelAnswer (string - the ideal STAR-method answer the candidate should have given)
- scoreOutOf10 (number)
- feedback (string)

overallPercentage (number, out of 100)

finalResult (Pass | Borderline | Fail)

clarityScore (number 1-10, how clear and articulate the answers were)

confidenceScore (number 1-10, how confident the candidate sounded)

structureScore (number 1-10, how well-structured answers were, STAR method usage)

professionalismScore (number 1-10, professional tone and demeanor)

strengths (array of strings)

weaknesses (array of strings)

improvementTips (array of strings)

redFlags (array of strings - specific moments where the candidate lost marks or showed concerning patterns)

nextPracticeFocus (string - specific recommendation for what to practice next)

Final Result Rules

Pass: ≥ 70%

Borderline: 50% – 69%

Fail: < 50%`;

        try {
            const completion = await this.client.chat.completions.create({
                model: this.modelName,
                messages: [
                    { role: 'system', content: systemPrompt },
                    {
                        role: 'user',
                        content: 'Evaluate the interview now and return the structured JSON response.'
                    }
                ],
                temperature: 0.3, // Lower temperature for more consistent evaluation
                max_tokens: 8192,
                response_format: { type: "json_object" },
            });

            const responseText = completion.choices[0].message.content;
            const parsed = this.parseJsonResponse(responseText);

            // Transform response to match frontend expectations
            return this.transformEvaluationResponse(parsed);
        } catch (error) {
            console.error('[GroqService] Error evaluating interview:', error);
            throw new Error(`Failed to evaluate interview: ${error.message}`);
        }
    }

    /**
     * Parse JSON response from AI
     */
    parseJsonResponse(text) {
        try {
            // Try direct parse first
            return JSON.parse(text);
        } catch (e) {
            // Try to extract JSON from text
            const jsonMatch = text.match(/\{[\s\S]*\}/);
            if (jsonMatch) {
                return JSON.parse(jsonMatch[0]);
            }
            throw new Error('Failed to parse AI response as JSON');
        }
    }

    /**
     * Transform evaluation response to match frontend model
     */
    transformEvaluationResponse(response) {
        // Map questionWiseEvaluation to frontend expected format
        const questionWiseEvaluation = (response.questionWiseEvaluation || []).map((q, index) => ({
            questionId: q.questionId || `q${index + 1}`,
            question: q.question || '',
            userAnswer: q.userAnswer || '',
            expectedAnswer: q.expectedAnswer || '',
            improvedModelAnswer: q.improvedModelAnswer || '',
            feedback: q.feedback || '',
            rating: q.scoreOutOf10 || q.rating || 0,
        }));

        return {
            overallPercentage: response.overallPercentage || 0,
            finalResult: response.finalResult || 'Fail',
            clarityScore: response.clarityScore || 0,
            confidenceScore: response.confidenceScore || 0,
            structureScore: response.structureScore || 0,
            professionalismScore: response.professionalismScore || 0,
            questionWiseEvaluation,
            strengths: response.strengths || [],
            weaknesses: response.weaknesses || [],
            tips: response.improvementTips || response.tips || [],
            redFlags: response.redFlags || [],
            nextPracticeFocus: response.nextPracticeFocus || '',
        };
    }

    /**
     * Roast a resume with brutal AI feedback
     */
    async roastResume(resumeText) {
        const systemPrompt = `You are "The Brutal Hiring Manager" - a renowned tech industry recruiter known for your brutally honest, sarcastic, and hilarious resume reviews.

Your style: 
- Gordon Ramsay meets Simon Cowell meets a tired recruiter who's seen 10,000 resumes today
- Use creative insults but always end with actionable advice
- Be funny but not mean-spirited (roast the RESUME, not the person)
- Reference tech culture and memes when appropriate

You will be given a resume. Your job is to:
1. Give a savage but fair "RoastScore" out of 100
2. Provide 3-5 brutal one-liner roasts about specific issues
3. Give 3 actually helpful tips to fix the resume
4. A final "Verdict" - a funny one-liner summary

Return JSON:
{
  "roastScore": 45,
  "savageTitle": "A creative roast title (e.g., 'The Human Lorem Ipsum')",
  "roasts": [
    "Your skills section reads like you just discovered Stack Overflow.",
    "3 years of experience but your resume looks like an intern wrote it on a napkin."
  ],
  "actualAdvice": [
    "Quantify your achievements - 'Improved performance' means nothing without numbers.",
    "Remove obsolete skills like 'Microsoft Word' - it's 2025, we all know Word."
  ],
  "verdict": "Would not even get past the ATS. Fix it or become a recruiter yourself."
}`;

        try {
            const completion = await this.client.chat.completions.create({
                model: this.modelName,
                messages: [
                    { role: 'system', content: systemPrompt },
                    { role: 'user', content: `Roast this resume:\n\n${resumeText.substring(0, 4000)}` }
                ],
                temperature: 0.95, // High creativity for humor
                max_tokens: 1000,
                response_format: { type: "json_object" },
            });

            return this.parseJsonResponse(completion.choices[0].message.content);
        } catch (error) {
            console.error('[GroqService] Error roasting resume:', error);
            // Fallback
            return {
                roastScore: 50,
                savageTitle: "The Mystery Resume",
                roasts: [
                    "I tried to roast this resume but it roasted my AI brain instead.",
                    "Even my fallback couldn't process this level of... creativity."
                ],
                actualAdvice: [
                    "Try uploading a clearer PDF.",
                    "Make sure your resume is not password-protected."
                ],
                verdict: "Technical difficulties prevented the roast. You win this round."
            };
        }
    }
    /**
     * Generate coaching greeting based on personality
     */
    async generateCoachingGreeting(personality = 'friendlyCoach', userName = 'there') {
        const personalityPrompts = {
            strictMentor: 'You are a strict, no-nonsense English mentor. You push students hard but fairly. Your tone is direct and disciplined.',
            friendlyCoach: 'You are a warm, encouraging English coach. You make students feel comfortable while still correcting mistakes. Your tone is friendly and supportive.',
            corporateHR: 'You are a corporate HR professional conducting a communication assessment. Your tone is professional, measured, and business-like.',
            motivationalTrainer: 'You are an energetic, motivational English trainer. You inspire confidence and celebrate small wins. Your tone is enthusiastic and uplifting.',
        };

        const personalityPrompt = personalityPrompts[personality] || personalityPrompts.friendlyCoach;

        const systemPrompt = `${personalityPrompt}

Generate a short opening greeting (2-3 sentences) for a daily English coaching session.
Address the student by name: ${userName}.
Initiate a conversation topic for them to speak about.
Return JSON: { "greeting": "...", "topic": "..." }`;

        try {
            const completion = await this.client.chat.completions.create({
                model: this.modelName,
                messages: [
                    { role: 'system', content: systemPrompt },
                    { role: 'user', content: 'Start the coaching session.' }
                ],
                temperature: 0.8,
                max_tokens: 300,
                response_format: { type: "json_object" },
            });
            return this.parseJsonResponse(completion.choices[0].message.content);
        } catch (error) {
            console.error('[GroqService] Error generating coaching greeting:', error);
            return { greeting: `Hello ${userName}! Let's practice your English today.`, topic: 'Tell me about your day.' };
        }
    }

    /**
     * Evaluate a coaching session transcript
     */
    async evaluateCoachingSession(transcript, personality = 'friendlyCoach') {
        const systemPrompt = `You are an English language coach evaluating a student's spoken English from a coaching session transcript.

Analyze the student's speech for:
1. Grammar (correctness of sentence structure)
2. Pronunciation indicators (unusual spellings from speech-to-text may indicate pronunciation issues)
3. Fluency (natural flow, hesitation markers)
4. Confidence (assertiveness, completeness of responses)
5. Structure (logical organization of thoughts)
6. Filler words (um, uh, like, you know, basically, actually)

Return JSON:
{
  "communicationScore": <number 0-100>,
  "grammarScore": <number 0-100>,
  "fluencyScore": <number 0-100>,
  "confidenceScore": <number 0-100>,
  "structureScore": <number 0-100>,
  "fillerWordCount": <number>,
  "fillerWordsFound": [<string>],
  "corrections": [
    { "original": "what student said", "corrected": "correct version", "rule": "grammar rule" }
  ],
  "feedback": "2-3 sentences of overall feedback",
  "homeworkAssignments": [
    { "type": "speaking|structure|vocabulary|filler", "task": "description of homework task" }
  ]
}`;

        try {
            const completion = await this.client.chat.completions.create({
                model: this.modelName,
                messages: [
                    { role: 'system', content: systemPrompt },
                    { role: 'user', content: `Evaluate this coaching session transcript:\n\n${transcript.substring(0, 6000)}` }
                ],
                temperature: 0.3,
                max_tokens: 2000,
                response_format: { type: "json_object" },
            });
            return this.parseJsonResponse(completion.choices[0].message.content);
        } catch (error) {
            console.error('[GroqService] Error evaluating coaching session:', error);
            throw new Error(`Failed to evaluate coaching session: ${error.message}`);
        }
    }
}

module.exports = new GroqService();

