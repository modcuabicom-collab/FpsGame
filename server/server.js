const express = require("express");
const http = require("http");
const path = require("path");
const fs = require("fs");
const crypto = require("crypto");
const { WebSocketServer } = require("ws");

const PORT = process.env.PORT || 3000;
const ADMIN_USER = (process.env.ADMIN_USER || "admin").trim().toLowerCase();
const ADMIN_KEY = process.env.ADMIN_KEY || "omixmod-admin";
const DATA_FILE = process.env.DATA_FILE || path.join(__dirname, "data.json");

const app = express();
app.use(express.json());

const DEFAULT_UPDATES = [
  {
    tag: "v0.9.5  •  YENİ",
    title: "SİLAH & EKİPMAN",
    col: "f5a623",
    foot: "CEPHANELİK SİSTEMİ",
    items: [
      "Fırtına M4 ve Yıldırım MP9 eklendi",
      "Bıçak (3), Bomba (4), Sis (5), Flaş (6)",
      "Yelek, Kask ve 15 sn satın alma",
      "Gerçek 3D silah önizlemeleri"
    ]
  },
  {
    tag: "ONLINE  •  SES & SAVAŞ",
    title: "GÜNCELLEME NOTLARI",
    col: "22d3ee",
    foot: "OMIXMOD SUNUCU",
    items: [
      "1v1 Düello & Takım doluluk kontrolü",
      "T ile Sesli & U ile Yazılı Sohbet",
      "3D Ayak Sesi & Shift sessiz yürüme",
      "4 katmanlı patlama & sis efekti"
    ]
  }
];

const DEFAULT_CONFIG = {
  onlineEnabled: true,
  enabledMaps: [0, 1, 2, 3, 4, 5, 6],
  closeReason: "",
  openAt: "",
  latestVersion: "0.9.5",
  updateUrl: "",
  forceUpdate: false
};

// Kalıcı veri yükleme / kaydetme
let db = {
  users: {},          // key: lowercase username
  notifications: [],  // global/queued notifications
  reports: [],        // player reports
  updates: JSON.parse(JSON.stringify(DEFAULT_UPDATES)),
  config: { ...DEFAULT_CONFIG, enabledMaps: [...DEFAULT_CONFIG.enabledMaps] }
};

function loadDB() {
  try {
    if (fs.existsSync(DATA_FILE)) {
      db = JSON.parse(fs.readFileSync(DATA_FILE, "utf8"));
      if (!db.users) db.users = {};
      if (!db.notifications) db.notifications = [];
      if (!db.reports) db.reports = [];
      if (!Array.isArray(db.updates) || db.updates.length < 2) {
        db.updates = JSON.parse(JSON.stringify(DEFAULT_UPDATES));
      }
      if (!db.config || typeof db.config !== "object") {
        db.config = { ...DEFAULT_CONFIG, enabledMaps: [...DEFAULT_CONFIG.enabledMaps] };
      } else {
        if (typeof db.config.onlineEnabled !== "boolean") db.config.onlineEnabled = true;
        if (!Array.isArray(db.config.enabledMaps)) db.config.enabledMaps = [0, 1, 2, 3, 4, 5, 6];
        if (typeof db.config.closeReason !== "string") db.config.closeReason = "";
        if (typeof db.config.openAt !== "string") db.config.openAt = "";
        if (typeof db.config.latestVersion !== "string") db.config.latestVersion = "0.9.5";
        if (typeof db.config.updateUrl !== "string") db.config.updateUrl = "";
        if (typeof db.config.forceUpdate !== "boolean") db.config.forceUpdate = false;
      }
    }
  } catch (e) {
    console.error("DB load error:", e);
  }
}

function saveDB() {
  try {
    fs.writeFileSync(DATA_FILE, JSON.stringify(db, null, 2));
  } catch (e) {
    console.error("DB save error:", e);
  }
}

loadDB();

function hashPass(pw) {
  return crypto.createHash("sha256").update(String(pw)).digest("hex");
}

function calcLevel(xp) {
  return 1 + Math.floor((xp || 0) / 250);
}

