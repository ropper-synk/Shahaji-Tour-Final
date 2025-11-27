# Price Persistence Implementation

## Overview
This document describes the implementation of permanent price storage for route seater and sleeper prices in the database.

## Changes Made

### 1. Database Schema Updates
- **File**: `backend/database_schema.sql`
- **Migration File**: `backend/add_price_columns.sql`
- **Changes**: Added `seater_price` and `sleeper_price` columns to the `Routes` table

### 2. Backend API Updates
- **File**: `backend/server.js`
- **New Endpoint**: `PUT /api/routes/:id/prices`
  - Updates seater_price and sleeper_price for a specific route
- **Updated Endpoints**:
  - `GET /api/routes` - Now returns seater_price and sleeper_price
  - `GET /api/routes/search` - Now includes seater_price and sleeper_price
  - `POST /api/routes` - Now accepts seater_price and sleeper_price when creating routes
  - `PUT /api/routes/:id` - Now accepts seater_price and sleeper_price when updating routes

### 3. Flutter App Updates
- **File**: `lib/services/database_helper.dart`
  - `updateRoutePrices()` - Now saves to backend database first, then updates local cache
  - `getAllRoutes()` - Now fetches from backend API first, with local cache as fallback
  - Added `resetRoutesCache()` method to force refresh after updates
  - Added `forceRefresh` parameter to `getAllRoutes()` for fresh data

- **File**: `lib/screens/route_management_page.dart`
  - Forces refresh from backend after price updates
  - Uses `forceRefresh: true` when fetching routes

- **File**: `lib/screens/client_home_page.dart`
  - Uses `forceRefresh: true` when loading routes to get latest prices

- **File**: `lib/screens/admin_home_page.dart`
  - Uses `forceRefresh: true` when loading routes to get latest prices

## How It Works

1. **Price Update Flow**:
   - Admin updates prices in Route Management page
   - `updateRoutePrices()` is called
   - Prices are saved to backend database via API
   - Local cache is reset
   - Route list is refreshed from backend

2. **Price Loading Flow**:
   - When any page loads routes, it calls `getAllRoutes(forceRefresh: true)`
   - Backend API is called first to get latest prices
   - If backend fails, falls back to local cache
   - Prices are displayed from the database

3. **Persistence**:
   - Prices are stored in the database permanently
   - Prices persist across page refreshes
   - Prices persist across app restarts
   - Prices are only changed when admin updates them

## Database Migration

To apply the database changes, run:

```bash
mysql -u your_username -p shahaji_tours < backend/add_price_columns.sql
```

Or manually execute the SQL commands in `backend/add_price_columns.sql`.

## Testing

1. Start the backend server
2. Run the database migration
3. Open the Route Management page
4. Update prices for a route
5. Refresh the page - prices should persist
6. Check the database to verify prices are stored
7. Restart the app - prices should still be there

## Notes

- Default prices: Seater = ₹500, Sleeper = ₹800
- If backend is unavailable, the app falls back to local cache
- Prices are stored as DECIMAL(10, 2) in the database
- All price updates are immediately saved to the database


