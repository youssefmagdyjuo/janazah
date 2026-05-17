const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

const JanazahEvent = sequelize.define('JanazahEvent', {
  id: {
    type: DataTypes.INTEGER,
    primaryKey: true,
    autoIncrement: true
  },
  user_id: {
    type: DataTypes.INTEGER,
    allowNull: false
  },
  deceased_name: {
    type: DataTypes.STRING,
    allowNull: false
  },
  mosque_name: {
    type: DataTypes.STRING,
    allowNull: false
  },
  mosque_lat: {
    type: DataTypes.DECIMAL(10, 8),
    allowNull: false
  },
  mosque_lng: {
    type: DataTypes.DECIMAL(11, 8),
    allowNull: false
  },
  burial_name: {
    type: DataTypes.STRING,
    allowNull: true
  },
  burial_lat: {
    type: DataTypes.DECIMAL(10, 8),
    allowNull: true
  },
  burial_lng: {
    type: DataTypes.DECIMAL(11, 8),
    allowNull: true
  },
  prayer_time: {
    type: DataTypes.DATE,
    allowNull: false
  },
  notes: {
    type: DataTypes.TEXT,
    allowNull: true
  },
  prayer_attendees_count: {
    type: DataTypes.INTEGER,
    defaultValue: 0
  },
  burial_attendees_count: {
    type: DataTypes.INTEGER,
    defaultValue: 0
  }
}, {
  tableName: 'janazah_events',
  timestamps: true,
  createdAt: 'created_at',
  updatedAt: false
});

module.exports = JanazahEvent;