// 5 Sunucu Listesi
const SERVERS = [
  { id: 0, name: "TR-İstanbul #1  •  Rıhtım 7/24", map: 0, maxPlayers: 10, ping: 14 },
  { id: 1, name: "TR-Ankara #2  •  Eski Çarşı", map: 1, maxPlayers: 10, ping: 22 },
  { id: 2, name: "TR-İzmir #3  •  Kıyı Hattı", map: 3, maxPlayers: 10, ping: 28 },
  { id: 3, name: "EU-Frankfurt #1  •  Pro Arena", map: 2, maxPlayers: 10, ping: 46 },
  { id: 4, name: "TR-Mersin #5  •  Özel Oda", map: 6, maxPlayers: 10, ping: 19 }
];

// Aktif WebSocket bağlantıları: Map<ws, { user, serverId }>
const clients = new Map();
let customRooms = [];
let nextRoomId = 100;

function makeInviteCode() {
  const chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  let code = "";
  for (let i = 0; i < 6; i++) code += chars[Math.floor(Math.random() * chars.length)];
  return code;
}

function countInRoom(id) {
  let count = 0;
  for (const info of clients.values()) {
    if (info.serverId === id) count++;
  }
  return count;
}

function sendToUser(usernameKey, payload) {
  const msg = JSON.stringify(payload);
  for (const [ws, info] of clients.entries()) {
    if (info.user === usernameKey && ws.readyState === 1) {
      ws.send(msg);
    }
  }
}

function broadcastAll(payload) {
  const msg = JSON.stringify(payload);
  for (const [ws] of clients.entries()) {
    if (ws.readyState === 1) ws.send(msg);
  }
}

// Sağlık kontrolü (Render)
app.get("/", (req, res) => {
  res.json({ ok: true, game: "Rıhtım FPS", online: clients.size });
});

// Admin Paneli HTML
app.get("/admin", (req, res) => {
  res.sendFile(path.join(__dirname, "admin.html"));
});

// Sunucu Listesi (5 resmi sunucu + oyuncuların açtığı odalar)
app.get("/api/servers", (req, res) => {
  const now = Date.now();
  // 15 dakikadan uzun süredir boş kalan özel odaları temizle
  customRooms = customRooms.filter((r) => countInRoom(r.id) > 0 || now - r.createdAt < 15 * 60 * 1000);
  const all = [...customRooms, ...SERVERS];
  const list = all.map((s) => ({
    ...s,
    players: `${countInRoom(s.id)} / ${s.maxPlayers}`
  }));
  res.json({ servers: list });
});

// Özel Oda Aç (Otomatik Online Listesine Eklenir + Davet Kodu Üretir)
app.post("/api/rooms", (req, res) => {
  if (!db.config.onlineEnabled) {
    return res.status(403).json({ error: "Online mod yönetici tarafından kapatıldı." });
  }
  const name = String(req.body.name || "Özel Oda").trim().slice(0, 32) || "Özel Oda";
  const map = Math.max(0, Math.min(6, Number(req.body.map ?? 0)));
  if (!db.config.enabledMaps.includes(map)) {
    return res.status(403).json({ error: "Bu harita yönetici tarafından kapatıldı." });
  }
  const maxPlayers = [2, 4, 6, 8, 10].includes(Number(req.body.maxPlayers)) ? Number(req.body.maxPlayers) : 10;
  const targetKills = [10, 20, 30, 50].includes(Number(req.body.targetKills)) ? Number(req.body.targetKills) : 30;
  const durationMin = [3, 5, 10, 15].includes(Number(req.body.durationMin)) ? Number(req.body.durationMin) : 5;
  const host = String(req.body.host || "Oyuncu").trim().slice(0, 16);
  const code = makeInviteCode();
  const room = {
    id: nextRoomId++,
    name: `${name}  [${code}]`,
    map,
    maxPlayers,
    targetKills,
    durationSec: durationMin * 60,
    ping: 18,
    host,
    code,
    isCustom: true,
    roundStartAt: Date.now(),
    createdAt: Date.now()
  };
  customRooms.unshift(room);
  if (customRooms.length > 15) customRooms.pop();
  res.json({ ok: true, room: { ...room, players: `0 / ${maxPlayers}` } });
});

