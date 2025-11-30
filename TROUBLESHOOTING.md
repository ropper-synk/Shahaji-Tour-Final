# Troubleshooting: Price Updates Not Reflecting

## Quick Checks

### 1. Verify Database Columns Exist

Run this SQL query to check if the columns exist:
```sql
USE shahaji_tours;
DESCRIBE Routes;
```

You should see `seater_price` and `sleeper_price` columns. If not, run the migration:
```bash
mysql -u your_username -p shahaji_tours < backend/add_price_columns.sql
```

Or run the SQL file: `backend/check_price_columns.sql`

### 2. Check Backend Server Logs

When you update prices, you should see in the backend console:
- `📝 Updating route prices - ID: X, Seater: Y, Sleeper: Z`
- `✅ Route prices updated: ID X`
- `✅ Verified in DB: Seater: ₹Y, Sleeper: ₹Z`

If you see errors, check:
- Database connection
- Column names match exactly
- Route ID exists in database

### 3. Check Flutter Console Logs

When updating prices, you should see:
- `🔄 Updating prices for route ID: X`
- `✅ Route prices updated locally: ID X`
- `✅ Route prices updated on backend: ID X` (if backend works)
- `⚠️ Backend update failed` (if backend doesn't work)

### 4. Common Issues

#### Issue: Backend update fails silently
**Solution**: Check if database columns exist (see step 1)

#### Issue: Prices update locally but not in database
**Solution**: 
1. Check backend server is running
2. Check backend console for errors
3. Verify database connection in `backend/config.js`

#### Issue: Prices don't show in UI
**Solution**:
1. Pull down to refresh the route list
2. Check Flutter console for errors
3. Verify route IDs match between frontend and backend

### 5. Manual Database Check

Run this to see current prices in database:
```sql
SELECT id, from_location, to_location, seater_price, sleeper_price 
FROM Routes;
```

### 6. Test Backend API Directly

Test the update endpoint directly:
```bash
curl -X PUT http://localhost:3000/api/routes/1/prices \
  -H "Content-Type: application/json" \
  -d '{"seater_price": 600, "sleeper_price": 900}'
```

Should return:
```json
{
  "success": true,
  "message": "Route prices updated successfully"
}
```

### 7. Force Refresh

In the Route Management page:
- Pull down to refresh
- Or navigate away and come back
- Or restart the app

## Still Not Working?

1. **Check database migration was run**
2. **Restart backend server** after migration
3. **Clear Flutter app cache** (uninstall and reinstall)
4. **Check network connectivity** between Flutter app and backend
5. **Verify baseUrl in database_helper.dart** matches your backend URL


