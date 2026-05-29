const express = require('express');
const mongoose = require('mongoose');
const cors = require('cors');
const bcrypt = require('bcrypt');
const bodyParser = require('body-parser');
const axios = require('axios');



const app = express();
app.use(cors());
app.use(bodyParser.json());

mongoose.connect('mongodb://localhost:27017/language-app')
  .then(() => console.log('[✅] Connected to MongoDB'))
  .catch(err => console.error('[❌] MongoDB connection error:', err.message));

// SCHEMAS
const userSchema = new mongoose.Schema({
  email: String,
  password: String,
});

const lessonSchema = new mongoose.Schema({
  _id: String,
  category: String,
  title: String,
  vocabulary: Array,
  activities: Array,
});

const userPerformanceSchema = new mongoose.Schema({
  userId: String,
  lessonId: String,
  activityId: String,
  difficulty: String,
  score: Number,
  timeSpent: Number,
  completedAt: Date,
  context: String, // "lesson" sau "test"
});

const User = mongoose.model('User', userSchema);
const Lesson = mongoose.model('Lesson', lessonSchema);
const UserPerformance = mongoose.model('UserPerformance', userPerformanceSchema);
const UserStats = require('./models/userStats');
const UserGameProgress = require('./models/userGameProgress');
const Game = require('./models/Game'); // modelul de jocuri



// AI Recommendation Service (nou model)
async function getRecommendedTestType(stats) {
  try {
    const response = await axios.post("http://localhost:5001/predict-test-type", stats);
    return response.data.recommendedTestType;
  } catch (err) {
    console.error('[❌] AI service failed:', err.message);
    return 1; // fallback
  }
}

// ========================== ROUTES ==========================

app.post('/game-progress/complete-level', async (req, res) => {
  const { userId, gameType, chapter, level } = req.body;

  try {
    let progress = await UserGameProgress.findOne({ userId, gameType, chapter });

    if (!progress) {
      progress = new UserGameProgress({
        userId,
        gameType,
        chapter,
        currentLevel: level + 1,
        completedLevels: [level]
      });
    } else {
      if (!progress.completedLevels.includes(level)) {
        progress.completedLevels.push(level);
      }
      progress.currentLevel = Math.max(progress.currentLevel, level + 1);
    }

    await progress.save();
    res.json(progress);
  } catch (err) {
    console.error('❌ Eroare la salvare progres:', err.message);
    res.status(500).json({ message: 'Eroare server la salvare progres joc' });
  }
});

app.get('/games/matching-pairs/:chapter', async (req, res) => {
  const { chapter } = req.params; // rămâne pentru progres
  const { userId } = req.query;

  if (!userId) {
    return res.status(400).json({ message: 'Missing userId in query' });
  }

  try {
    const progress = await UserGameProgress.findOne({ userId, gameType: 'matching_pairs', chapter });
    const currentLevel = progress?.currentLevel || 1;

    console.log(`[📥] Request joc pentru user=${userId}, level=${currentLevel}`);

    // 🔁 FĂRĂ filtrare după chapter
    const game = await Game.findOne({
      type: 'matching-pairs',
      level: currentLevel,
      language: 'en',
    });

    if (!game) {
      console.warn(`[⚠️] Nu s-a găsit jocul pentru level=${currentLevel}, language="en"`);

      const allLevels = await Game.find({
        type: 'matching-pairs',
        language: 'en',
      }).select('level title');

      console.log(`[ℹ️] Niveluri existente în DB pentru matching-pairs:`);
      allLevels.forEach(g => {
        console.log(`  • Level ${g.level}: ${g.title}`);
      });

      return res.status(404).json({
        message: `Nu există nivelul ${currentLevel}`,
        availableLevels: allLevels.map(g => g.level),
      });
    }

    console.log(`[✅] Găsit joc: ${game.title}`);
    res.json(game.pairs);
  } catch (err) {
    console.error('❌ Eroare la /games/matching-pairs:', err.message);
    res.status(500).json({ message: 'Eroare server la matching-pairs' });
  }
});






