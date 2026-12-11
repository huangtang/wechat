const { verifySocketToken } = require('./middleware/auth');
const { createMessage } = require('./services/messages');
const { findById, publicUser } = require('./services/users');

/** @type {Map<number, Set<string>>} */
const userSockets = new Map();

function addSocket(userId, socketId) {
  if (!userSockets.has(userId)) userSockets.set(userId, new Set());
  userSockets.get(userId).add(socketId);
}

function removeSocket(userId, socketId) {
  const set = userSockets.get(userId);
  if (!set) return;
  set.delete(socketId);
  if (set.size === 0) userSockets.delete(userId);
}

function emitToUser(io, userId, event, payload) {
  const set = userSockets.get(userId);
  if (!set) return;
  for (const sid of set) {
    io.to(sid).emit(event, payload);
  }
}

function onlineUserIds() {
  return [...userSockets.keys()];
}

function setupSocket(io) {
  io.use((socket, next) => {
    try {
      const token =
        socket.handshake.auth?.token ||
        socket.handshake.query?.token ||
        null;
      const payload = verifySocketToken(token);
      socket.userId = payload.id;
      socket.username = payload.username;
      next();
    } catch {
      next(new Error('unauthorized'));
    }
  });

  io.on('connection', (socket) => {
    const userId = socket.userId;
    addSocket(userId, socket.id);
    io.emit('presence:update', { onlineIds: onlineUserIds() });

    socket.on('message:send', (payload, ack) => {
      try {
        const toId = Number(payload?.toId);
        const type = String(payload?.type || 'text');
        const content = String(payload?.content || '').trim();
        const durationMs = payload?.durationMs
          ? Number(payload.durationMs)
          : null;

        if (!toId || !content) {
          ack?.({ ok: false, error: '消息无效' });
          return;
        }
        if (!['text', 'image', 'voice', 'video'].includes(type)) {
          ack?.({ ok: false, error: '不支持的消息类型' });
          return;
        }
        if (!findById(toId)) {
          ack?.({ ok: false, error: '对方不存在' });
          return;
        }

        const message = createMessage({
          fromId: userId,
          toId,
          type,
          content,
          durationMs,
        });

        emitToUser(io, toId, 'message:new', {
          message,
          from: publicUser(findById(userId)),
        });
        emitToUser(io, userId, 'message:new', {
          message,
          from: publicUser(findById(userId)),
        });
        ack?.({ ok: true, message });
      } catch (err) {
        ack?.({ ok: false, error: err.message || '发送失败' });
      }
    });

    socket.on('typing', (payload) => {
      const toId = Number(payload?.toId);
      if (!toId) return;
      emitToUser(io, toId, 'typing', {
        fromId: userId,
        isTyping: !!payload?.isTyping,
      });
    });

    // WebRTC signaling for voice/video calls
    socket.on('call:invite', (payload) => {
      const toId = Number(payload?.toId);
      if (!toId) return;
      emitToUser(io, toId, 'call:invite', {
        fromId: userId,
        from: publicUser(findById(userId)),
        callId: payload.callId,
        media: payload.media === 'video' ? 'video' : 'audio',
      });
    });

    socket.on('call:accept', (payload) => {
      const toId = Number(payload?.toId);
      if (!toId) return;
      emitToUser(io, toId, 'call:accept', {
        fromId: userId,
        callId: payload.callId,
      });
    });

    socket.on('call:reject', (payload) => {
      const toId = Number(payload?.toId);
      if (!toId) return;
      emitToUser(io, toId, 'call:reject', {
        fromId: userId,
        callId: payload.callId,
        reason: payload.reason || 'rejected',
      });
    });

    socket.on('call:hangup', (payload) => {
      const toId = Number(payload?.toId);
      if (!toId) return;
      emitToUser(io, toId, 'call:hangup', {
        fromId: userId,
        callId: payload.callId,
      });
    });

    socket.on('webrtc:signal', (payload) => {
      const toId = Number(payload?.toId);
      if (!toId) return;
      emitToUser(io, toId, 'webrtc:signal', {
        fromId: userId,
        callId: payload.callId,
        signal: payload.signal,
      });
    });

    socket.on('disconnect', () => {
      removeSocket(userId, socket.id);
      io.emit('presence:update', { onlineIds: onlineUserIds() });
    });
  });
}

module.exports = { setupSocket };
