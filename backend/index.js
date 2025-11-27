require('dotenv').config();
const express = require('express');
const Razorpay = require('razorpay');
const crypto = require('crypto');
const bodyParser = require('body-parser');
const cors = require('cors');
// optional: DB client (mysql example)
const mysql = require('mysql2/promise');

const app = express();
app.use(cors());

// IMPORTANT: For webhook verification we need rawBody. So we use bodyParser with verify.
app.use(bodyParser.json({
  verify: (req, res, buf) => {
    req.rawBody = buf.toString();
  }
}));

const PORT = process.env.PORT || 5000;

const razorpay = new Razorpay({
  key_id: process.env.RZP_KEY_ID,
  key_secret: process.env.RZP_KEY_SECRET
});

// Simple DB pool (mysql). Adapt to your DB.
const pool = mysql.createPool({
  host: process.env.DB_HOST,
  user: process.env.DB_USER,
  password: process.env.DB_PASS,
  database: process.env.DB_NAME,
  waitForConnections: true,
  connectionLimit: 10
});

/**
 * Create an order
 * POST body expected:
 * {
 *   amount: 1000, // rupees or base unit? amount must be in paise (INR) for Razorpay -> 1000 => ₹10.00
 *   currency: "INR",
 *   receipt: "receipt#1",
 *   notes: { tripId: '123', userId: 'abc' }
 * }
 */
app.post('/api/payments/create-order', async (req, res) => {
  try {
    const { amount, currency = 'INR', receipt, notes } = req.body;
    if (!amount) return res.status(400).json({ error: 'amount required (in paise)' });

    const options = {
      amount: parseInt(amount, 10),
      currency,
      receipt: receipt || `receipt_${Date.now()}`,
      payment_capture: 1, // auto capture (1) or manual (0)
      notes: notes || {}
    };

    const order = await razorpay.orders.create(options);

    // Save a local payment record (status = created)
    const conn = await pool.getConnection();
    await conn.execute(
      `INSERT INTO payments (order_id, amount, currency, receipt, status, notes, created_at)
       VALUES (?, ?, ?, ?, ?, ?, NOW())`,
      [order.id, order.amount, order.currency, order.receipt, 'created', JSON.stringify(order.notes)]
    );
    conn.release();

    res.json(order);
  } catch (err) {
    console.error('create-order err', err);
    res.status(500).json({ error: 'Server error', details: err.message });
  }
});

/**
 * Webhook endpoint to receive events from Razorpay
 * Configure webhook URL and secret in Razorpay dashboard.
 */
app.post('/api/payments/webhook', async (req, res) => {
  const signature = req.headers['x-razorpay-signature'];
  const webhookSecret = process.env.RZP_WEBHOOK_SECRET;

  try {
    // verify signature
    const generatedSig = crypto
      .createHmac('sha256', webhookSecret)
      .update(req.rawBody)
      .digest('hex');

    if (generatedSig !== signature) {
      console.warn('Invalid webhook signature', generatedSig, signature);
      return res.status(400).send('Invalid signature');
    }

    const event = req.body;
    // Example: handle payment.captured or order.paid
    if (event.event === 'payment.captured' || event.event === 'order.paid') {
      const payload = event.payload;
      // Extract order_id and payment details safely
      const paymentEntity = payload.payment ? payload.payment.entity : null;
      const orderId = paymentEntity ? paymentEntity.order_id : (payload.order && payload.order.entity && payload.order.entity.id);

      // update DB
      if (orderId) {
        const conn = await pool.getConnection();
        await conn.execute(
          `UPDATE payments SET status = ?, payment_id = ?, gateway_response = ?, updated_at = NOW()
           WHERE order_id = ?`,
          ['paid', paymentEntity && paymentEntity.id ? paymentEntity.id : null, JSON.stringify(event), orderId]
        );

        // Also update booking/trip table as paid: add application-specific logic here
        // e.g., update bookings set paid = 1 where id = ?
        conn.release();
      }
    }

    // respond 200 quickly
    res.json({ ok: true });
  } catch (err) {
    console.error('webhook err', err);
    res.status(500).send('Server error');
  }
});

app.listen(PORT, () => {
  console.log(`Payments backend listening on ${PORT}`);
});