app.get('/userstats/:userId', async (req, res) => {
  const { userId } = req.params;
  try {
    const stats = await UserStats.findOne({ userId });
    if (!stats) return res.status(404).json({ message: 'UserStats not found' });
    res.json(stats);
  } catch (err) {
    res.status(500).json({ message: 'Eroare la fetch userstats' });
  }
});
app.post('/userstats/add-xp/:userId', async (req, res) => {
  const { userId } = req.params;
  const { gameType, lessonId, category, context } = req.body;

  const xpPerGame = {
    matching_pairs: 20,
    lesson: 30,
    test: 40,
  };

  const gainedXp = xpPerGame[gameType];
  if (!gainedXp) {
    return res.status(400).json({ message: 'Tip de joc necunoscut' });
  }

  try {
    const userStats = await UserStats.findOne({ userId });
    if (!userStats) {
      return res.status(404).json({ message: 'UserStats not found' });
    }

    // Only keep the test XP check (since lessons are checked by frontend)
    if (context === 'test') {
      const performances = await UserPerformance.find({ 
        userId, 
        lessonId: category,
        context: 'test'
      });
      const maxScore = Math.max(...performances.map(p => p.score || 0));
      if (maxScore >= 0.7) {
        return res.status(409).json({ message: 'XP deja acordat pentru test' });
      }
    }

    // === STREAK LOGIC ===
    const today = new Date().toISOString().split('T')[0];
    const last = userStats.lastActiveDate;
    const yesterday = new Date();
    yesterday.setDate(yesterday.getDate() - 1);
    const yestStr = yesterday.toISOString().split('T')[0];

    if (last !== today) {
      if (last === yestStr) {
        userStats.currentStreak += 1;
      } else {
        userStats.currentStreak = 1;
      }
      userStats.lastActiveDate = today;
      if (userStats.currentStreak > userStats.longestStreak) {
        userStats.longestStreak = userStats.currentStreak;
      }
    }

    // === XP & LEVEL ===
    userStats.xp += gainedXp;
    while (userStats.xp >= 100) {
      userStats.xp -= 100;
      userStats.level += 1;
    }

    await userStats.save();

    res.json({
      message: `Ai primit ${gainedXp} XP!`,
      xp: userStats.xp,
      level: userStats.level,
      currentStreak: userStats.currentStreak,
      longestStreak: userStats.longestStreak,
    });
  } catch (error) {
    console.error('Eroare la adăugarea XP:', error);
    res.status(500).json({ message: 'Eroare server la XP' });
  }
});





app.patch('/userstats/xp/:userId', async (req, res) => {
  const { userId } = req.params;
  const { xpDelta } = req.body;
  try {
    const stats = await UserStats.findOne({ userId });
    if (!stats) return res.status(404).json({ message: 'UserStats not found' });

    stats.xp += xpDelta;
    stats.level = Math.floor(stats.xp / 100) + 1;
    await stats.save();

    res.json({ xp: stats.xp, level: stats.level });
  } catch (err) {
    res.status(500).json({ message: 'Eroare la actualizare XP' });
  }
});
app.patch('/userstats/badge/:userId', async (req, res) => {
  const { userId } = req.params;
  const { badge } = req.body;
  try {
    const stats = await UserStats.findOne({ userId });
    if (!stats) return res.status(404).json({ message: 'UserStats not found' });

    if (!stats.badges.includes(badge)) {
      stats.badges.push(badge);
      await stats.save();
    }

    res.json({ badges: stats.badges });
  } catch (err) {
    res.status(500).json({ message: 'Eroare la adăugare badge' });
  }
});
app.patch('/userstats/profile/:userId', async (req, res) => {
  const { userId } = req.params;
  const { displayName, avatar, languages } = req.body;

  const updateFields = {};
  if (typeof displayName !== 'undefined') updateFields.displayName = displayName;
  if (typeof avatar !== 'undefined') updateFields.avatar = avatar;
  if (typeof languages !== 'undefined') updateFields.languages = languages;

  try {
    const stats = await UserStats.findOneAndUpdate(
      { userId },
      updateFields,
      { new: true }
    );
    if (!stats) return res.status(404).json({ message: 'UserStats not found' });
    res.json(stats);
  } catch (err) {
    res.status(500).json({ message: 'Eroare la actualizare profil' });
  }
});



