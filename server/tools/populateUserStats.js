const mongoose = require('mongoose');
const UserStats = require('../models/userStats');
const User = require('../models/user');

mongoose.connect('mongodb://localhost:27017/language-app'); // 👈 corect!

async function populate() {
  try {
    const users = await User.find({});
    console.log(`Utilizatori găsiți: ${users.length}`);
    console.log(users.map(u => ({ id: u._id, email: u.email })));

    let created = 0;

    for (const user of users) {
      const exists = await UserStats.findOne({ userId: user._id });
      if (!exists) {
        await new UserStats({
          userId: user._id,
          displayName: user.email.split('@')[0], // ex: "maria"
          avatar: 'penguin_1'
        }).save();
        created++;
        console.log(`UserStats creat pentru ${user._id}`);
      }
    }

    console.log(`✔️ ${created} documente create`);
  } catch (err) {
    console.error('Eroare:', err);
  } finally {
    mongoose.disconnect();
  }
}

populate();
