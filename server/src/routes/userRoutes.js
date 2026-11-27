/**
 * User Routes
 * Handles user-related API endpoints (leaderboard, stats sync)
 */

const express = require('express');
const router = express.Router();
const userController = require('../controllers/userController');
const { optionalAuth } = require('../middleware/authMiddleware');

// Public: Get global leaderboard
router.get('/leaderboard', userController.getLeaderboard);

// Protected: Sync user stats (requires auth)
router.post('/sync-stats', optionalAuth, userController.syncStats);

// Protected: Get current user's rank
router.get('/my-rank', optionalAuth, userController.getMyRank);

// Protected: Save interview history
router.post('/history', optionalAuth, userController.saveHistory);

// Protected: Get interview history
router.get('/history', optionalAuth, userController.getHistory);

module.exports = router;

