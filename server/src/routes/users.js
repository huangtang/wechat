const express = require('express');
const { listUsers } = require('../services/users');
const { authMiddleware } = require('../middleware/auth');

const router = express.Router();

router.get('/', authMiddleware, (req, res) => {
  res.json({ users: listUsers(req.user.id) });
});

module.exports = router;
