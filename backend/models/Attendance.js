const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

const Attendance = sequelize.define('Attendance', {
  id: {
    type: DataTypes.INTEGER,
    primaryKey: true,
    autoIncrement: true
  },
  user_id: {
    type: DataTypes.INTEGER,
    allowNull: false
  },
  janazah_event_id: {
    type: DataTypes.INTEGER,
    allowNull: false
  },
  attended_prayer: {
    type: DataTypes.BOOLEAN,
    defaultValue: false
  },
  attended_burial: {
    type: DataTypes.BOOLEAN,
    defaultValue: false
  },
  prayer_marked_at: {
    type: DataTypes.DATE,
    allowNull: true
  },
  burial_marked_at: {
    type: DataTypes.DATE,
    allowNull: true
  }
}, {
  tableName: 'attendance',
  timestamps: false
});

module.exports = Attendance;
