const express = require('express');
const router = express.Router();
const attendanceController = require('../controllers/attendanceController');
const auth = require('../middlewares/auth');

router.post('/prayer', auth, attendanceController.confirmPrayer);
router.post('/burial', auth, attendanceController.confirmBurial);

module.exports = router;
