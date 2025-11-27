-- BookMyCar Database Schema
-- Run these SQL commands to create all required tables

USE shahaji_tours;

-- ============================================
-- 1. CLIENTS TABLE (existing)
-- ============================================
CREATE TABLE IF NOT EXISTS Clients (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    phone VARCHAR(20) NOT NULL,
    address TEXT NOT NULL,
    password VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
-- Changes 

CREATE TABLE payments (
  id INT AUTO_INCREMENT PRIMARY KEY,
  order_id VARCHAR(128) UNIQUE,
  payment_id VARCHAR(128),
  amount BIGINT,
  currency VARCHAR(8),
  receipt VARCHAR(128),
  status VARCHAR(32),
  notes JSON,
  gateway_response LONGTEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NULL
);


-- 
CREATE INDEX idx_email ON Clients(email);

-- ============================================
-- 2. ROUTES TABLE (existing)
-- ============================================
CREATE TABLE IF NOT EXISTS Routes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    from_location VARCHAR(255) NOT NULL,
    to_location VARCHAR(255) NOT NULL,
    price DECIMAL(10, 2) NOT NULL,
    seater_price DECIMAL(10, 2) DEFAULT 500.00,
    sleeper_price DECIMAL(10, 2) DEFAULT 800.00,
    duration VARCHAR(50) NOT NULL,
    timings TEXT NOT NULL,
    stops TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_locations ON Routes(from_location, to_location);
CREATE INDEX idx_created ON Routes(created_at);

-- ============================================
-- 3. ADMINS TABLE (NEW)
-- ============================================
CREATE TABLE IF NOT EXISTS Admins (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    phone VARCHAR(20),
    password VARCHAR(255) NOT NULL,
    role VARCHAR(50) DEFAULT 'admin', -- admin, super_admin, manager
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_admin_email ON Admins(email);
CREATE INDEX idx_admin_active ON Admins(is_active);

-- Insert default admin (password: admin123)
INSERT INTO Admins (name, email, password, role) 
VALUES ('Admin', 'admin@bookmycar.com', 'admin123', 'super_admin')
ON DUPLICATE KEY UPDATE name=name;

-- ============================================
-- 4. BOOKINGS TABLE (NEW)
-- ============================================
CREATE TABLE IF NOT EXISTS Bookings (
    id INT AUTO_INCREMENT PRIMARY KEY,
    client_id INT NOT NULL,
    route_id INT NOT NULL,
    booking_date DATE NOT NULL,
    travel_date DATE NOT NULL,
    travel_time VARCHAR(20) NOT NULL,
    num_passengers INT NOT NULL DEFAULT 1,
    seats TEXT, -- JSON or comma-separated seat numbers
    total_amount DECIMAL(10, 2) NOT NULL,
    status VARCHAR(50) DEFAULT 'pending', -- pending, confirmed, cancelled, completed
    payment_status VARCHAR(50) DEFAULT 'unpaid', -- unpaid, paid, refunded
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (client_id) REFERENCES Clients(id) ON DELETE CASCADE,
    FOREIGN KEY (route_id) REFERENCES Routes(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_client_bookings ON Bookings(client_id);
CREATE INDEX idx_route_bookings ON Bookings(route_id);
CREATE INDEX idx_booking_status ON Bookings(status);
CREATE INDEX idx_travel_date ON Bookings(travel_date);

-- ============================================
-- 5. TRANSACTIONS TABLE (NEW)
-- ============================================
CREATE TABLE IF NOT EXISTS Transactions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT NOT NULL,
    client_id INT NOT NULL,
    transaction_type VARCHAR(50) NOT NULL, -- payment, refund
    amount DECIMAL(10, 2) NOT NULL,
    payment_method VARCHAR(50), -- cash, card, upi, online, wallet
    payment_details TEXT, -- JSON with transaction details
    transaction_id VARCHAR(255), -- External payment gateway transaction ID
    status VARCHAR(50) DEFAULT 'pending', -- pending, success, failed
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (booking_id) REFERENCES Bookings(id) ON DELETE CASCADE,
    FOREIGN KEY (client_id) REFERENCES Clients(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_booking_transactions ON Transactions(booking_id);
CREATE INDEX idx_client_transactions ON Transactions(client_id);
CREATE INDEX idx_transaction_status ON Transactions(status);
CREATE INDEX idx_transaction_date ON Transactions(created_at);

-- ============================================
-- 6. PAYMENT_HISTORY TABLE (NEW)
-- ============================================
CREATE TABLE IF NOT EXISTS Payment_History (
    id INT AUTO_INCREMENT PRIMARY KEY,
    transaction_id INT NOT NULL,
    booking_id INT NOT NULL,
    client_id INT NOT NULL,
    amount DECIMAL(10, 2) NOT NULL,
    payment_method VARCHAR(50),
    payment_status VARCHAR(50) DEFAULT 'success',
    payment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    receipt_number VARCHAR(100) UNIQUE,
    notes TEXT,
    FOREIGN KEY (transaction_id) REFERENCES Transactions(id) ON DELETE CASCADE,
    FOREIGN KEY (booking_id) REFERENCES Bookings(id) ON DELETE CASCADE,
    FOREIGN KEY (client_id) REFERENCES Clients(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_payment_client ON Payment_History(client_id);
CREATE INDEX idx_payment_booking ON Payment_History(booking_id);
CREATE INDEX idx_receipt ON Payment_History(receipt_number);

-- ============================================
-- 7. ADMIN_LOGS TABLE (NEW) - Track admin actions
-- ============================================
CREATE TABLE IF NOT EXISTS Admin_Logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    admin_id INT NOT NULL,
    action VARCHAR(255) NOT NULL, -- login, add_route, delete_route, update_booking, etc.
    table_name VARCHAR(100),
    record_id INT,
    details TEXT, -- JSON with action details
    ip_address VARCHAR(50),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (admin_id) REFERENCES Admins(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_admin_logs ON Admin_Logs(admin_id);
CREATE INDEX idx_log_action ON Admin_Logs(action);
CREATE INDEX idx_log_date ON Admin_Logs(created_at);

-- ============================================
-- USEFUL VIEWS
-- ============================================

-- View for complete booking details
CREATE OR REPLACE VIEW booking_details AS
SELECT 
    b.id as booking_id,
    b.booking_date,
    b.travel_date,
    b.travel_time,
    b.num_passengers,
    b.seats,
    b.total_amount,
    b.status as booking_status,
    b.payment_status,
    c.id as client_id,
    c.name as client_name,
    c.email as client_email,
    c.phone as client_phone,
    r.id as route_id,
    r.from_location,
    r.to_location,
    r.duration
FROM Bookings b
JOIN Clients c ON b.client_id = c.id
JOIN Routes r ON b.route_id = r.id;

-- View for transaction summary
CREATE OR REPLACE VIEW transaction_summary AS
SELECT 
    t.id as transaction_id,
    t.transaction_type,
    t.amount,
    t.payment_method,
    t.status as transaction_status,
    t.created_at as transaction_date,
    b.id as booking_id,
    b.travel_date,
    c.id as client_id,
    c.name as client_name,
    c.email as client_email,
    r.from_location,
    r.to_location
FROM Transactions t
JOIN Bookings b ON t.booking_id = b.id
JOIN Clients c ON t.client_id = c.id
JOIN Routes r ON b.route_id = r.id;

-- ============================================
-- VERIFICATION QUERIES
-- ============================================

-- Show all tables
SHOW TABLES;

-- Show table structures
DESCRIBE Clients;
DESCRIBE Routes;
DESCRIBE Admins;
DESCRIBE Bookings;
DESCRIBE Transactions;
DESCRIBE Payment_History;
DESCRIBE Admin_Logs;

-- Count records in each table
SELECT 'Clients' as table_name, COUNT(*) as count FROM Clients
UNION ALL
SELECT 'Routes', COUNT(*) FROM Routes
UNION ALL
SELECT 'Admins', COUNT(*) FROM Admins
UNION ALL
SELECT 'Bookings', COUNT(*) FROM Bookings
UNION ALL
SELECT 'Transactions', COUNT(*) FROM Transactions
UNION ALL
SELECT 'Payment_History', COUNT(*) FROM Payment_History
UNION ALL
SELECT 'Admin_Logs', COUNT(*) FROM Admin_Logs;

