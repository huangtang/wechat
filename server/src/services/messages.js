const db = require('../db/database');
const { publicUser, findById } = require('./users');

function serializeMessage(row) {
  return {
    id: row.id,
    fromId: row.from_id,
    toId: row.to_id,
    type: row.type,
    content: row.content,
    durationMs: row.duration_ms,
    createdAt: row.created_at,
  };
}

function createMessage({ fromId, toId, type, content, durationMs }) {
  const info = db
    .prepare(
      `INSERT INTO messages (from_id, to_id, type, content, duration_ms)
       VALUES (?, ?, ?, ?, ?)`
    )
    .run(fromId, toId, type || 'text', content, durationMs || null);
  return getById(info.lastInsertRowid);
}

function getById(id) {
  const row = db.prepare('SELECT * FROM messages WHERE id = ?').get(id);
  return row ? serializeMessage(row) : null;
}

function listConversation(userId, peerId, { beforeId, limit = 50 } = {}) {
  const lim = Math.min(Math.max(Number(limit) || 50, 1), 100);
  let rows;
  if (beforeId) {
    rows = db
      .prepare(
        `SELECT * FROM messages
         WHERE ((from_id = ? AND to_id = ?) OR (from_id = ? AND to_id = ?))
           AND id < ?
         ORDER BY id DESC
         LIMIT ?`
      )
      .all(userId, peerId, peerId, userId, beforeId, lim);
  } else {
    rows = db
      .prepare(
        `SELECT * FROM messages
         WHERE (from_id = ? AND to_id = ?) OR (from_id = ? AND to_id = ?)
         ORDER BY id DESC
         LIMIT ?`
      )
      .all(userId, peerId, peerId, userId, lim);
  }
  return rows.map(serializeMessage).reverse();
}

function listConversations(userId) {
  const rows = db
    .prepare(
      `SELECT m.*
       FROM messages m
       INNER JOIN (
         SELECT
           CASE WHEN from_id = ? THEN to_id ELSE from_id END AS peer_id,
           MAX(id) AS max_id
         FROM messages
         WHERE from_id = ? OR to_id = ?
         GROUP BY peer_id
       ) latest ON m.id = latest.max_id
       ORDER BY m.id DESC`
    )
    .all(userId, userId, userId);

  return rows.map((row) => {
    const peerId = row.from_id === userId ? row.to_id : row.from_id;
    const peer = publicUser(findById(peerId));
    return {
      peer,
      lastMessage: serializeMessage(row),
    };
  });
}

/** Sync inbox messages received while offline / disconnected. */
function syncInbox(userId, { afterId = 0, limit = 200 } = {}) {
  const lim = Math.min(Math.max(Number(limit) || 200, 1), 500);
  const after = Number(afterId) || 0;
  const rows = db
    .prepare(
      `SELECT * FROM messages
       WHERE to_id = ? AND id > ?
       ORDER BY id ASC
       LIMIT ?`
    )
    .all(userId, after, lim);
  return rows.map(serializeMessage);
}

function maxMessageIdForUser(userId) {
  const row = db
    .prepare(
      `SELECT MAX(id) AS max_id FROM messages
       WHERE from_id = ? OR to_id = ?`
    )
    .get(userId, userId);
  return row?.max_id || 0;
}

module.exports = {
  createMessage,
  getById,
  listConversation,
  listConversations,
  syncInbox,
  maxMessageIdForUser,
};
