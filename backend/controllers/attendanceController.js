const { Attendance, JanazahEvent, User } = require('../models');

// Calculate distance between two points in km
function getDistanceFromLatLonInKm(lat1, lon1, lat2, lon2) {
  const R = 6371; // Radius of the earth in km
  const dLat = deg2rad(lat2 - lat1);
  const dLon = deg2rad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(deg2rad(lat1)) * Math.cos(deg2rad(lat2)) *
    Math.sin(dLon / 2) * Math.sin(dLon / 2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  const d = R * c; // Distance in km
  return d;
}

function deg2rad(deg) {
  return deg * (Math.PI / 180);
}

exports.confirmPrayer = async (req, res) => {
  try {
    const { janazah_event_id, user_lat, user_lng } = req.body;
    const user_id = req.user.id;

    const janazah = await JanazahEvent.findByPk(janazah_event_id);
    if (!janazah) {
      return res.status(404).json({ msg: 'Janazah event not found' });
    }

    // Time validation: After prayer time and within 5 hours
    const now = new Date();
    const prayerTime = new Date(janazah.prayer_time);
    const timeDiffHours = (now - prayerTime) / (1000 * 60 * 60);

    if (timeDiffHours < 0) {
      return res.status(400).json({ msg: 'Cannot confirm before prayer starts' });
    }
    if (timeDiffHours > 5) {
      return res.status(400).json({ msg: 'Time window to confirm has passed' });
    }

    // Location validation (e.g. 1km radius)
    const distance = getDistanceFromLatLonInKm(user_lat, user_lng, janazah.mosque_lat, janazah.mosque_lng);
    if (distance > 1) { // 1 km
      return res.status(400).json({ msg: 'You are too far from the mosque' });
    }

    let attendance = await Attendance.findOne({ where: { user_id, janazah_event_id } });

    if (!attendance) {
      attendance = await Attendance.create({ user_id, janazah_event_id });
    }

    if (attendance.attended_prayer) {
      return res.status(400).json({ msg: 'Prayer attendance already confirmed' });
    }

    attendance.attended_prayer = true;
    attendance.prayer_marked_at = now;
    await attendance.save();

    // Increment count on event and user
    janazah.prayer_attendees_count += 1;
    await janazah.save();

    const user = await User.findByPk(user_id);
    user.prayers_count += 1;
    user.total_qirat += 1;
    await user.save();

    res.json({ msg: 'Prayer attendance confirmed', qirat_earned: 1 });
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Server Error');
  }
};

exports.confirmBurial = async (req, res) => {
  try {
    const { janazah_event_id, user_lat, user_lng } = req.body;
    const user_id = req.user.id;

    const janazah = await JanazahEvent.findByPk(janazah_event_id);
    if (!janazah) {
      return res.status(404).json({ msg: 'Janazah event not found' });
    }

    if (!janazah.burial_lat || !janazah.burial_lng) {
      return res.status(400).json({ msg: 'Burial location not provided for this event' });
    }

    // Time validation
    const now = new Date();
    const prayerTime = new Date(janazah.prayer_time);
    const timeDiffHours = (now - prayerTime) / (1000 * 60 * 60);

    if (timeDiffHours < 0) {
      return res.status(400).json({ msg: 'Cannot confirm burial before prayer starts' });
    }

    // Location validation (e.g. 1km radius)
    const distance = getDistanceFromLatLonInKm(user_lat, user_lng, janazah.burial_lat, janazah.burial_lng);
    if (distance > 1) {
      return res.status(400).json({ msg: 'You are too far from the burial location' });
    }

    let attendance = await Attendance.findOne({ where: { user_id, janazah_event_id } });

    if (!attendance) {
      return res.status(400).json({ msg: 'Must confirm prayer before confirming burial' });
    }

    if (attendance.attended_burial) {
      return res.status(400).json({ msg: 'Burial attendance already confirmed' });
    }

    attendance.attended_burial = true;
    attendance.burial_marked_at = now;
    await attendance.save();

    janazah.burial_attendees_count += 1;
    await janazah.save();

    const user = await User.findByPk(user_id);
    user.burials_count += 1;
    user.total_qirat += 1; // Additional Qirat
    await user.save();

    res.json({ msg: 'Burial attendance confirmed', qirat_earned: 1 });
  } catch (err) {
    console.error(err.message);
    res.status(500).send('Server Error');
  }
};
