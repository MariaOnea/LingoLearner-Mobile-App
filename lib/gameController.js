const Game = require('../models/Game');

// GET all matching pairs for a chapter
exports.getMatchingPairsByChapter = async (req, res) => {
  const { chapter } = req.params;

  try {
    const game = await Game.findOne({ type: 'matching_pairs', chapter });
    if (!game) {
      return res.status(404).json({ message: 'Jocul nu a fost găsit' });
    }

    res.json(game.pairs);
  } catch (error) {
    console.error('Eroare la obținerea perechilor:', error);
    res.status(500).json({ message: 'Eroare server' });
  }
};
