/**
 * Interview Routes
 * API routes for interview operations
 */

const express = require('express');
const router = express.Router();
const interviewController = require('../controllers/interviewController');
const fileUploadMiddleware = require('../middleware/fileUpload');
const { optionalAuth } = require('../middleware/authMiddleware');

// POST /api/ai-interview/start - Generate interview questions
router.post('/start', interviewController.startInterview);

// POST /api/ai-interview/start-with-uploads - Generate questions with optional PDF uploads
router.post('/start-with-uploads', fileUploadMiddleware, interviewController.startInterviewWithUploads);

// POST /api/ai-interview/evaluate - Evaluate interview answers
router.post('/evaluate', optionalAuth, interviewController.evaluateInterview);

// GET /api/ai-interview/daily-challenge - Get or generate daily coding challenge
router.get('/daily-challenge', interviewController.getDailyChallenge);

// POST /api/ai-interview/roast - Roast a resume with brutal AI feedback
router.post('/roast', fileUploadMiddleware, interviewController.roastResume);

module.exports = router;

