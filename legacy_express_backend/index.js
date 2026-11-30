// Nextopia Salon API — Express + MySQL, deployable to Vercel.
// Matches the endpoints the Flutter app calls (see README.md).
require('dotenv').config();
const express = require('express');
const cors = require('cors');
const mysql = require('mysql2/promise');

const app = express();
app.use(cors());
app.use(express.json());

const db = mysql.createPool({
  host: process.env.DB_HOST,
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME,
  dateStrings: true, // return DATE as 'YYYY-MM-DD' instead of a JS Date
  ssl: process.env.DB_SSL === 'true' ? { rejectUnauthorized: true } : undefined,
  waitForConnections: true,
  connectionLimit: 5,
});

// Wrap async routes so errors become a JSON 500 instead of crashing.
const wrap = (fn) => (req, res) =>
  fn(req, res).catch((err) => {
    console.error(err);
    res.status(500).json({ message: err.message });
  });

// Build "UPDATE table SET a=?, b=? WHERE id=?" from only the fields sent.
async function partialUpdate(table, allowed, body) {
  const fields = allowed.filter((f) => body[f] !== undefined);
  if (!body.id || fields.length === 0) return false;
  const sql = `UPDATE ${table} SET ${fields.map((f) => `${f} = ?`).join(', ')} WHERE id = ?`;
  const [result] = await db.query(sql, [...fields.map((f) => body[f]), body.id]);
  return result.affectedRows > 0;
}

app.get('/', (req, res) => res.json({ message: 'Nextopia Salon API is running' }));

// ---------------------------------------------------------------- auth
app.post('/login', wrap(async (req, res) => {
  const { email, password } = req.body;
  const [rows] = await db.query(
    'SELECT id, fname, lname, email, phone, role FROM users WHERE email = ? AND password = ?',
    [String(email || '').toLowerCase(), password]
  );
  if (rows.length === 0) return res.status(401).json({ message: 'Incorrect email or password' });
  res.json(rows[0]);
}));

app.post('/users', wrap(async (req, res) => {
  const { fname, lname, email, password, phone } = req.body;
  const cleanEmail = String(email || '').toLowerCase();
  const [exists] = await db.query('SELECT id FROM users WHERE email = ?', [cleanEmail]);
  if (exists.length > 0) return res.status(409).json({ message: 'This email is already registered' });
  const [result] = await db.query(
    'INSERT INTO users (fname, lname, email, password, phone, role) VALUES (?, ?, ?, ?, ?, "customer")',
    [fname, lname, cleanEmail, password, phone || '']
  );
  res.status(201).json({ id: result.insertId, fname, lname, email: cleanEmail, phone: phone || '', role: 'customer' });
}));

app.put('/users', wrap(async (req, res) => {
  const ok = await partialUpdate('users', ['fname', 'lname', 'phone'], req.body);
  if (!ok) return res.status(404).json({ message: 'Not found' });
  const [rows] = await db.query('SELECT id, fname, lname, email, phone, role FROM users WHERE id = ?', [req.body.id]);
  res.json(rows[0]);
}));

// ------------------------------------------- generic CRUD (stylists, services)
function crud(table, fields) {
  app.get(`/${table}`, wrap(async (req, res) => {
    const [rows] = await db.query(`SELECT * FROM ${table} ORDER BY id`);
    res.json(rows);
  }));

  app.get(`/${table}/:id`, wrap(async (req, res) => {
    const [rows] = await db.query(`SELECT * FROM ${table} WHERE id = ?`, [req.params.id]);
    if (rows.length === 0) return res.status(404).json({ message: 'Not found' });
    res.json(rows[0]);
  }));

  app.post(`/${table}`, wrap(async (req, res) => {
    const values = fields.map((f) => req.body[f] ?? null);
    const [result] = await db.query(
      `INSERT INTO ${table} (${fields.join(', ')}) VALUES (${fields.map(() => '?').join(', ')})`,
      values
    );
    res.status(201).json({ id: result.insertId, ...req.body });
  }));

  app.put(`/${table}`, wrap(async (req, res) => {
    const ok = await partialUpdate(table, fields, req.body);
    if (!ok) return res.status(404).json({ message: 'Not found' });
    res.json({ message: 'Updated', ...req.body });
  }));

  app.delete(`/${table}`, wrap(async (req, res) => {
    const [result] = await db.query(`DELETE FROM ${table} WHERE id = ?`, [req.body.id]);
    if (result.affectedRows === 0) return res.status(404).json({ message: 'Not found' });
    res.json({ message: 'Deleted' });
  }));
}

