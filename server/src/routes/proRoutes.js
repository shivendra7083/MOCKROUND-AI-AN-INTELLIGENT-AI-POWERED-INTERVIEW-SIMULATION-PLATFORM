const express = require('express');
const router = express.Router();
const proController = require('../controllers/proController');
const fileUploadMiddleware = require('../middleware/fileUpload');
const { optionalAuth } = require('../middleware/authMiddleware');

// POST /api/pro/start-session
// Handles Resume Upload + JD + Duration -> Returns System Prompt
router.post('/start-session', optionalAuth, fileUploadMiddleware, proController.startSession);

module.exports = router;