// Battle Royale 1km2 Otomatik Eşleştirme Havuzu
const brRooms = [];
let nextBrId = 9000;

app.post("/api/br/matchmake", (req, res) => {
  if (!db.config.onlineEnabled) {
    return res.status(403).json({ error: db.config.closeReason || "Online mod yönetici tarafından kapatıldı." });
  }
  const now = Date.now();
  let room = brRooms.find((r) => r.status === "waiting" && countInRoom(r.id) < 20 && now < r.roundStartAt);
  if (!room) {
    const id = nextBrId++;
    room = {
      id,
      name: `Battle Royale 1km² #${id - 8999}`,
      map: 0,
      maxPlayers: 20,
      zoneSeed: Math.floor(Math.random() * 100000),
      createdAt: now,
      roundStartAt: now + 12000,
      status: "waiting"
    };
    brRooms.unshift(room);
    if (brRooms.length > 10) brRooms.pop();
  }
  res.json({
    ok: true,
    room: {
      id: room.id,
      name: room.name,
      maxPlayers: room.maxPlayers,
      zoneSeed: room.zoneSeed,
      playersCount: countInRoom(room.id),
      countdownSec: Math.max(0, Math.ceil((room.roundStartAt - now) / 1000))
    }
  });
});

app.get("/api/br/status/:id", (req, res) => {
  const id = Number(req.params.id);
  const room = brRooms.find((r) => r.id === id);
  if (!room) return res.status(404).json({ error: "BR odası bulunamadı." });
  const now = Date.now();
  if (now >= room.roundStartAt && room.status === "waiting") room.status = "active";
  const players = [];
  const seen = new Set();
  for (const info of clients.values()) {
    if (info.serverId === id && !seen.has(info.user)) {
      seen.add(info.user);
      players.push(info.name || info.user);
    }
  }
  res.json({
    ok: true,
    id: room.id,
    playersCount: players.length,
    maxPlayers: room.maxPlayers,
    players,
    countdownSec: Math.max(0, Math.ceil((room.roundStartAt - now) / 1000)),
    started: now >= room.roundStartAt,
    zoneSeed: room.zoneSeed
  });
});

function getRoomRoster(roomId) {
  const room = SERVERS.find((s) => s.id === roomId) || customRooms.find((r) => r.id === roomId);
  const maxPlayers = room ? (room.maxPlayers || 10) : 10;
  const maxPerTeam = Math.max(1, Math.floor(maxPlayers / 2));
  const blue = [];
  const red = [];
  const seen = new Set();
  for (const info of clients.values()) {
    if (info.serverId === roomId && !seen.has(info.user)) {
      seen.add(info.user);
      if (info.team === 0) blue.push(info.name || info.user);
      else if (info.team === 1) red.push(info.name || info.user);
    }
  }
  return { blue, red, maxPerTeam, maxPlayers };
}

// Oda Takım Kadrosu (Kim Hangi Takımda + Doluluk)
app.get("/api/rooms/:id/roster", (req, res) => {
  const roomId = Number(req.params.id);
  res.json({ ok: true, ...getRoomRoster(roomId) });
});

// Davet Kodu ile Oda Bul
app.get("/api/rooms/by-code/:code", (req, res) => {
  const code = String(req.params.code || "").trim().toUpperCase();
  const room = customRooms.find((r) => r.code === code);
  if (!room) return res.status(404).json({ error: "Bu davet koduna ait aktif oda bulunamadı." });
  res.json({ ok: true, room: { ...room, players: `${countInRoom(room.id)} / ${room.maxPlayers}` } });
});

// Kayıt Ol
app.post("/api/register", (req, res) => {
  const username = String(req.body.username || "").trim().slice(0, 16);
  const password = String(req.body.password || "");
  const key = username.toLowerCase();

  if (username.length < 3) return res.status(400).json({ error: "Kullanıcı adı en az 3 karakter olmalı." });
  if (password.length < 4) return res.status(400).json({ error: "Şifre en az 4 karakter olmalı." });
  if (db.users[key]) return res.status(409).json({ error: "Bu kullanıcı adı zaten kayıtlı." });

  db.users[key] = {
    name: username,
    passHash: hashPass(password),
    weapon: 0,
    kills: 0,
    deaths: 0,
    matches: 0,
    wins: 0,
    xp: 0,
    banned: false,
    banReason: "",
    inbox: [],
    createdAt: new Date().toISOString(),
    lastSeen: new Date().toISOString()
  };
  saveDB();

  const u = db.users[key];
  res.json({ ok: true, user: publicUser(u) });
});

