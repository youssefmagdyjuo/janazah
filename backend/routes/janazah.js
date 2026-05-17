const express = require('express');
const router = express.Router();
const janazahController = require('../controllers/janazahController');
const auth = require('../middlewares/auth');

router.post('/', auth, janazahController.addJanazah);
router.get('/', auth, janazahController.getActiveJanazahs);
router.get('/:id', auth, janazahController.getJanazahById);

module.exports = router;
