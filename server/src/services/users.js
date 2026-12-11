const bcrypt = require('bcryptjs');
const db = require('../db/database');

function publicUser(row) {
  if (!row) return null;
  return {
    id: row.id,
    username: row.username,
    displayName: row.display_name,
    avatar: row.avatar,
    createdAt: row.created_at,
  };
}

function findByUsername(username) {
  return db.prepare('SELECT * FROM users WHERE username = ?').get(username);
}

function findById(id) {
  return db.prepare('SELECT * FROM users WHERE id = ?').get(id);
}

function createUser({ username, displayName, password }) {
  const passwordHash = bcrypt.hashSync(password, 10);
  const info = db
    .prepare(
      'INSERT INTO users (username, display_name, password_hash) VALUES (?, ?, ?)'
    )
    .run(username, displayName || username, passwordHash);
  return findById(info.lastInsertRowid);
}

function listUsers(excludeId) {
  const rows = db
    .prepare(
      'SELECT id, username, display_name, avatar, created_at FROM users WHERE id != ? ORDER BY display_name COLLATE NOCASE'
    )
    .all(excludeId);
  return rows.map(publicUser);
}

function verifyPassword(user, password) {
  return bcrypt.compareSync(password, user.password_hash);
}

function updateProfile(id, { displayName, avatar }) {
  const user = findById(id);
  if (!user) return null;
  const nextName = displayName?.trim() || user.display_name;
  const nextAvatar = avatar === undefined ? user.avatar : avatar;
  db.prepare(
    'UPDATE users SET display_name = ?, avatar = ? WHERE id = ?'
  ).run(nextName, nextAvatar, id);
  return publicUser(findById(id));
}

module.exports = {
  publicUser,
  findByUsername,
  findById,
  createUser,
  listUsers,
  verifyPassword,
  updateProfile,
};
