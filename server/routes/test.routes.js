const express = require("express");
const router = express.Router();
const axios = require("axios");

// Simulat: înlocuiește cu interogare reală din Mongo
async function getUserPerformanceStats(userId, category) {
  return {
    avg_easy: 0.75,
    avg_medium: 0.6,
    avg_hard: 0.5,
    time_avg: 18.5,
    accuracy: 0.62
  };
}

function generateQuestions(difficulty, count) {
  return Array.from({ length: count }, (_, i) => ({
    activityId: `act_${difficulty}_${i + 1}`,
    difficulty,
  }));
}

router.get("/generate-test/:userId/:category", async (req, res) => {
  const { userId, category } = req.params;

  const stats = await getUserPerformanceStats(userId, category);
  const response = await axios.post("http://localhost:5001/predict-test-type", stats);
  const testType = response.data.recommendedTestType;

  let questions = [];
  if (testType === 0) {
    questions = generateQuestions("easy", 4);
  } else if (testType === 1) {
    questions = [...generateQuestions("easy", 2), ...generateQuestions("medium", 2)];
  } else if (testType === 2) {
    questions = generateQuestions("medium", 3);
  } else {
    questions = generateQuestions("hard", 3);
  }

  res.json({
    userId,
    category,
    testType,
    questions
  });
});

module.exports = router;