// SIGNUP
app.post('/signup', async (req, res) => {
  const { email, password } = req.body;
  const existingUser = await User.findOne({ email });
  if (existingUser) return res.status(400).json({ message: 'User already exists' });

  const hashedPassword = await bcrypt.hash(password, 10);
  const newUser = new User({ email, password: hashedPassword });
  await newUser.save();

  const today = new Date().toISOString().split('T')[0];

  await new UserStats({
    userId: newUser._id,
    displayName: email.split('@')[0],
    avatar: 'penguin_1',
    xp: 0,
    level: 1,
    badges: [],
    currentStreak: 1,
    longestStreak: 1,
    lastActiveDate: today,
    languages: ['en'],
  }).save();

  res.json({ message: 'User created successfully', userId: newUser._id });
});


// LOGIN
app.post('/login', async (req, res) => {
  const { email, password } = req.body;
  const user = await User.findOne({ email });
  if (!user) return res.status(401).json({ message: 'Invalid credentials' });

  const isMatch = await bcrypt.compare(password, user.password);
  if (!isMatch) return res.status(401).json({ message: 'Invalid credentials' });

  res.json({ message: 'Login successful', userId: user._id });
});

// GET LESSONS
app.get('/lessons', async (req, res) => {
  try {
    const lessons = await Lesson.find();
    res.json(lessons);
  } catch {
    res.status(500).json({ message: 'Error fetching lessons' });
  }
});

// GET SINGLE LESSON
app.get('/lessons/:id', async (req, res) => {
  try {
    const lesson = await Lesson.findById(req.params.id);
    if (!lesson) return res.status(404).json({ message: 'Lesson not found' });
    res.json(lesson);
  } catch {
    res.status(500).json({ message: 'Error fetching lesson' });
  }
});


// SAVE PERFORMANCE
app.post('/userperformance', async (req, res) => {
  try {
    const entry = new UserPerformance(req.body);
    // Do not modify lessonId for test context; use as sent by frontend
    await entry.save();
    console.log('[✅] Performance saved:', req.body);
    res.status(201).json({ message: 'Performance saved' });
  } catch (err) {
    console.error('[❌] Saving performance failed:', err.message);
    res.status(500).json({ message: 'Failed to save performance' });
  }
});

