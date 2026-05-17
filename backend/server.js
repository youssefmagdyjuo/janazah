const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
require('dotenv').config();
const sequelize = require('./config/database');

const app = express();

// Middlewares
app.use(express.json());
app.use(cors());
app.use(helmet());
app.use(morgan('dev'));

const { syncDB } = require('./models');

// Test DB
sequelize.authenticate()
  .then(() => {
    console.log('Database connected...');
    syncDB();
  })
  .catch(err => console.log('Error: ' + err));

// Routes
app.use('/api/auth', require('./routes/auth'));
app.use('/api/janazah', require('./routes/janazah'));
app.use('/api/mosques', require('./routes/mosques'));
app.use('/api/attendance', require('./routes/attendance'));

const PORT = process.env.PORT || 5000;

app.listen(PORT, () => console.log(`Server started on port ${PORT}`));