// Giriş Yap
app.post("/api/login", (req, res) => {
  const username = String(req.body.username || "").trim();
  const password = String(req.body.password || "");
  const key = username.toLowerCase();

  const u = db.users[key];
  if (!u) return res.status(404).json({ error: "Böyle bir hesap bulunamadı." });
  if (u.passHash !== hashPass(password)) return res.status(401).json({ error: "Şifre hatalı." });
  if (u.banned) {
    return res.status(403).json({
      banned: true,
      error: `Hesabınız banlandı: ${u.banReason || "Kural ihlali"}`
    });
  }

  u.lastSeen = new Date().toISOString();
  const unread = u.inbox || [];
  u.inbox = [];
  saveDB();

  res.json({ ok: true, user: publicUser(u), notifications: unread });
});

// İstatistik Güncelleme
app.post("/api/stats", (req, res) => {
  const key = String(req.body.username || "").trim().toLowerCase();
  const u = db.users[key];
  if (!u) return res.status(404).json({ error: "Hesap bulunamadı." });
  if (u.banned) return res.status(403).json({ banned: true, error: `Hesabınız banlandı: ${u.banReason}` });

  u.kills = Number(req.body.kills ?? u.kills);
  u.deaths = Number(req.body.deaths ?? u.deaths);
  u.matches = Number(req.body.matches ?? u.matches);
  u.wins = Number(req.body.wins ?? u.wins);
  u.xp = Number(req.body.xp ?? u.xp);
  u.weapon = Number(req.body.weapon ?? u.weapon);
  u.lastSeen = new Date().toISOString();
  saveDB();

  res.json({ ok: true, user: publicUser(u) });
});

function publicUser(u) {
  return {
    name: u.name,
    weapon: u.weapon,
    kills: u.kills,
    deaths: u.deaths,
    matches: u.matches,
    wins: u.wins,
    xp: u.xp,
    level: calcLevel(u.xp)
  };
}

// Admin Giriş (Kullanıcı Adı + Şifre)
app.post("/api/admin/login", (req, res) => {
  const user = String(req.body.username || "").trim().toLowerCase();
  const pass = String(req.body.password || "");
  if (user !== ADMIN_USER || pass !== ADMIN_KEY) {
    return res.status(401).json({ error: "Kullanıcı adı veya şifre hatalı." });
  }
  res.json({ ok: true, token: ADMIN_KEY, admin: user });
});

// Admin Yetki Kontrolü
function requireAdmin(req, res, next) {
  const key = req.headers["x-admin-key"] || req.query.key;
  if (key !== ADMIN_KEY) return res.status(401).json({ error: "Yetkisiz erişim (ADMIN_KEY hatalı)." });
  next();
}

// Şikayet Gönder
app.post("/api/report", (req, res) => {
  const reporter = String(req.body.reporter || "Misafir").trim().slice(0, 16);
  const target = String(req.body.target || "").trim().slice(0, 16);
  const reason = String(req.body.reason || "Kural ihlali").trim().slice(0, 80);
  const map = String(req.body.map || "Bilinmiyor").trim().slice(0, 24);
  if (!target) return res.status(400).json({ error: "Şikayet edilen oyuncu belirtilmeli." });
  const rep = {
    id: Date.now(),
    reporter,
    target,
    reason,
    map,
    createdAt: new Date().toISOString()
  };
  db.reports.unshift(rep);
  if (db.reports.length > 100) db.reports.pop();
  saveDB();
  res.json({ ok: true, report: rep });
});

// Admin: Şikayetleri Listele
app.get("/api/admin/reports", requireAdmin, (req, res) => {
  res.json({ reports: db.reports || [] });
});