// GENERATE TEST – adaptat la noul model AI
app.get('/generate-test/:userId/:category', async (req, res) => {
  const { userId, category } = req.params;

  try {
    const lessons = await Lesson.find({ category });
    const lessonIds = lessons.map(l => l._id);
    const performances = await UserPerformance.find({
      userId,
      context: 'lesson',
    });

    const completedLessons = new Set();
    for (const perf of performances) {
      if (perf.score >= 0.9) {
        completedLessons.add(perf.lessonId);
      }
    }

    const allCompleted = lessonIds.every(id => completedLessons.has(id));
    if (!allCompleted) {
      return res.status(403).json({
        message: 'Trebuie să completezi toate lecțiile din această categorie pentru a accesa testul.',
      });
    }

    const allActivities = lessons.flatMap(lesson =>
      lesson.activities.map(act => ({ ...act, lessonId: lesson._id }))
    );

    const difficulties = { easy: [], medium: [], hard: [] };
    for (const act of allActivities) {
      if (difficulties[act.difficulty]) {
        difficulties[act.difficulty].push(act);
      }
    }

    const perfData = await UserPerformance.find({
      userId,
      lessonId: { $in: lessonIds },
      context: 'lesson',
    });

    let stats;
if (perfData.length > 0) {
  const grouped = { easy: [], medium: [], hard: [] };
  let totalTime = 0;

  for (const p of perfData) {
    if (grouped[p.difficulty]) grouped[p.difficulty].push(p.score);
    totalTime += p.timeSpent || 20;
  }

  const avg = arr => arr.length ? arr.reduce((a, b) => a + b, 0) / arr.length : 0;

  stats = {
    avg_score: avg([...grouped.easy, ...grouped.medium, ...grouped.hard]),
    avg_time: totalTime / perfData.length,
    activity_count: perfData.length,
    avg_easy: avg(grouped.easy),
    avg_medium: avg(grouped.medium),
    avg_hard: avg(grouped.hard),
    accuracy: (avg(grouped.easy) + avg(grouped.medium) + avg(grouped.hard)) / 3,
  };

  console.log(`📊 [${userId}] Stats pentru test '${category}':`);
  console.log(`   ➤ Easy: ${grouped.easy.length} activități | scor mediu: ${stats.avg_easy.toFixed(2)}`);
  console.log(`   ➤ Medium: ${grouped.medium.length} | scor mediu: ${stats.avg_medium.toFixed(2)}`);
  console.log(`   ➤ Hard: ${grouped.hard.length} | scor mediu: ${stats.avg_hard.toFixed(2)}`);
  console.log(`   ➤ Timp mediu: ${stats.avg_time.toFixed(2)}s`);
  console.log(`   ➤ Acuratețe globală: ${(stats.accuracy * 100).toFixed(1)}%`);
} else {
  stats = {
    avg_score: 0.6,
    avg_time: 20,
    activity_count: 5,
    avg_easy: 0.6,
    avg_medium: 0.5,
    avg_hard: 0.4,
    accuracy: 0.5,
  };
}


    const testType = await getRecommendedTestType(stats);
    console.log(`🎯 AI a recomandat testType = ${testType} pentru '${category}'`);

    function pickRandom(arr, n) {
      return arr.sort(() => 0.5 - Math.random()).slice(0, n);
    }

    let selectedQuestions = [];
    if (testType === 0) {
      selectedQuestions = pickRandom(difficulties.easy, 4);
    } else if (testType === 1) {
      selectedQuestions = [
        ...pickRandom(difficulties.easy, 2),
        ...pickRandom(difficulties.medium, 2),
      ];
    } else if (testType === 2) {
      selectedQuestions = pickRandom(difficulties.medium, 3);
    } else {
      selectedQuestions = pickRandom(difficulties.hard, 3);
    }

    res.json({
      userId,
      category,
      testType,
      questions: selectedQuestions,
    });
  } catch (err) {
    console.error('❌ Eroare la generarea testului:', err.message);
    res.status(500).json({ message: 'Eroare server la generare test' });
  }
});
// UNLOCKED CONTENT (lectii + teste in ordine)
app.get('/unlocked-content/:userId', async (req, res) => {
  const { userId } = req.params;

  const chapterOrder = ['animals', 'fruits_veggies','colors' ,'objects','buildings','time','family','body_parts','food_drinks','clothes','transport'];
  const firstChapter = chapterOrder[0];

  if (userId === 'guest') {
    return res.json({
      unlockedLessons: [firstChapter],
      unlockedTests: [],
    });
  }

  try {
    const allLessons = await Lesson.find();
    const performances = await UserPerformance.find({ userId });

    console.log('🔍 Debug - All performances:', JSON.stringify(performances, null, 2));

    // Scor maxim pe lecție/test
    const maxScoresByLesson = {};
    const maxScoresByTest = {};

    for (const p of performances) {
      if (p.context === 'lesson') {
        if (!maxScoresByLesson[p.lessonId] || p.score > maxScoresByLesson[p.lessonId]) {
          maxScoresByLesson[p.lessonId] = p.score;
        }
      } else if (p.context === 'test') {
        // For tests, we now use the category directly as the lessonId
        const chapterKey = p.lessonId;
        console.log(`📊 Test score for ${chapterKey}:`, p.score);
        if (chapterKey && (!maxScoresByTest[chapterKey] || p.score > maxScoresByTest[chapterKey])) {
          maxScoresByTest[chapterKey] = p.score;
        }
      }
    }

    console.log('📊 Max test scores:', maxScoresByTest);

    // Grupăm lecțiile pe capitol
    const lessonsByChapter = {};
    for (const lesson of allLessons) {
      if (!lessonsByChapter[lesson.category]) {
        lessonsByChapter[lesson.category] = [];
      }
      lessonsByChapter[lesson.category].push(lesson._id);
    }

    // Verificăm capitole completate
    const completedChapters = new Set();
    for (const chapter of chapterOrder) {
      const lessonIds = lessonsByChapter[chapter] || [];
      const allCompleted = lessonIds.every(id => maxScoresByLesson[id] >= 0.9);
      if (allCompleted) {
        completedChapters.add(chapter);
      } else {
        break; // nu continuăm dacă un capitol nu e complet
      }
    }

    const unlockedTests = Array.from(completedChapters);

    // Lecții deblocate: primul + următorul dacă testul precedent are scor ≥ 0.7
    const unlockedLessons = [firstChapter];
    for (let i = 0; i < chapterOrder.length - 1; i++) {
      const current = chapterOrder[i];
      const next = chapterOrder[i + 1];
      console.log(`🔓 Checking chapter ${current} -> ${next}: score = ${maxScoresByTest[current]}`);
      if (maxScoresByTest[current] >= 0.7) {
        console.log(`✅ Unlocking ${next} because ${current} has score ${maxScoresByTest[current]}`);
        unlockedLessons.push(next);
      }
    }

    console.log('🔓 Final unlocked lessons:', unlockedLessons);

    res.json({
      unlockedLessons: Array.from(new Set(unlockedLessons)),
      unlockedTests,
    });
  } catch (err) {
    console.error('❌ Eroare la deblocare conținut:', err.message);
    res.status(500).json({ message: 'Eroare server la unlocked-content' });
  }
});

