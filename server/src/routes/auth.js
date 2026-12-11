const express = require('express');
const {
  createUser,
  findByUsername,
  verifyPassword,
  publicUser,
  updateProfile,
  findById,
} = require('../services/users');
const { signToken, authMiddleware } = require('../middleware/auth');

const router = express.Router();

router.post('/register', (req, res) => {
  const username = String(req.body.username || '').trim().toLowerCase();
  const password = String(req.body.password || '');
  const displayName = String(req.body.displayName || '').trim();

  if (!/^[a-z0-9_]{3,20}$/.test(username)) {
    return res.status(400).json({ error: '用户名需为 3-20 位字母数字下划线' });
  }
  if (password.length < 4) {
    return res.status(400).json({ error: '密码至少 4 位' });
  }
  if (findByUsername(username)) {
    return res.status(409).json({ error: '用户名已存在' });
  }

  const user = createUser({
    username,
    displayName: displayName || username,
    password,
  });
  const token = signToken(user);
  res.json({ token, user: publicUser(user) });
});

router.post('/login', (req, res) => {
  const username = String(req.body.username || '').trim().toLowerCase();
  const password = String(req.body.password || '');
  const user = findByUsername(username);
  if (!user || !verifyPassword(user, password)) {
    return res.status(401).json({ error: '用户名或密码错误' });
  }
  res.json({ token: signToken(user), user: publicUser(user) });
});

router.get('/me', authMiddleware, (req, res) => {
  const user = findById(req.user.id);
  if (!user) return res.status(401).json({ error: '用户不存在' });
  res.json({ user: publicUser(user) });
});

router.patch('/me', authMiddleware, (req, res) => {
  const user = updateProfile(req.user.id, {
    displayName: req.body.displayName,
    avatar: req.body.avatar,
  });
  res.json({ user });
});

module.exports = router;
