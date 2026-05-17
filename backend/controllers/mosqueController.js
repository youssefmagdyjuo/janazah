const { Mosque } = require('../models');
const { Op } = require('sequelize');

exports.searchMosques = async (req, res) => {
  try {
    const { query } = req.query;
    let whereClause = {};

    if (query) {
      whereClause = {
        name: {
          [Op.like]: `%${query}%`
        }
      };
    }

    const mosques = await Mosque.findAll({
      where: whereClause,
      limit: 20
    });

    res.json(mosques);
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Server Error');
  }
};
