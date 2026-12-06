const functions = require("firebase-functions");
const admin = require("firebase-admin");
const express = require("express");
const cors = require("cors");
const nodemailer = require("nodemailer");
const bcrypt = require("bcryptjs");
const crypto = require("crypto");

admin.initializeApp();
const db = admin.firestore();

const app = express();
app.use(cors({ origin: true }));
app.use(express.json());

// ===== CONFIG (set with: firebase functions:config:set mail.host=... mail.port=... mail.user=... mail.pass=... mail.from=... ) =====
function mailConfig() {
  const cfg = functions.config().mail || {};
  return {
    host: cfg.host || process.env.MAIL_HOST,
    port: Number(cfg.port || process.env.MAIL_PORT || 587),
    user: cfg.user || process.env.MAIL_USER,
    pass: cfg.pass || process.env.MAIL_PASS,
    from: cfg.from || process.env.MAIL_FROM || cfg.user || process.env.MAIL_USER,
  };
}

function transporter() {
  const m = mailConfig();
  return nodemailer.createTransport({
    host: m.host,
    port: m.port,
    secure: m.port === 465,
    auth: { user: m.user, pass: m.pass },
  });
}

function genCode() {
  return String(crypto.randomInt(0, 1000000)).padStart(6, "0");
}
function normEmail(e) { return String(e || "").trim().toLowerCase(); }
function now() { return Date.now(); }

async function sendCodeEmail(email, name, code) {
  const m = mailConfig();
  const t = transporter();
  await t.sendMail({
    from: `Mon Campus FST <${m.from}>`,
    to: email,
    subject: "Votre code de vérification Mon Campus",
    text: `Bonjour ${name || ""},\n\nVotre code de vérification Mon Campus est : ${code}\n\nCe code expire dans 10 minutes.\nSi vous n'êtes pas à l'origine de cette demande, ignorez cet email.`,
    html: `<p>Bonjour <b>${(name||"").replace(/</g,"&lt;")}</b>,</p>
           <p>Votre code de vérification <b>Mon Campus</b> est :</p>
           <p style="font-size:28px;letter-spacing:4px"><b>${code}</b></p>
           <p>Ce code expire dans <b>10 minutes</b>.</p>
           <p style="color:#666">Si vous n'êtes pas à l'origine de cette demande, ignorez cet email.</p>`,
  });
}

function publicUser(doc) {
  const d = doc.data ? doc.data() : doc;
  return {
    name: d.name, email: d.email, role: d.role,
    groupId: d.groupId || "", groupName: d.groupName || "",
    clubId: d.clubId || "", clubName: d.clubName || "", clubLogoAsset: d.clubLogoAsset || "",
    deviceId: d.deviceId || "", emailVerified: !!d.emailVerified,
  };
}