// Admin: Şikayetleri Temizle
app.post("/api/admin/reports/clear", requireAdmin, (req, res) => {
  db.reports = [];
  saveDB();
  res.json({ ok: true, message: "Tüm şikayetler temizlendi." });
});

// Admin: Tüm Kullanıcıları Listele (Kayıtlı + Anlık Bağlı Oyuncular)
app.get("/api/admin/users", requireAdmin, (req, res) => {
  const onlineMap = new Map();
  for (const info of clients.values()) {
    if (info.user) onlineMap.set(info.user, info);
  }
  const seen = new Set();
  const list = Object.entries(db.users).map(([key, u]) => {
    seen.add(key);
    return {
      key,
      name: u.name,
      level: calcLevel(u.xp),
      kills: u.kills,
      deaths: u.deaths,
      kd: (u.kills / Math.max(1, u.deaths)).toFixed(2),
      matches: u.matches,
      wins: u.wins,
      banned: !!u.banned,
      banReason: u.banReason || "",
      online: onlineMap.has(key),
      lastSeen: u.lastSeen
    };
  });
  for (const [key, info] of onlineMap.entries()) {
    if (!seen.has(key)) {
      list.unshift({
        key,
        name: info.name || key,
        level: 1,
        kills: 0,
        deaths: 0,
        kd: "0.00",
        matches: 0,
        wins: 0,
        banned: false,
        banReason: "",
        online: true,
        lastSeen: new Date().toISOString()
      });
    }
  }
  list.sort((a, b) => Number(b.online) - Number(a.online));
  res.json({ users: list });
});

// Admin: Banla
app.post("/api/admin/ban", requireAdmin, (req, res) => {
  const key = String(req.body.username || "").trim().toLowerCase();
  const reason = String(req.body.reason || "Kural ihlali").trim();
  const u = db.users[key];
  if (!u) return res.status(404).json({ error: "Kullanıcı bulunamadı." });

  u.banned = true;
  u.banReason = reason;
  saveDB();

  // Çevrimiçiyse anında oyundan at
  sendToUser(key, { type: "banned", reason });
  for (const [ws, info] of clients.entries()) {
    if (info.user === key) ws.close(4003, reason);
  }
  res.json({ ok: true, message: `${u.name} banlandı.` });
});

// Ana menü güncelleme kutuları + sunucu ayarları (herkese açık)
app.get("/api/updates", (_req, res) => {
  res.json({
    updates: db.updates || DEFAULT_UPDATES,
    config: db.config || DEFAULT_CONFIG
  });
});

app.get("/api/config", (_req, res) => {
  res.json({ config: db.config || DEFAULT_CONFIG });
});

// Admin: Online mod & harita açma/kapama
app.post("/api/admin/config", requireAdmin, (req, res) => {
  const onlineEnabled = Boolean(req.body && req.body.onlineEnabled);
  const rawMaps = req.body && Array.isArray(req.body.enabledMaps) ? req.body.enabledMaps : [0, 1, 2, 3, 4, 5, 6];
  const enabledMaps = [...new Set(rawMaps.map(Number).filter((n) => Number.isInteger(n) && n >= 0 && n <= 6))];
  const closeReason = String((req.body && req.body.closeReason) || "").trim().slice(0, 140);
  const openAt = String((req.body && req.body.openAt) || "").trim().slice(0, 60);
  const latestVersion = String((req.body && req.body.latestVersion) || "0.9.5").trim().slice(0, 20);
  const updateUrl = String((req.body && req.body.updateUrl) || "").trim().slice(0, 300);
  const forceUpdate = Boolean(req.body && req.body.forceUpdate);
  db.config = { onlineEnabled, enabledMaps, closeReason, openAt, latestVersion, updateUrl, forceUpdate };
  saveDB();
  res.json({ ok: true, message: "Sunucu ve harita ayarları kaydedildi.", config: db.config });
});

