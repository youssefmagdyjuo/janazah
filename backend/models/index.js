const User = require('./User');
const Mosque = require('./Mosque');
const JanazahEvent = require('./JanazahEvent');
const Attendance = require('./Attendance');
const sequelize = require('../config/database');

// Relationships
User.hasMany(JanazahEvent, { foreignKey: 'user_id' });
JanazahEvent.belongsTo(User, { foreignKey: 'user_id' });

User.hasMany(Attendance, { foreignKey: 'user_id' });
Attendance.belongsTo(User, { foreignKey: 'user_id' });

JanazahEvent.hasMany(Attendance, { foreignKey: 'janazah_event_id' });
Attendance.belongsTo(JanazahEvent, { foreignKey: 'janazah_event_id' });

const syncDB = async () => {
  await sequelize.sync({ alter: true });
  console.log('Database Synced');
};

module.exports = {
  User,
  Mosque,
  JanazahEvent,
  Attendance,
  syncDB
};
