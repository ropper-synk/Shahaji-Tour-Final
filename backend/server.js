const express = require('express');
const mysql = require('mysql2/promise');
const cors = require('cors');
const bodyParser = require('body-parser');
const config = require('./config');

const app = express();

// Middleware
app.use(cors());
app.use(bodyParser.json());
app.use(bodyParser.urlencoded({ extended: true }));

// Create MySQL connection pool
const pool = mysql.createPool(config.db);

// Test database connection
pool.getConnection()
  .then(connection => {
    console.log('✅ Connected to MariaDB database successfully!');
    connection.release();
  })
  .catch(err => {
    console.error('❌ Error connecting to MariaDB:', err.message);
  });

// ============================================
// HEALTH CHECK
// ============================================
app.get('/', (req, res) => {
  res.json({
    status: 'success',
    message: 'BookMyCar API Server is running',
    version: '1.0.0'
  });
});

app.get('/health', async (req, res) => {
  try {
    const connection = await pool.getConnection();
    await connection.ping();
    connection.release();
    res.json({ status: 'success', message: 'Database connection healthy' });
  } catch (error) {
    res.status(500).json({ status: 'error', message: error.message });
  }
});

// ============================================
// CLIENT ROUTES
// ============================================

// Register new client
app.post('/api/clients/register', async (req, res) => {
  try {
    const { name, email, phone, address, password } = req.body;

    if (!name || !email || !phone || !address || !password) {
      return res.status(400).json({
        success: false,
        message: 'All fields are required'
      });
    }

    const emailLower = email.toLowerCase();

    // Check if email already exists
    const [existingClients] = await pool.execute(
      'SELECT COUNT(*) as count FROM Clients WHERE email = ?',
      [emailLower]
    );

    if (existingClients[0].count > 0) {
      return res.status(409).json({
        success: false,
        message: 'Email already exists!'
      });
    }

    // Insert new client
    const [result] = await pool.execute(
      'INSERT INTO Clients (name, email, phone, address, password) VALUES (?, ?, ?, ?, ?)',
      [name, emailLower, phone, address, password]
    );

    console.log(`✅ Client registered: ${emailLower}`);

    res.status(201).json({
      success: true,
      message: 'Account created and stored in database!',
      clientId: result.insertId
    });

  } catch (error) {
    console.error('❌ Error registering client:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Login client
app.post('/api/clients/login', async (req, res) => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return res.status(400).json({
        success: false,
        message: 'Email and password are required'
      });
    }

    const emailLower = email.toLowerCase();

    const [clients] = await pool.execute(
      'SELECT * FROM Clients WHERE email = ? AND password = ?',
      [emailLower, password]
    );

    if (clients.length === 0) {
      console.log(`❌ Login failed for: ${emailLower}`);
      return res.status(401).json({
        success: false,
        message: 'Invalid email or password'
      });
    }

    const client = clients[0];
    console.log(`✅ Login successful for: ${emailLower}`);

    res.json({
      success: true,
      client: {
        id: client.id,
        name: client.name,
        email: client.email,
        phone: client.phone,
        address: client.address
      }
    });

  } catch (error) {
    console.error('❌ Error logging in:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Get total clients count
app.get('/api/clients/total', async (req, res) => {
  try {
    const [result] = await pool.execute('SELECT COUNT(*) as total FROM Clients');
    res.json({
      success: true,
      total: result[0].total
    });
  } catch (error) {
    console.error('❌ Error getting total clients:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message,
      total: 0
    });
  }
});

// ============================================
// ROUTE ROUTES (Bus/Travel Routes)
// ============================================

// Add new route
app.post('/api/routes', async (req, res) => {
  try {
    const { from, to, price, duration, timings, stops, seater_price, sleeper_price } = req.body;

    if (!from || !to || !price || !duration || !timings) {
      return res.status(400).json({
        success: false,
        message: 'All fields (from, to, price, duration, timings) are required'
      });
    }

    const timingsString = Array.isArray(timings) ? timings.join(',') : timings;
    const stopsString = stops ? (Array.isArray(stops) ? stops.join('|') : stops) : '';
    const seaterPrice = seater_price || 500.00;
    const sleeperPrice = sleeper_price || 800.00;

    const [result] = await pool.execute(
      'INSERT INTO Routes (from_location, to_location, price, seater_price, sleeper_price, duration, timings, stops) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      [from, to, price, seaterPrice, sleeperPrice, duration, timingsString, stopsString]
    );

    console.log(`✅ Route added: ${from} -> ${to}`);

    res.status(201).json({
      success: true,
      message: 'Route added successfully',
      routeId: result.insertId
    });

  } catch (error) {
    console.error('❌ Error adding route:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Get all routes
app.get('/api/routes', async (req, res) => {
  try {
    const [routes] = await pool.execute('SELECT * FROM Routes ORDER BY created_at DESC');

    const formattedRoutes = routes.map(route => {
      const seaterPrice = route.seater_price != null ? parseFloat(route.seater_price) : 500.00;
      const sleeperPrice = route.sleeper_price != null ? parseFloat(route.sleeper_price) : 800.00;
      
      return {
        id: route.id,
        from: route.from_location,
        to: route.to_location,
        price: `₹${route.price}`,
        seater_price: seaterPrice.toString(),
        sleeper_price: sleeperPrice.toString(),
        duration: route.duration,
        times: route.timings ? route.timings.split(',') : [],
        stops: route.stops && route.stops.length > 0 ? route.stops.split('|') : []
      };
    });

    console.log(`📋 Returning ${formattedRoutes.length} routes with prices`);
    formattedRoutes.forEach(route => {
      console.log(`  Route ${route.id}: ${route.from} → ${route.to}, Seater: ₹${route.seater_price}, Sleeper: ₹${route.sleeper_price}`);
    });

    res.json({
      success: true,
      routes: formattedRoutes
    });

  } catch (error) {
    console.error('❌ Error getting routes:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message,
      routes: []
    });
  }
});

// Get route by locations
app.get('/api/routes/search', async (req, res) => {
  try {
    const { from, to } = req.query;

    if (!from || !to) {
      return res.status(400).json({
        success: false,
        message: 'From and to locations are required'
      });
    }

    const [routes] = await pool.execute(
      'SELECT * FROM Routes WHERE from_location = ? AND to_location = ?',
      [from, to]
    );

    if (routes.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Route not found'
      });
    }

    const route = routes[0];
    const formattedRoute = {
      id: route.id,
      from: route.from_location,
      to: route.to_location,
      price: `₹${route.price}`,
      seater_price: route.seater_price ? route.seater_price.toString() : '500',
      sleeper_price: route.sleeper_price ? route.sleeper_price.toString() : '800',
      duration: route.duration,
      times: route.timings ? route.timings.split(',') : [],
      stops: route.stops && route.stops.length > 0 ? route.stops.split('|') : []
    };

    res.json({
      success: true,
      route: formattedRoute
    });

  } catch (error) {
    console.error('❌ Error getting route:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Update route
app.put('/api/routes/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const { from, to, price, duration, timings, stops, seater_price, sleeper_price } = req.body;

    if (!from || !to || !price || !duration || !timings) {
      return res.status(400).json({
        success: false,
        message: 'All fields are required'
      });
    }

    const timingsString = Array.isArray(timings) ? timings.join(',') : timings;
    const stopsString = stops ? (Array.isArray(stops) ? stops.join('|') : stops) : '';

    // Build update query dynamically to include seater_price and sleeper_price if provided
    let updateFields = 'from_location = ?, to_location = ?, price = ?, duration = ?, timings = ?, stops = ?';
    let updateValues = [from, to, price, duration, timingsString, stopsString];

    if (seater_price !== undefined) {
      updateFields += ', seater_price = ?';
      updateValues.push(seater_price);
    }

    if (sleeper_price !== undefined) {
      updateFields += ', sleeper_price = ?';
      updateValues.push(sleeper_price);
    }

    updateValues.push(id);

    const [result] = await pool.execute(
      `UPDATE Routes SET ${updateFields} WHERE id = ?`,
      updateValues
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: 'Route not found'
      });
    }

    console.log(`✅ Route updated: ID ${id}`);

    res.json({
      success: true,
      message: 'Route updated successfully'
    });

  } catch (error) {
    console.error('❌ Error updating route:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Update route prices (seater and sleeper)
app.put('/api/routes/:id/prices', async (req, res) => {
  try {
    const { id } = req.params;
    const { seater_price, sleeper_price } = req.body;

    console.log(`📝 Updating route prices - ID: ${id}, Seater: ${seater_price}, Sleeper: ${sleeper_price}`);

    if (seater_price === undefined || sleeper_price === undefined) {
      return res.status(400).json({
        success: false,
        message: 'Both seater_price and sleeper_price are required'
      });
    }

    const [result] = await pool.execute(
      'UPDATE Routes SET seater_price = ?, sleeper_price = ? WHERE id = ?',
      [seater_price, sleeper_price, id]
    );

    if (result.affectedRows === 0) {
      console.log(`⚠️ Route not found: ID ${id}`);
      return res.status(404).json({
        success: false,
        message: 'Route not found'
      });
    }

    // Verify the update by fetching the route
    const [updatedRoute] = await pool.execute(
      'SELECT id, seater_price, sleeper_price FROM Routes WHERE id = ?',
      [id]
    );

    console.log(`✅ Route prices updated: ID ${id}, Seater: ₹${seater_price}, Sleeper: ₹${sleeper_price}`);
    console.log(`✅ Verified in DB: Seater: ₹${updatedRoute[0]?.seater_price}, Sleeper: ₹${updatedRoute[0]?.sleeper_price}`);

    res.json({
      success: true,
      message: 'Route prices updated successfully',
      route: {
        id: parseInt(id),
        seater_price: parseFloat(seater_price),
        sleeper_price: parseFloat(sleeper_price)
      }
    });

  } catch (error) {
    console.error('❌ Error updating route prices:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Delete route
app.delete('/api/routes/:id', async (req, res) => {
  try {
    const { id } = req.params;

    const [result] = await pool.execute('DELETE FROM Routes WHERE id = ?', [id]);

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: 'Route not found'
      });
    }

    console.log(`✅ Route deleted: ID ${id}`);

    res.json({
      success: true,
      message: 'Route deleted successfully'
    });

  } catch (error) {
    console.error('❌ Error deleting route:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// ============================================
// ADMIN ROUTES
// ============================================

// Admin login
app.post('/api/admin/login', async (req, res) => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return res.status(400).json({
        success: false,
        message: 'Email and password are required'
      });
    }

    const emailLower = email.toLowerCase();

    const [admins] = await pool.execute(
      'SELECT * FROM Admins WHERE email = ? AND password = ? AND is_active = TRUE',
      [emailLower, password]
    );

    if (admins.length === 0) {
      console.log(`❌ Admin login failed for: ${emailLower}`);
      return res.status(401).json({
        success: false,
        message: 'Invalid email or password'
      });
    }

    const admin = admins[0];
    console.log(`✅ Admin login successful: ${emailLower}`);

    // Log admin action
    await pool.execute(
      'INSERT INTO Admin_Logs (admin_id, action, details, ip_address) VALUES (?, ?, ?, ?)',
      [admin.id, 'login', JSON.stringify({ email: emailLower }), req.ip]
    );

    res.json({
      success: true,
      admin: {
        id: admin.id,
        name: admin.name,
        email: admin.email,
        phone: admin.phone,
        role: admin.role
      }
    });

  } catch (error) {
    console.error('❌ Error logging in admin:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Get all clients (Admin only)
app.get('/api/admin/clients', async (req, res) => {
  try {
    const [clients] = await pool.execute(
      'SELECT id, name, email, phone, address, created_at FROM Clients ORDER BY created_at DESC'
    );

    res.json({
      success: true,
      clients: clients
    });
  } catch (error) {
    console.error('❌ Error getting clients:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Get all bookings (Admin only)
app.get('/api/admin/bookings', async (req, res) => {
  try {
    const { status, from_date, to_date } = req.query;

    let query = 'SELECT * FROM booking_details';
    let params = [];
    let conditions = [];

    if (status) {
      conditions.push('booking_status = ?');
      params.push(status);
    }

    if (from_date) {
      conditions.push('travel_date >= ?');
      params.push(from_date);
    }

    if (to_date) {
      conditions.push('travel_date <= ?');
      params.push(to_date);
    }

    if (conditions.length > 0) {
      query += ' WHERE ' + conditions.join(' AND ');
    }

    query += ' ORDER BY booking_date DESC';

    const [bookings] = await pool.execute(query, params);

    res.json({
      success: true,
      bookings: bookings,
      count: bookings.length
    });
  } catch (error) {
    console.error('❌ Error getting bookings:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Get dashboard statistics (Admin only)
app.get('/api/admin/dashboard/stats', async (req, res) => {
  try {
    // Total clients
    const [clientsCount] = await pool.execute('SELECT COUNT(*) as total FROM Clients');

    // Total routes
    const [routesCount] = await pool.execute('SELECT COUNT(*) as total FROM Routes');

    // Total bookings
    const [bookingsCount] = await pool.execute('SELECT COUNT(*) as total FROM Bookings');

    // Total revenue
    const [revenue] = await pool.execute(
      'SELECT SUM(amount) as total FROM Transactions WHERE status = "success" AND transaction_type = "payment"'
    );

    // Pending bookings
    const [pendingBookings] = await pool.execute(
      'SELECT COUNT(*) as total FROM Bookings WHERE status = "pending"'
    );

    // Today's bookings
    const [todayBookings] = await pool.execute(
      'SELECT COUNT(*) as total FROM Bookings WHERE DATE(booking_date) = CURDATE()'
    );

    res.json({
      success: true,
      stats: {
        totalClients: clientsCount[0].total,
        totalRoutes: routesCount[0].total,
        totalBookings: bookingsCount[0].total,
        totalRevenue: revenue[0].total || 0,
        pendingBookings: pendingBookings[0].total,
        todayBookings: todayBookings[0].total
      }
    });
  } catch (error) {
    console.error('❌ Error getting dashboard stats:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// ============================================
// BOOKING ROUTES
// ============================================

// Create new booking
app.post('/api/bookings', async (req, res) => {
  try {
    const {
      client_id,
      route_id,
      travel_date,
      travel_time,
      num_passengers,
      seats,
      total_amount
    } = req.body;

    if (!client_id || !route_id || !travel_date || !travel_time || !total_amount) {
      return res.status(400).json({
        success: false,
        message: 'All required fields must be provided'
      });
    }

    const seatsString = Array.isArray(seats) ? seats.join(',') : seats || '';

    const [result] = await pool.execute(
      `INSERT INTO Bookings 
       (client_id, route_id, booking_date, travel_date, travel_time, num_passengers, seats, total_amount, status, payment_status) 
       VALUES (?, ?, CURDATE(), ?, ?, ?, ?, ?, 'pending', 'unpaid')`,
      [client_id, route_id, travel_date, travel_time, num_passengers || 1, seatsString, total_amount]
    );

    console.log(`✅ Booking created: ID ${result.insertId} for client ${client_id}`);

    res.status(201).json({
      success: true,
      message: 'Booking created successfully',
      bookingId: result.insertId
    });

  } catch (error) {
    console.error('❌ Error creating booking:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Get booked seats for a route/date/time combination
app.get('/api/bookings/booked-seats/:routeId/:travelDate/:travelTime', async (req, res) => {
  try {
    const { routeId, travelDate, travelTime } = req.params;

    const [bookings] = await pool.execute(
      `SELECT seats FROM Bookings 
       WHERE route_id = ? 
       AND travel_date = ? 
       AND travel_time = ? 
       AND status != 'cancelled'
       AND seats IS NOT NULL 
       AND seats != ''`,
      [routeId, travelDate, travelTime]
    );

    // Collect all booked seats
    const bookedSeats = [];
    bookings.forEach(booking => {
      if (booking.seats) {
        const seats = booking.seats.split(',').map(s => s.trim());
        bookedSeats.push(...seats);
      }
    });

    res.json({
      success: true,
      bookedSeats: bookedSeats
    });

  } catch (error) {
    console.error('❌ Error getting booked seats:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Get bookings by client
app.get('/api/bookings/client/:clientId', async (req, res) => {
  try {
    const { clientId } = req.params;

    const [bookings] = await pool.execute(
      'SELECT * FROM booking_details WHERE client_id = ? ORDER BY booking_date DESC',
      [clientId]
    );

    res.json({
      success: true,
      bookings: bookings
    });

  } catch (error) {
    console.error('❌ Error getting client bookings:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Get booking by ID
app.get('/api/bookings/:id', async (req, res) => {
  try {
    const { id } = req.params;

    const [bookings] = await pool.execute(
      'SELECT * FROM booking_details WHERE booking_id = ?',
      [id]
    );

    if (bookings.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Booking not found'
      });
    }

    res.json({
      success: true,
      booking: bookings[0]
    });

  } catch (error) {
    console.error('❌ Error getting booking:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Update booking status
app.put('/api/bookings/:id/status', async (req, res) => {
  try {
    const { id } = req.params;
    const { status } = req.body;

    if (!status) {
      return res.status(400).json({
        success: false,
        message: 'Status is required'
      });
    }

    const [result] = await pool.execute(
      'UPDATE Bookings SET status = ? WHERE id = ?',
      [status, id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: 'Booking not found'
      });
    }

    console.log(`✅ Booking ${id} status updated to: ${status}`);

    res.json({
      success: true,
      message: 'Booking status updated successfully'
    });

  } catch (error) {
    console.error('❌ Error updating booking status:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Cancel booking
app.delete('/api/bookings/:id', async (req, res) => {
  try {
    const { id } = req.params;

    // Check if booking exists and can be cancelled
    const [bookings] = await pool.execute(
      'SELECT * FROM Bookings WHERE id = ?',
      [id]
    );

    if (bookings.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Booking not found'
      });
    }

    // Update status to cancelled instead of deleting
    await pool.execute(
      'UPDATE Bookings SET status = "cancelled" WHERE id = ?',
      [id]
    );

    console.log(`✅ Booking cancelled: ID ${id}`);

    res.json({
      success: true,
      message: 'Booking cancelled successfully'
    });

  } catch (error) {
    console.error('❌ Error cancelling booking:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// ============================================
// TRANSACTION ROUTES
// ============================================

const Razorpay = require("razorpay");

var instance = new Razorpay({
  key_id: "rzp_test_RjF9tJ7SlLGEMA",
  key_secret: "5Qr8vdyTi1KKF0q5JxRjnIgC"
});

// Create Razorpay Order
app.post('/api/create-order', async (req, res) => {
  var options = {
    amount: req.body.amount,  // amount in paise
    currency: "INR",
    receipt: "receipt#" + Date.now()
  };
  instance.orders.create(options, function (err, order) {
    if (err) return res.status(500).send(err);
    res.json(order);
  });
});

// Create new transaction (payment)
app.post('/api/transactions', async (req, res) => {
  try {
    const {
      booking_id,
      client_id,
      amount,
      payment_method,
      payment_details,
      transaction_id,
      description
    } = req.body;

    if (!booking_id || !client_id || !amount || !payment_method) {
      return res.status(400).json({
        success: false,
        message: 'Booking ID, client ID, amount, and payment method are required'
      });
    }

    // Create transaction
    const [result] = await pool.execute(
      `INSERT INTO Transactions 
       (booking_id, client_id, transaction_type, amount, payment_method, payment_details, transaction_id, status, description) 
       VALUES (?, ?, 'payment', ?, ?, ?, ?, 'success', ?)`,
      [
        booking_id,
        client_id,
        amount,
        payment_method,
        payment_details || null,
        transaction_id || null,
        description || 'Booking payment'
      ]
    );

    const transactionDbId = result.insertId;

    // Update booking payment status
    await pool.execute(
      'UPDATE Bookings SET payment_status = "paid", status = "confirmed" WHERE id = ?',
      [booking_id]
    );

    // Generate receipt number
    const receiptNumber = `RCP${Date.now()}${booking_id}`;

    // Create payment history record
    await pool.execute(
      `INSERT INTO Payment_History 
       (transaction_id, booking_id, client_id, amount, payment_method, payment_status, receipt_number) 
       VALUES (?, ?, ?, ?, ?, 'success', ?)`,
      [transactionDbId, booking_id, client_id, amount, payment_method, receiptNumber]
    );

    console.log(`✅ Transaction created: ID ${transactionDbId} for booking ${booking_id}`);

    res.status(201).json({
      success: true,
      message: 'Payment processed successfully',
      transactionId: transactionDbId,
      receiptNumber: receiptNumber
    });

  } catch (error) {
    console.error('❌ Error creating transaction:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Get all transactions
app.get('/api/transactions', async (req, res) => {
  try {
    const { client_id, status, from_date, to_date } = req.query;

    let query = 'SELECT * FROM transaction_summary';
    let params = [];
    let conditions = [];

    if (client_id) {
      conditions.push('client_id = ?');
      params.push(client_id);
    }

    if (status) {
      conditions.push('transaction_status = ?');
      params.push(status);
    }

    if (from_date) {
      conditions.push('DATE(transaction_date) >= ?');
      params.push(from_date);
    }

    if (to_date) {
      conditions.push('DATE(transaction_date) <= ?');
      params.push(to_date);
    }

    if (conditions.length > 0) {
      query += ' WHERE ' + conditions.join(' AND ');
    }

    query += ' ORDER BY transaction_date DESC';

    const [transactions] = await pool.execute(query, params);

    res.json({
      success: true,
      transactions: transactions,
      count: transactions.length
    });

  } catch (error) {
    console.error('❌ Error getting transactions:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Get transaction by ID
app.get('/api/transactions/:id', async (req, res) => {
  try {
    const { id } = req.params;

    const [transactions] = await pool.execute(
      'SELECT * FROM transaction_summary WHERE transaction_id = ?',
      [id]
    );

    if (transactions.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Transaction not found'
      });
    }

    res.json({
      success: true,
      transaction: transactions[0]
    });

  } catch (error) {
    console.error('❌ Error getting transaction:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Get transactions by client
app.get('/api/transactions/client/:clientId', async (req, res) => {
  try {
    const { clientId } = req.params;

    const [transactions] = await pool.execute(
      'SELECT * FROM transaction_summary WHERE client_id = ? ORDER BY transaction_date DESC',
      [clientId]
    );

    res.json({
      success: true,
      transactions: transactions
    });

  } catch (error) {
    console.error('❌ Error getting client transactions:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// ============================================
// PAYMENT HISTORY ROUTES
// ============================================

// Get all payment history
app.get('/api/payments', async (req, res) => {
  try {
    const { client_id, from_date, to_date } = req.query;

    let query = `
      SELECT ph.*, c.name as client_name, c.email as client_email, 
             b.travel_date, r.from_location, r.to_location
      FROM Payment_History ph
      JOIN Clients c ON ph.client_id = c.id
      JOIN Bookings b ON ph.booking_id = b.id
      JOIN Routes r ON b.route_id = r.id
    `;
    let params = [];
    let conditions = [];

    if (client_id) {
      conditions.push('ph.client_id = ?');
      params.push(client_id);
    }

    if (from_date) {
      conditions.push('DATE(ph.payment_date) >= ?');
      params.push(from_date);
    }

    if (to_date) {
      conditions.push('DATE(ph.payment_date) <= ?');
      params.push(to_date);
    }

    if (conditions.length > 0) {
      query += ' WHERE ' + conditions.join(' AND ');
    }

    query += ' ORDER BY ph.payment_date DESC';

    const [payments] = await pool.execute(query, params);

    res.json({
      success: true,
      payments: payments,
      count: payments.length
    });

  } catch (error) {
    console.error('❌ Error getting payment history:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Get payment by receipt number
app.get('/api/payments/receipt/:receiptNumber', async (req, res) => {
  try {
    const { receiptNumber } = req.params;

    const [payments] = await pool.execute(
      `SELECT ph.*, c.name as client_name, c.email as client_email, c.phone as client_phone,
              b.travel_date, b.travel_time, b.num_passengers, b.seats,
              r.from_location, r.to_location, r.duration
       FROM Payment_History ph
       JOIN Clients c ON ph.client_id = c.id
       JOIN Bookings b ON ph.booking_id = b.id
       JOIN Routes r ON b.route_id = r.id
       WHERE ph.receipt_number = ?`,
      [receiptNumber]
    );

    if (payments.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Payment receipt not found'
      });
    }

    res.json({
      success: true,
      payment: payments[0]
    });

  } catch (error) {
    console.error('❌ Error getting payment by receipt:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Get payment history by client
app.get('/api/payments/client/:clientId', async (req, res) => {
  try {
    const { clientId } = req.params;

    const [payments] = await pool.execute(
      `SELECT ph.*, b.travel_date, r.from_location, r.to_location
       FROM Payment_History ph
       JOIN Bookings b ON ph.booking_id = b.id
       JOIN Routes r ON b.route_id = r.id
       WHERE ph.client_id = ?
       ORDER BY ph.payment_date DESC`,
      [clientId]
    );

    res.json({
      success: true,
      payments: payments
    });

  } catch (error) {
    console.error('❌ Error getting client payment history:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// ============================================
// REPORTS & ANALYTICS ROUTES (Admin)
// ============================================

// Get revenue report
app.get('/api/admin/reports/revenue', async (req, res) => {
  try {
    const { from_date, to_date, group_by } = req.query;

    let query = `
      SELECT 
        DATE(payment_date) as date,
        SUM(amount) as total_revenue,
        COUNT(*) as transaction_count,
        AVG(amount) as avg_transaction
      FROM Payment_History
    `;
    let params = [];
    let conditions = [];

    if (from_date) {
      conditions.push('DATE(payment_date) >= ?');
      params.push(from_date);
    }

    if (to_date) {
      conditions.push('DATE(payment_date) <= ?');
      params.push(to_date);
    }

    if (conditions.length > 0) {
      query += ' WHERE ' + conditions.join(' AND ');
    }

    query += ' GROUP BY DATE(payment_date) ORDER BY date DESC';

    const [report] = await pool.execute(query, params);

    // Calculate totals
    const totalRevenue = report.reduce((sum, row) => sum + parseFloat(row.total_revenue), 0);
    const totalTransactions = report.reduce((sum, row) => sum + parseInt(row.transaction_count), 0);

    res.json({
      success: true,
      report: report,
      summary: {
        totalRevenue: totalRevenue,
        totalTransactions: totalTransactions,
        averageTransaction: totalTransactions > 0 ? totalRevenue / totalTransactions : 0
      }
    });

  } catch (error) {
    console.error('❌ Error getting revenue report:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// Get popular routes report
app.get('/api/admin/reports/popular-routes', async (req, res) => {
  try {
    const [routes] = await pool.execute(`
      SELECT 
        r.id,
        r.from_location,
        r.to_location,
        r.price,
        COUNT(b.id) as booking_count,
        SUM(b.total_amount) as total_revenue
      FROM Routes r
      LEFT JOIN Bookings b ON r.id = b.route_id
      GROUP BY r.id, r.from_location, r.to_location, r.price
      ORDER BY booking_count DESC
      LIMIT 10
    `);

    res.json({
      success: true,
      routes: routes
    });

  } catch (error) {
    console.error('❌ Error getting popular routes:', error);
    res.status(500).json({
      success: false,
      message: 'Database error: ' + error.message
    });
  }
});

// ============================================
// ERROR HANDLING
// ============================================

// 404 handler
app.use((req, res) => {
  res.status(404).json({
    success: false,
    message: 'Route not found'
  });
});

// Error handler
app.use((err, req, res, next) => {
  console.error('❌ Server error:', err);
  res.status(500).json({
    success: false,
    message: 'Internal server error'
  });
});

// ============================================
// START SERVER
// ============================================

const PORT = config.server.port;
app.listen(PORT, '0.0.0.0', () => {
  console.log(`\n🚀 BookMyCar API Server running on port ${PORT}`);
  console.log(`📍 API Base URL: http://localhost:${PORT}`);
  console.log(`📱 Network Access: http://192.168.0.100:${PORT}`);
  console.log(`🔧 Environment: ${process.env.NODE_ENV || 'development'}`);
  console.log(`💾 Database: ${config.db.database} @ ${config.db.host}:${config.db.port}\n`);
});