// POST /auth/register-start
app.post("/auth/register-start", async (req, res) => {
  try {
    const { name, email, password, role, groupId, groupName, deviceId } = req.body || {};
    const mail = normEmail(email);
    if (!mail || !mail.includes("@") || !password || String(password).length < 6) {
      return res.status(400).json({ ok: false, error: "Données invalides." });
    }
    const existing = await db.collection("users").doc(mail).get();
    if (existing.exists) return res.status(409).json({ ok: false, error: "Un compte existe déjà avec cet email." });

    const code = genCode();
    const passwordHash = await bcrypt.hash(String(password), 10);
    await db.collection("pendingRegs").doc(mail).set({
      name: String(name || "").trim(),
      email: mail,
      passwordHash,
      role: role || "student",
      groupId: groupId || "",
      groupName: groupName || "",
      deviceId: deviceId || "",
      code,
      expiresAt: now() + 10 * 60 * 1000,
      attempts: 0,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    await sendCodeEmail(mail, name, code);
    return res.json({ ok: true });
  } catch (e) {
    console.error(e);
    return res.status(500).json({ ok: false, error: "Erreur serveur: " + e.message });
  }
});

// POST /auth/resend-code
app.post("/auth/resend-code", async (req, res) => {
  try {
    const mail = normEmail((req.body || {}).email);
    const ref = db.collection("pendingRegs").doc(mail);
    const snap = await ref.get();
    if (!snap.exists) return res.status(404).json({ ok: false, error: "Aucune inscription en attente." });
    const d = snap.data();
    const code = genCode();
    await ref.update({ code, expiresAt: now() + 10 * 60 * 1000, attempts: 0 });
    await sendCodeEmail(mail, d.name, code);
    return res.json({ ok: true });
  } catch (e) {
    console.error(e);
    return res.status(500).json({ ok: false, error: "Erreur serveur: " + e.message });
  }
});

// POST /auth/confirm-registration
app.post("/auth/confirm-registration", async (req, res) => {
  try {
    const mail = normEmail((req.body || {}).email);
    const code = String((req.body || {}).code || "").trim();
    const deviceId = String((req.body || {}).deviceId || "");
    const ref = db.collection("pendingRegs").doc(mail);
    const snap = await ref.get();
    if (!snap.exists) return res.status(404).json({ ok: false, error: "Aucune inscription en attente." });
    const d = snap.data();
    if (now() > (d.expiresAt || 0)) return res.status(400).json({ ok: false, error: "Le code a expiré. Renvoyez un nouveau code." });
    if ((d.attempts || 0) >= 5) return res.status(429).json({ ok: false, error: "Trop de tentatives. Renvoyez un nouveau code." });
    if (String(d.code) !== code) {
      await ref.update({ attempts: (d.attempts || 0) + 1 });
      return res.status(400).json({ ok: false, error: "Code incorrect." });
    }
    const existing = await db.collection("users").doc(mail).get();
    if (existing.exists) { await ref.delete(); return res.status(409).json({ ok: false, error: "Un compte existe déjà avec cet email." }); }

    const user = {
      name: d.name, email: mail, passwordHash: d.passwordHash, role: d.role,
      groupId: d.groupId || "", groupName: d.groupName || "",
      clubId: "", clubName: "", clubLogoAsset: "",
      deviceId: deviceId || d.deviceId || "",
      emailVerified: true,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    };
    await db.collection("users").doc(mail).set(user);
    await ref.delete();
    return res.json({ ok: true, user: publicUser(user) });
  } catch (e) {
    console.error(e);
    return res.status(500).json({ ok: false, error: "Erreur serveur: " + e.message });
  }
});

// POST /auth/login
app.post("/auth/login", async (req, res) => {
  try {
    const mail = normEmail((req.body || {}).email);
    const password = String((req.body || {}).password || "");
    const role = String((req.body || {}).role || "");
    const deviceId = String((req.body || {}).deviceId || "");
    const snap = await db.collection("users").doc(mail).get();
    if (!snap.exists) return res.status(401).json({ ok: false, error: "Email, mot de passe ou type de compte incorrect." });
    const d = snap.data();
    if (role && d.role !== role) return res.status(401).json({ ok: false, error: "Email, mot de passe ou type de compte incorrect." });
    const passOk = await bcrypt.compare(password, d.passwordHash || "");
    if (!passOk) return res.status(401).json({ ok: false, error: "Email, mot de passe ou type de compte incorrect." });
    if (!d.emailVerified) return res.status(403).json({ ok: false, error: "Email non vérifié." });

    // Device binding (optional) - controlled by client policy; server can enforce by storing deviceId.
    // Here: if an account has a bound deviceId, enforce it. If not, bind on first login.
    const bindToSingleDevice = (functions.config().auth || {}).bind_single_device === "true";
    let bound = d.deviceId || "";
    if (bindToSingleDevice) {
      if (!bound && deviceId) { bound = deviceId; await snap.ref.update({ deviceId: bound }); }
      else if (bound && deviceId && bound !== deviceId) {
        return res.status(403).json({ ok: false, error: "Ce compte est déjà activé sur un autre appareil." });
      }
    } else {
      if (!bound && deviceId) { await snap.ref.update({ deviceId }); d.deviceId = deviceId; }
    }
    return res.json({ ok: true, user: publicUser(d) });
  } catch (e) {
    console.error(e);
    return res.status(500).json({ ok: false, error: "Erreur serveur: " + e.message });
  }
});

exports.api = functions.https.onRequest(app);
