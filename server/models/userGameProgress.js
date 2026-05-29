const mongoose = require('mongoose');

const userGameProgressSchema = new mongoose.Schema({
  userId: String,
  gameType: String, // ex: 'matching_pairs'
  chapter: String,  // ex: 'animals'
  currentLevel: { type: Number, default: 1 },
  completedLevels: [Number]
});

module.exports = mongoose.model('UserGameProgress', userGameProgressSchema);
