# BookMyCar Backend API Server

Node.js/Express REST API backend for the BookMyCar Flutter application with MariaDB database.

---

## 🚀 Quick Start

### Prerequisites

- **Node.js** (v14 or higher) - [Download here](https://nodejs.org/)
- **MariaDB/MySQL** database running on `91.108.105.168:3306`
- Database name: `shahaji_tours`

### Installation

1. **Navigate to the backend directory:**
```bash
cd backend
```

2. **Install dependencies:**
```bash
npm install
```

3. **Configure database connection (optional):**
   - Edit `config.js` to update database credentials if needed
   - Or set environment variables (see Configuration section)

4. **Start the server:**
```bash
# Development mode (with auto-restart)
npm run dev

# Production mode
npm start
```

The API server will start on **http://localhost:3000**

---

## 📝 Configuration

### Database Settings

Edit `backend/config.js` or set environment variables:

```javascript
DB_HOST=91.108.105.168    // Database host
DB_PORT=3306              // Database port
DB_USER=root              // Database username
DB_PASSWORD=Saurabh@2000  // Database password
DB_NAME=shahaji_tours     // Database name
PORT=3000                 // API server port
```

### For Production

Create a `.env` file in the `backend` directory:

```bash
# .env file
DB_HOST=91.108.105.168
DB_PORT=3306
DB_USER=root
DB_PASSWORD=Saurabh@2000
DB_NAME=shahaji_tours
PORT=3000
NODE_ENV=production
```

---

## 🗄️ Database Setup

The API expects these tables to exist in your MariaDB database:

### 1. Clients Table
```sql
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

CREATE INDEX idx_email ON Clients(email);
```

### 2. Routes Table
```sql
CREATE TABLE IF NOT EXISTS Routes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    from_location VARCHAR(255) NOT NULL,
    to_location VARCHAR(255) NOT NULL,
    price DECIMAL(10, 2) NOT NULL,
    duration VARCHAR(50) NOT NULL,
    timings TEXT NOT NULL,
    stops TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_locations ON Routes(from_location, to_location);
CREATE INDEX idx_created ON Routes(created_at);
```

---

## 🔌 API Endpoints

### Base URL
```
http://localhost:3000/api
```

### Health Check

#### `GET /`
Server status check
```json
Response: {
  "status": "success",
  "message": "BookMyCar API Server is running",
  "version": "1.0.0"
}
```

#### `GET /health`
Database connection health check
```json
Response: {
  "status": "success",
  "message": "Database connection healthy"
}
```

---

### Client Endpoints

#### `POST /api/clients/register`
Register a new client

**Request Body:**
```json
{
  "name": "John Doe",
  "email": "john@example.com",
  "phone": "1234567890",
  "address": "123 Main St",
  "password": "password123"
}
```

**Response:**
```json
{
  "success": true,
  "message": "Account created and stored in database!",
  "clientId": 1
}
```

#### `POST /api/clients/login`
Login a client

**Request Body:**
```json
{
  "email": "john@example.com",
  "password": "password123"
}
```

**Response:**
```json
{
  "success": true,
  "client": {
    "id": 1,
    "name": "John Doe",
    "email": "john@example.com",
    "phone": "1234567890",
    "address": "123 Main St"
  }
}
```

#### `GET /api/clients/total`
Get total number of registered clients

**Response:**
```json
{
  "success": true,
  "total": 42
}
```

---

### Route Endpoints

#### `POST /api/routes`
Add a new route

**Request Body:**
```json
{
  "from": "Mumbai",
  "to": "Pune",
  "price": 500,
  "duration": "3 hours",
  "timings": ["8:00 AM", "12:00 PM", "6:00 PM"],
  "stops": ["Lonavala", "Khandala"]
}
```

**Response:**
```json
{
  "success": true,
  "message": "Route added successfully",
  "routeId": 1
}
```

#### `GET /api/routes`
Get all routes

**Response:**
```json
{
  "success": true,
  "routes": [
    {
      "id": 1,
      "from": "Mumbai",
      "to": "Pune",
      "price": "₹500",
      "duration": "3 hours",
      "times": ["8:00 AM", "12:00 PM", "6:00 PM"],
      "stops": ["Lonavala", "Khandala"]
    }
  ]
}
```

#### `GET /api/routes/search?from=Mumbai&to=Pune`
Search for a route by locations

**Query Parameters:**
- `from` - Starting location
- `to` - Destination location

**Response:**
```json
{
  "success": true,
  "route": {
    "id": 1,
    "from": "Mumbai",
    "to": "Pune",
    "price": "₹500",
    "duration": "3 hours",
    "times": ["8:00 AM", "12:00 PM", "6:00 PM"],
    "stops": ["Lonavala", "Khandala"]
  }
}
```

#### `PUT /api/routes/:id`
Update a route

**Request Body:**
```json
{
  "from": "Mumbai",
  "to": "Pune",
  "price": 550,
  "duration": "2.5 hours",
  "timings": ["9:00 AM", "1:00 PM", "7:00 PM"]
}
```

**Response:**
```json
{
  "success": true,
  "message": "Route updated successfully"
}
```

#### `DELETE /api/routes/:id`
Delete a route

**Response:**
```json
{
  "success": true,
  "message": "Route deleted successfully"
}
```

---

## 🔧 Testing the API

### Using cURL

**Test health check:**
```bash
curl http://localhost:3000/health
```

**Register a client:**
```bash
curl -X POST http://localhost:3000/api/clients/register \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Test User",
    "email": "test@example.com",
    "phone": "1234567890",
    "address": "Test Address",
    "password": "test123"
  }'
```

**Login:**
```bash
curl -X POST http://localhost:3000/api/clients/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "password": "test123"
  }'
```

**Add a route:**
```bash
curl -X POST http://localhost:3000/api/routes \
  -H "Content-Type: application/json" \
  -d '{
    "from": "Mumbai",
    "to": "Pune",
    "price": 500,
    "duration": "3 hours",
    "timings": ["8:00 AM", "12:00 PM"],
    "stops": ["Lonavala"]
  }'
```

### Using Postman

1. Import the API endpoints into Postman
2. Set the base URL to `http://localhost:3000/api`
3. Test each endpoint with the request bodies shown above

---

## 📱 Connecting Flutter App to Backend

### Update Flutter Base URL

In `lib/services/database_helper.dart`, update the `baseUrl`:

#### For Web (running in browser):
```dart
static const String baseUrl = 'http://localhost:3000/api';
```

#### For Android Emulator:
```dart
static const String baseUrl = 'http://10.0.2.2:3000/api';
```

#### For iOS Simulator:
```dart
static const String baseUrl = 'http://localhost:3000/api';
```

#### For Physical Device (same network):
```dart
static const String baseUrl = 'http://YOUR_COMPUTER_IP:3000/api';
// Example: http://192.168.1.100:3000/api
```

**To find your computer's IP:**
- **Windows:** `ipconfig` (look for IPv4 Address)
- **Mac/Linux:** `ifconfig` or `ip addr`

---

## 🚀 Deployment

### Deploy to Production Server

1. **Upload backend folder to your server**

2. **Install Node.js on server:**
```bash
curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
sudo apt-get install -y nodejs
```

3. **Install dependencies:**
```bash
cd backend
npm install --production
```

4. **Set environment variables:**
```bash
export DB_HOST=91.108.105.168
export DB_PASSWORD=your_secure_password
export NODE_ENV=production
```

5. **Run with PM2 (recommended for production):**
```bash
# Install PM2
sudo npm install -g pm2

# Start the server
pm2 start server.js --name bookmycar-api

# Enable auto-start on reboot
pm2 startup
pm2 save
```

6. **Configure firewall:**
```bash
sudo ufw allow 3000/tcp
```

7. **Update Flutter app baseUrl to production server IP:**
```dart
static const String baseUrl = 'http://91.108.105.168:3000/api';
```

### Using Nginx as Reverse Proxy (Optional)

Create `/etc/nginx/sites-available/bookmycar-api`:

```nginx
server {
    listen 80;
    server_name your-domain.com;

    location /api {
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
    }
}
```

Enable and restart:
```bash
sudo ln -s /etc/nginx/sites-available/bookmycar-api /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl restart nginx
```

---

## 🔒 Security Recommendations

### ⚠️ Important Security Issues to Fix:

1. **Password Hashing** - Currently storing plain text passwords
   ```bash
   npm install bcrypt
   ```
   
   Update password storage to use bcrypt hashing

2. **Environment Variables** - Remove hardcoded credentials
   - Use `.env` file
   - Never commit `.env` to Git

3. **Authentication Tokens** - Implement JWT tokens
   ```bash
   npm install jsonwebtoken
   ```

4. **Rate Limiting** - Prevent abuse
   ```bash
   npm install express-rate-limit
   ```

5. **HTTPS** - Use SSL/TLS in production
   - Use Let's Encrypt for free SSL certificates

6. **Input Validation** - Add request validation
   ```bash
   npm install express-validator
   ```

---

## 🐛 Troubleshooting

### Server won't start
- Check if port 3000 is already in use: `lsof -i :3000`
- Kill the process: `kill -9 <PID>`
- Or use a different port in `config.js`

### Database connection failed
- Verify MariaDB is running: `systemctl status mariadb`
- Check credentials in `config.js`
- Ensure remote access is enabled
- Check firewall: `sudo ufw status`

### Flutter app can't connect
- Verify API server is running
- Check the `baseUrl` in Flutter app
- Ensure devices are on the same network (for physical devices)
- Check CORS settings (already enabled in server.js)

### CORS errors in browser
- Already configured in `server.js`
- If still having issues, specify allowed origins:
  ```javascript
  app.use(cors({
    origin: 'http://localhost:port' // your Flutter web port
  }));
  ```

---

## 📦 Dependencies

- **express** - Web framework
- **mysql2** - MySQL/MariaDB client with Promise support
- **cors** - Enable Cross-Origin Resource Sharing
- **body-parser** - Parse incoming request bodies
- **dotenv** - Load environment variables

### Development Dependencies

- **nodemon** - Auto-restart server on file changes

---

## 📄 License

ISC

---

## 📞 Support

For issues or questions:
1. Check the troubleshooting section
2. Verify all prerequisites are installed
3. Check server logs for error messages
4. Ensure database tables are created

---

## 🎯 Next Steps

1. ✅ Start the backend server
2. ✅ Create database tables
3. ✅ Test API endpoints with cURL or Postman
4. ✅ Update Flutter app baseUrl
5. ✅ Run Flutter app and test registration/login
6. ⚠️ Implement password hashing
7. ⚠️ Add JWT authentication
8. ⚠️ Deploy to production server


