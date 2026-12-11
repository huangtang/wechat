const express = require('express');
const { authMiddleware } = require('../middleware/auth');
const {
  listConversation,
  listConversations,
  syncInbox,
  maxMessageIdForUser,
} = require('../services/messages');

const router = express.Router();

router.get('/conversations', authMiddleware, (req, res) => {
  res.json({ conversations: listConversations(req.user.id) });
});

/** Pull messages addressed to me with id > afterId (offline catch-up). */
router.get('/sync', authMiddleware, (req, res) => {
  const afterId = req.query.afterId ? Number(req.query.afterId) : 0;
  const limit = req.query.limit ? Number(req.query.limit) : 200;
  const messages = syncInbox(req.user.id, { afterId, limit });
  res.json({
    messages,
    latestId: maxMessageIdForUser(req.user.id),
  });
});

router.get('/with/:peerId', authMiddleware, (req, res) => {
  const peerId = Number(req.params.peerId);
  if (!peerId) return res.status(400).json({ error: '无效的联系人' });
  const beforeId = req.query.beforeId ? Number(req.query.beforeId) : undefined;
  const limit = req.query.limit ? Number(req.query.limit) : 50;
  res.json({
    messages: listConversation(req.user.id, peerId, { beforeId, limit }),
  });
});

module.exports = router;
