const express = require('express');
const router = express.Router();
const coachController = require('../controllers/coachController');
const { optionalAuth } = require('../middleware/authMiddleware');

router.post('/start-session', optionalAuth, coachController.startSession);
router.post('/evaluate-session', optionalAuth, coachController.evaluateSession);
router.get('/homework', optionalAuth, coachController.getHomework);
router.post('/homework/complete', optionalAuth, coachController.completeHomework);
router.get('/scores', optionalAuth, coachController.getScores);

module.exports = router;