crud('stylists', ['name', 'specialty', 'bio', 'avatar', 'rating', 'experience_years']);
crud('services', ['name', 'description', 'price', 'duration_minutes']);

// ---------------------------------------------------------------- bookings
const BOOKING_SELECT = `
  SELECT b.*, s.name AS stylist_name, sv.name AS service_name, sv.price,
         CONCAT(u.fname, ' ', u.lname) AS customer_name
  FROM bookings b
  LEFT JOIN stylists s ON s.id = b.stylist_id
  LEFT JOIN services sv ON sv.id = b.service_id
  LEFT JOIN users u ON u.id = b.user_id`;

async function slotTaken({ stylist_id, date, time }, ignoreId = 0) {
  const [rows] = await db.query(
    `SELECT id FROM bookings WHERE stylist_id = ? AND date = ? AND time = ?
     AND status <> 'cancelled' AND id <> ?`,
    [stylist_id, date, time, ignoreId]
  );
  return rows.length > 0;
}
const SLOT_MSG = 'That stylist is already booked at this time. Please pick another slot.';

app.get('/bookings', wrap(async (req, res) => {
  let sql = BOOKING_SELECT;
  const params = [];
  if (req.query.user_id) {
    sql += ' WHERE b.user_id = ?';
    params.push(req.query.user_id);
  }
  sql += ' ORDER BY b.date DESC, b.time DESC';
  const [rows] = await db.query(sql, params);
  res.json(rows);
}));

app.get('/bookings/:id', wrap(async (req, res) => {
  const [rows] = await db.query(`${BOOKING_SELECT} WHERE b.id = ?`, [req.params.id]);
  if (rows.length === 0) return res.status(404).json({ message: 'Not found' });
  res.json(rows[0]);
}));

app.post('/bookings', wrap(async (req, res) => {
  const { user_id, stylist_id, service_id, date, time, note } = req.body;
  if (await slotTaken(req.body)) return res.status(409).json({ message: SLOT_MSG });
  const [result] = await db.query(
    'INSERT INTO bookings (user_id, stylist_id, service_id, date, time, status, note) VALUES (?, ?, ?, ?, ?, "pending", ?)',
    [user_id, stylist_id, service_id, date, time, note || '']
  );
  res.status(201).json({ id: result.insertId, ...req.body, status: 'pending' });
}));

app.put('/bookings', wrap(async (req, res) => {
  const [current] = await db.query('SELECT * FROM bookings WHERE id = ?', [req.body.id]);
  if (current.length === 0) return res.status(404).json({ message: 'Not found' });
  const merged = { ...current[0], ...req.body };
  if (merged.status !== 'cancelled' && (await slotTaken(merged, merged.id))) {
    return res.status(409).json({ message: SLOT_MSG });
  }
  await partialUpdate('bookings', ['stylist_id', 'service_id', 'date', 'time', 'status', 'note'], req.body);
  res.json({ message: 'Updated' });
}));

app.delete('/bookings', wrap(async (req, res) => {
  const [result] = await db.query('DELETE FROM bookings WHERE id = ?', [req.body.id]);
  if (result.affectedRows === 0) return res.status(404).json({ message: 'Not found' });
  res.json({ message: 'Deleted' });
}));

// Local: `node index.js`. On Vercel the exported app is used instead.
if (require.main === module) {
  const port = process.env.PORT || 3000;
  app.listen(port, () => console.log(`API running on http://localhost:${port}`));
}
module.exports = app;
