const express = require('express');
const router = express.Router();
const mosqueController = require('../controllers/mosqueController');
const auth = require('../middlewares/auth');

router.get('/search', auth, mosqueController.searchMosques);

module.exports = router;
