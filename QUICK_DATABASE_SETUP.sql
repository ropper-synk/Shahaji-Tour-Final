-- QUICK DATABASE SETUP FOR BOOKMYCAR
-- Run this entire file in your MariaDB database

USE shahaji_tours;

-- ============================================
-- CREATE BOOKINGS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS Bookings (
    id INT AUTO_INCREMENT PRIMARY KEY,
    client_id INT NOT NULL,
    route_id INT NOT NULL,
    booking_date DATE NOT NULL,
    travel_date DATE NOT NULL,
    travel_time VARCHAR(20) NOT NULL,
    num_passengers INT NOT NULL DEFAULT 1,
    seats TEXT,
    total_amount DECIMAL(10, 2) NOT NULL,
    status VARCHAR(50) DEFAULT 'pending',
    payment_status VARCHAR(50) DEFAULT 'unpaid',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (client_id) REFERENCES Clients(id) ON DELETE CASCADE,
    FOREIGN KEY (route_id) REFERENCES Routes(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- CREATE TRANSACTIONS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS Transactions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT NOT NULL,
    client_id INT NOT NULL,
    transaction_type VARCHAR(50) NOT NULL,
    amount DECIMAL(10, 2) NOT NULL,
    payment_method VARCHAR(50),
    payment_details TEXT,
    transaction_id VARCHAR(255),
    status VARCHAR(50) DEFAULT 'pending',
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (booking_id) REFERENCES Bookings(id) ON DELETE CASCADE,
    FOREIGN KEY (client_id) REFERENCES Clients(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- CREATE PAYMENT_HISTORY TABLE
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

-- ============================================
-- CREATE ADMINS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS Admins (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    phone VARCHAR(20),
    password VARCHAR(255) NOT NULL,
    role VARCHAR(50) DEFAULT 'admin',
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Insert default admin
INSERT INTO Admins (name, email, password, role) 
VALUES ('Admin', 'admin@shahaji.com', 'Shahaji@2025', 'super_admin')
ON DUPLICATE KEY UPDATE name=name;

-- ============================================
-- CREATE ADMIN_LOGS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS Admin_Logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    admin_id INT NOT NULL,
    action VARCHAR(255) NOT NULL,
    table_name VARCHAR(100),
    record_id INT,
    details TEXT,
    ip_address VARCHAR(50),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (admin_id) REFERENCES Admins(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- CREATE INDEXES
-- ============================================
CREATE INDEX idx_booking_client ON Bookings(client_id);
CREATE INDEX idx_booking_route ON Bookings(route_id);
CREATE INDEX idx_booking_status ON Bookings(status);
CREATE INDEX idx_booking_travel_date ON Bookings(travel_date);

CREATE INDEX idx_transaction_booking ON Transactions(booking_id);
CREATE INDEX idx_transaction_client ON Transactions(client_id);
CREATE INDEX idx_transaction_status ON Transactions(status);

CREATE INDEX idx_payment_client ON Payment_History(client_id);
CREATE INDEX idx_payment_booking ON Payment_History(booking_id);
CREATE INDEX idx_payment_receipt ON Payment_History(receipt_number);

-- ============================================
-- CREATE VIEWS FOR EASY QUERIES
-- ============================================

-- Booking Details View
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

-- Transaction Summary View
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
-- VERIFY TABLES CREATED
-- ============================================
SELECT 'Tables created successfully!' as message;
SHOW TABLES;

-- Show table counts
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
SELECT 'Payment_History', COUNT(*) FROM Payment_History;