// Admin: Ana menü güncelleme kutularını kaydet
app.post("/api/admin/updates", requireAdmin, (req, res) => {
  const incoming = req.body && Array.isArray(req.body.updates) ? req.body.updates : null;
  if (!incoming || incoming.length < 2) {
    return res.status(400).json({ error: "2 adet kutu verisi gerekli." });
  }
  db.updates = [0, 1].map((i) => {
    const src = incoming[i] || {};
    const def = DEFAULT_UPDATES[i];
    const rawItems = Array.isArray(src.items) ? src.items : def.items;
    return {
      tag: String(src.tag || def.tag).trim().slice(0, 40),
      title: String(src.title || def.title).trim().slice(0, 40),
      col: String(src.col || def.col).replace(/[^0-9a-fA-F]/g, "").slice(0, 6) || def.col,
      foot: String(src.foot || def.foot).trim().slice(0, 40),
      items: [0, 1, 2, 3].map((k) => String(rawItems[k] ?? "").trim().slice(0, 80)).filter(Boolean)
    };
  });
  saveDB();
  res.json({ ok: true, message: "Ana menü güncelleme kutuları kaydedildi.", updates: db.updates });
});

// Admin: Ban Kaldır
app.post("/api/admin/unban", requireAdmin, (req, res) => {
  const key = String(req.body.username || "").trim().toLowerCase();
  const u = db.users[key];
  if (!u) return res.status(404).json({ error: "Kullanıcı bulunamadı." });

  u.banned = false;
  u.banReason = "";
  saveDB();
  res.json({ ok: true, message: `${u.name} banı kaldırıldı.` });
});

// Admin: Kullanıcı Sil
app.post("/api/admin/delete", requireAdmin, (req, res) => {
  const key = String(req.body.username || "").trim().toLowerCase();
  const u = db.users[key];
  if (!u) return res.status(404).json({ error: "Kullanıcı bulunamadı." });

  const name = u.name;
  delete db.users[key];
  saveDB();

  sendToUser(key, { type: "banned", reason: "Hesabınız admin tarafından silindi." });
  for (const [ws, info] of clients.entries()) {
    if (info.user === key) ws.close(4004, "Deleted");
  }
  res.json({ ok: true, message: `${name} hesabı kalıcı olarak silindi.` });
});

// Admin: Bildirim Gönder (Herkese veya Tek Kullanıcıya)
app.post("/api/admin/notify", requireAdmin, (req, res) => {
  const target = String(req.body.target || "all").trim().toLowerCase();
  const title = String(req.body.title || "SİSTEM BİLDİRİMİ").trim();
  const message = String(req.body.message || "").trim();
  if (!message) return res.status(400).json({ error: "Bildirim mesajı boş olamaz." });

  const payload = { type: "notification", title, message, at: new Date().toISOString() };

  if (target === "all") {
    broadcastAll(payload);
    // Çevrimdışı kullanıcılara da kutuya bırak
    for (const u of Object.values(db.users)) {
      if (!u.banned) {
        u.inbox = u.inbox || [];
        u.inbox.push({ title, message });
        if (u.inbox.length > 10) u.inbox.shift();
      }
    }
    saveDB();
    return res.json({ ok: true, message: "Tüm oyunculara bildirim gönderildi." });
  }

  const u = db.users[target];
  if (!u) return res.status(404).json({ error: "Hedef kullanıcı bulunamadı." });

  let deliveredOnline = false;
  for (const [ws, info] of clients.entries()) {
    if (info.user === target && ws.readyState === 1) {
      ws.send(JSON.stringify(payload));
      deliveredOnline = true;
    }
  }
  if (!deliveredOnline) {
    u.inbox = u.inbox || [];
    u.inbox.push({ title, message });
    saveDB();
  }
  res.json({ ok: true, message: `${u.name} kullanıcısına bildirim gönderildi.` });
});

// Admin: Kullanıcı Trol / Şaka Komutları
app.post("/api/admin/troll", requireAdmin, (req, res) => {
  const target = String(req.body.username || "").trim().toLowerCase();
  const action = String(req.body.action || "").trim();
  if (!target || !action) return res.status(400).json({ error: "Kullanıcı ve işlem gerekli." });

  if (action === "reset_kd") {
    if (target === "all") {
      for (const u of Object.values(db.users)) { u.kills = 0; u.deaths = 0; }
    } else if (db.users[target]) {
      db.users[target].kills = 0;
      db.users[target].deaths = 0;
    }
    saveDB();
  }

  const payload = { type: "troll", action };
  if (target === "all") {
    broadcastAll(payload);
    return res.json({ ok: true, message: `Tüm oyunculara '${action}' uygulandı.` });
  }
  sendToUser(target, payload);
  res.json({ ok: true, message: `${target} kullanıcısına '${action}' uygulandı.` });
});

