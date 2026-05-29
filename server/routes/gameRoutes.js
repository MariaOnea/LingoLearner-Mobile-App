const express = require('express');
const router = express.Router();
const gameController = require('../controllers/gameController');

router.get('/matching-pairs/:chapter', gameController.getMatchingPairsByChapter);

module.exports = router;
