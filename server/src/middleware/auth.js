const jwt = require('jsonwebtoken');

const JWT_SECRET = process.env.JWT_SECRET || 'micro-chat-dev-secret-change-me';

function signToken(user) {
  return jwt.sign(
    { id: user.id, username: user.username },
    JWT_SECRET,
    { expiresIn: '30d' }
  );
}

function authMiddleware(req, res, next) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  if (!token) {
    return res.status(401).json({ error: '未登录' });
  }
  try {
    req.user = jwt.verify(token, JWT_SECRET);
    next();
  } catch {
    return res.status(401).json({ error: '登录已过期' });
  }
}

function verifySocketToken(token) {
  if (!token) throw new Error('missing token');
  return jwt.verify(token, JWT_SECRET);
}

module.exports = {
  JWT_SECRET,
  signToken,
  authMiddleware,
  verifySocketToken,
};
