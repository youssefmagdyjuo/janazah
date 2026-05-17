const { JanazahEvent, Mosque, User } = require('../models');
const { Op } = require('sequelize');

exports.addJanazah = async (req, res) => {
  try {
    const { deceased_name, mosque_name, mosque_lat, mosque_lng, burial_name, burial_lat, burial_lng, prayer_time, notes } = req.body;
    
    const janazah = await JanazahEvent.create({
      user_id: req.user.id,
      deceased_name,
      mosque_name,
      mosque_lat,
      mosque_lng,
      burial_name,
      burial_lat,
      burial_lng,
      prayer_time,
      notes
    });

    res.status(201).json(janazah);
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Server Error');
  }
};

exports.getActiveJanazahs = async (req, res) => {
  try {
    // Return janazahs where prayer time is today or in the future
    const today = new Date();
    today.setHours(0, 0, 0, 0);

    const janazahs = await JanazahEvent.findAll({
      where: {
        prayer_time: {
          [Op.gte]: today
        }
      },
      include: [{ model: User, attributes: ['name'] }]
    });

    res.json(janazahs);
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Server Error');
  }
};

exports.getJanazahById = async (req, res) => {
  try {
    const janazah = await JanazahEvent.findByPk(req.params.id, {
      include: [{ model: User, attributes: ['name'] }]
    });

    if (!janazah) {
      return res.status(404).json({ msg: 'Janazah not found' });
    }

    res.json(janazah);
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Server Error');
  }
};
