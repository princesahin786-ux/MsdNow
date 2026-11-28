# MsdNow Backend + Admin Panel (Pilot Starter)

This is a runnable starter backend and browser-based admin dashboard for the MsdNow Flutter MVP. It uses Node.js, Express and SQLite for a low-cost pilot. It is **not yet a production-ready commerce system** and must be configured, secured, tested and reviewed before accepting real customer payments/orders.

## Included
- Admin sign-in with bcrypt password hashing and 8-hour JWT.
- Product catalogue API; public API never returns wholesale cost.
- Admin product create/hide and private wholesale-cost visibility.
- Public order intake that recalculates prices from the server database (does not trust app totals).
- Order status updates and order event history.
- Supplier and rider contact registers.
- Dashboard summary and CSV order export.
- Demo product catalogue on first run.

## Requirements and start
1. Install Node.js 20 LTS or newer.
2. Extract this folder and open a terminal inside it.
3. Run `npm install`.
4. Copy `.env.example` to `.env`.
5. Set a long random `JWT_SECRET`, a unique admin email and a strong `ADMIN_PASSWORD` in `.env`.
6. Run `npm start`.
7. Open `http://localhost:8080` in a browser and sign in with the credentials from `.env`.

The SQLite database is created at `data/msdnow.sqlite`. Keep backups. Do not upload `.env` or the database to a public repository.

## API quick reference
- `GET /api/health`
- `POST /api/auth/login` JSON `{ "email":"...", "password":"..." }`
- `GET /api/products?category=Smartphone&search=Samsung`
- `GET /api/products/:id`
- `POST /api/orders` JSON example:

```json
{
  "customer_name": "Customer Name",
  "phone": "9876543210",
  "address": "Village, Post Office, District, West Bengal",
  "pin_code": "742101",
  "payment_method": "COD",
  "items": [{"product_id": 1, "quantity": 1}],
  "notes": "Call before delivery"
}
```

- `GET /api/orders/track/:orderCode`
- Admin endpoints require `Authorization: Bearer <token>`:
  - `GET /api/admin/summary`
  - `GET /api/admin/orders`
  - `PATCH /api/admin/orders/:id` JSON `{ "status":"VERIFYING", "note":"Checking stock with supplier" }`
  - `GET/POST /api/admin/products`
  - `PATCH /api/admin/products/:id`
  - `GET/POST /api/admin/suppliers`
  - `GET/POST /api/admin/riders`
  - `GET /api/admin/export/orders.csv`

Allowed order statuses: `PLACED`, `VERIFYING`, `CONFIRMED`, `PURCHASING`, `READY`, `OUT_FOR_DELIVERY`, `DELIVERED`, `CANCELLED`, `RETURN_REQUESTED`, `REFUNDED`.

## Flutter app integration
The existing Flutter MVP currently uses local sample products and a demo checkout. It does not call this backend yet. Connect it in a separate implementation step:
- Add the `http` package.
- Use `GET /api/products` for catalogue and `POST /api/orders` for checkout.
- Use `GET /api/orders/track/:code` for order status.
- Configure a real HTTPS API base URL; do not hard-code localhost on a customer device.
- Never put admin credentials, JWT signing secret, wholesale cost or payment gateway secret in the Flutter app.

Example order payload is documented above. For Android emulator development, `10.0.2.2` can reach the host computer's localhost; a physical phone needs the computer's LAN IP. Production must use HTTPS.

## Before public launch — essential work still required
1. Deploy to a managed server with HTTPS, firewall, monitoring, automated backups and secrets management.
2. Replace SQLite with managed PostgreSQL when moving beyond a small pilot; add migrations and tested backup/restore.
3. Add customer phone OTP authentication, consent/privacy notices, rate limiting, audit logs, role separation and account recovery.
4. Integrate a payment gateway (e.g. Razorpay) using server-side order creation, signed webhook verification, idempotency and refunds. The current UPI/COD fields are only order preferences; no money is collected.
5. Add PIN-code serviceability/zone and capacity rules. Do not promise one-day delivery until supplier stock, vehicle, route and installer are confirmed.
6. Add verified supplier purchasing workflow, serial/IMEI capture, GST-compliant invoices, warranty/returns and customer notifications.
7. Add rider login and secure assignment; this starter only stores rider records and does not provide GPS tracking.
8. Have a qualified developer and CA/legal adviser review security, GST, consumer-protection, privacy and e-waste requirements.

## Important operational note
For large appliances, arrange suitable goods vehicles and authorised installation partners. The delivery rider should not be treated as an appliance installer. Confirm exact model, final price, warranty, installation, delivery date and customer consent before changing an order to `CONFIRMED`.
