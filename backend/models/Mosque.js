const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

const Mosque = sequelize.define('Mosque', {
  id: {
    type: DataTypes.INTEGER,
    primaryKey: true,
    autoIncrement: true
  },
  name: {
    type: DataTypes.STRING,
    allowNull: false
  },
  lat: {
    type: DataTypes.DECIMAL(10, 8),
    allowNull: false
  },
  lng: {
    type: DataTypes.DECIMAL(11, 8),
    allowNull: false
  },
  city: {
    type: DataTypes.STRING,
    allowNull: true
  }
}, {
  tableName: 'mosques',
  timestamps: false
});

module.exports = Mosque;
