const mongoose = require('mongoose');

const gameSchema = new mongoose.Schema({
  type: { type: String, required: true }, // ex: "matching_pairs"
  language: { type: String, default: "en" },
  chapter: { type: String, required: true },
  level: { type: Number, required: true },
  pairs: [
    {
      en: { type: String, required: true },
      ro: { type: String, required: true }
    }
  ]
});

module.exports = mongoose.model('Game', gameSchema);