// USER STATISTICS
app.get('/user-statistics/:userId', async (req, res) => {
  const { userId } = req.params;

  try {
    const performances = await UserPerformance.find({ userId });
    const lessons = await Lesson.find();

    const grouped = { easy: [], medium: [], hard: [] };
    const activityScores = {};

    for (const p of performances) {
      if (grouped[p.difficulty]) grouped[p.difficulty].push(p.score);
      const key = `${p.lessonId}__${p.activityId}`;
      if (!activityScores[key]) activityScores[key] = [];
      activityScores[key].push(p.score);
    }

    const avg = arr => arr.length ? arr.reduce((a, b) => a + b, 0) / arr.length : 0;

    const accuracy = {
      easy: avg(grouped.easy),
      medium: avg(grouped.medium),
      hard: avg(grouped.hard),
    };

    const difficultActivities = Object.entries(activityScores)
      .map(([key, scores]) => {
        const [lessonId, activityId] = key.split('__');
        return { lessonId, activityId, avgScore: avg(scores) };
      })
      .filter(a => a.avgScore < 0.7)
      .sort((a, b) => a.avgScore - b.avgScore)
      .slice(0, 5);

    const categories = {};
    for (const perf of performances) {
      const lesson = lessons.find(l => l._id === perf.lessonId);
      if (lesson) {
        if (!categories[lesson.category]) categories[lesson.category] = [];
        categories[lesson.category].push(perf.score);
      }
    }

    const categoryAccuracy = {};
    for (const [cat, scores] of Object.entries(categories)) {
      categoryAccuracy[cat] = avg(scores);
    }

    res.json({ accuracy, difficultActivities, categoryAccuracy });
  } catch (err) {
    console.error('❌ Eroare la obținerea statisticilor:', err.message);
    res.status(500).json({ message: 'Eroare server la statistici' });
  }
});

// Endpoint to check if XP was already awarded for a lesson
app.get('/userstats/lesson-xp-status/:userId/:lessonId', async (req, res) => {
  const { userId, lessonId } = req.params;
  const performances = await UserPerformance.find({ 
    userId, 
    lessonId,
    context: 'lesson'
  });
  const maxScore = Math.max(...performances.map(p => p.score || 0));
  res.json({ alreadyAwarded: maxScore >= 0.9 });
});

// Endpoint to get current mini game level for a user, gameType, and chapter
app.get('/game-progress/:userId/:gameType/:chapter', async (req, res) => {
  const { userId, gameType, chapter } = req.params;
  try {
    const progress = await UserGameProgress.findOne({ userId, gameType, chapter });
    res.json({ currentLevel: progress?.currentLevel || 1 });
  } catch (err) {
    res.status(500).json({ message: 'Eroare la fetch currentLevel' });
  }
});

// Endpoint to check if XP was already awarded for a test
app.get('/userstats/test-xp-status/:userId/:category', async (req, res) => {
  const { userId, category } = req.params;
  const performances = await UserPerformance.find({ 
    userId, 
    lessonId: category,
    context: 'test'
  });
  const maxScore = Math.max(...performances.map(p => p.score || 0));
  res.json({ alreadyAwarded: maxScore >= 0.7 });
});

// START SERVER
const PORT = 3000;
app.listen(PORT, () => console.log(`🚀 Server running at http://localhost:${PORT}`));