// HTTP + WebSocket Sunucusu
const server = http.createServer(app);
const wss = new WebSocketServer({ server });

wss.on("connection", (ws, req) => {
  const url = new URL(req.url, `http://${req.headers.host}`);
  const userKey = (url.searchParams.get("user") || "").trim().toLowerCase();
  const displayName = (url.searchParams.get("name") || "").trim().slice(0, 16) || db.users[userKey]?.name || userKey || "Misafir";
  const serverId = Number(url.searchParams.get("server") ?? -1);
  const teamParam = url.searchParams.has("team") ? Number(url.searchParams.get("team")) : -1;

  if (userKey && db.users[userKey]?.banned) {
    ws.send(JSON.stringify({ type: "banned", reason: db.users[userKey].banReason }));
    ws.close(4003, "Banned");
    return;
  }

  // Aynı kullanıcı aynı odaya tekrar bağlanırsa eski soketi temizle (çift görünmesin)
  if (userKey && serverId >= 0) {
    for (const [oldWs, oldInfo] of clients.entries()) {
      if (oldInfo.user === userKey && oldInfo.serverId === serverId) {
        clients.delete(oldWs);
        try { oldWs.close(4000, "Reconnected"); } catch (_) {}
      }
    }
  }

  clients.set(ws, { user: userKey, name: displayName, serverId, team: teamParam });

  if (serverId >= 0) {
    const joinMsg = JSON.stringify({ type: "room_event", action: "join", user: userKey, name: displayName });
    for (const [other, info] of clients.entries()) {
      if (other !== ws && info.serverId === serverId && other.readyState === 1) {
        other.send(joinMsg);
      }
    }
  }

  if (serverId >= 0) {
    const isBR = serverId >= 9000;
    const room = isBR
      ? brRooms.find((r) => r.id === serverId)
      : (SERVERS.find((s) => s.id === serverId) || customRooms.find((r) => r.id === serverId));
    if (room) {
      const now = Date.now();
      const dur = room.durationSec || (isBR ? 420 : 300);
      if (!isBR && (!room.roundStartAt || countInRoom(serverId) <= 1 || now - room.roundStartAt > (dur + 20) * 1000)) {
        room.roundStartAt = now;
      }
      ws.send(JSON.stringify({
        type: "room_sync",
        now,
        roundStartAt: room.roundStartAt,
        maxPlayers: room.maxPlayers || (isBR ? 20 : 10),
        targetKills: room.targetKills || 30,
        durationSec: dur,
        isBR,
        zoneSeed: room.zoneSeed || 1337
      }));
    }
  }

  ws.on("message", (raw) => {
    try {
      const data = JSON.parse(raw.toString());
      const sender = clients.get(ws);
      if (!sender) return;
      if (data.type === "ping") {
        if (ws.readyState === 1) ws.send(JSON.stringify({ type: "pong", t: data.t }));
        return;
      }
      // Aynı sunucudaki diğer oyunculara Multiplayer paketini aktar
      if (data.type === "relay" && sender.serverId >= 0) {
        const out = JSON.stringify({ ...data, from: sender.user });
        for (const [other, info] of clients.entries()) {
          if (other !== ws && info.serverId === sender.serverId && other.readyState === 1) {
            other.send(out);
          }
        }
      }
    } catch (_) {}
  });

  ws.on("close", () => {
    const info = clients.get(ws);
    clients.delete(ws);
    if (info && info.serverId >= 0) {
      const leaveMsg = JSON.stringify({ type: "room_event", action: "leave", user: info.user, name: info.name });
      for (const [other, oinfo] of clients.entries()) {
        if (oinfo.serverId === info.serverId && other.readyState === 1) {
          other.send(leaveMsg);
        }
      }
    }
  });
});

server.listen(PORT, () => {
  console.log(`Rıhtım FPS Server çalışıyor: http://localhost:${PORT}`);
});
