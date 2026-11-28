require('dotenv').config();
const express = require('express');
const cors = require('cors');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const Database = require('better-sqlite3');
const path = require('path');
const fs = require('fs');

const app = express();
const PORT = Number(process.env.PORT || 8080);
const JWT_SECRET = process.env.JWT_SECRET || 'development-only-change-this-secret';
const dbFile = path.resolve(process.env.DATABASE_FILE || './data/msdnow.sqlite');
fs.mkdirSync(path.dirname(dbFile), { recursive: true });
const db = new Database(dbFile);
db.pragma('journal_mode = WAL');
db.pragma('foreign_keys = ON');
app.use(cors({ origin: process.env.CORS_ORIGIN || true }));
app.use(express.json({ limit: '1mb' }));
app.use(express.static(path.join(__dirname, 'public')));

// Pilot schema. For production multi-branch scale, migrate to managed PostgreSQL.
db.exec(`
CREATE TABLE IF NOT EXISTS users (id INTEGER PRIMARY KEY, name TEXT NOT NULL, email TEXT UNIQUE NOT NULL, password_hash TEXT NOT NULL, role TEXT NOT NULL DEFAULT 'admin', created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP);
CREATE TABLE IF NOT EXISTS products (id INTEGER PRIMARY KEY, name TEXT NOT NULL, category TEXT NOT NULL, brand TEXT DEFAULT '', model TEXT DEFAULT '', description TEXT DEFAULT '', specs TEXT DEFAULT '', selling_price INTEGER NOT NULL, wholesale_cost INTEGER, active INTEGER NOT NULL DEFAULT 1, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP);
CREATE TABLE IF NOT EXISTS suppliers (id INTEGER PRIMARY KEY, name TEXT NOT NULL, contact TEXT DEFAULT '', location TEXT DEFAULT '', notes TEXT DEFAULT '', active INTEGER NOT NULL DEFAULT 1);
CREATE TABLE IF NOT EXISTS riders (id INTEGER PRIMARY KEY, name TEXT NOT NULL, phone TEXT NOT NULL, vehicle TEXT DEFAULT '', zone TEXT DEFAULT '', active INTEGER NOT NULL DEFAULT 1);
CREATE TABLE IF NOT EXISTS orders (id INTEGER PRIMARY KEY, order_code TEXT UNIQUE NOT NULL, customer_name TEXT NOT NULL, phone TEXT NOT NULL, address TEXT NOT NULL, pin_code TEXT NOT NULL, items_json TEXT NOT NULL, subtotal INTEGER NOT NULL, delivery_charge INTEGER NOT NULL DEFAULT 0, total INTEGER NOT NULL, payment_method TEXT NOT NULL, payment_status TEXT NOT NULL DEFAULT 'pending', status TEXT NOT NULL DEFAULT 'PLACED', supplier_id INTEGER, rider_id INTEGER, delivery_slot TEXT DEFAULT '', notes TEXT DEFAULT '', created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, FOREIGN KEY(supplier_id) REFERENCES suppliers(id), FOREIGN KEY(rider_id) REFERENCES riders(id));
CREATE TABLE IF NOT EXISTS order_events (id INTEGER PRIMARY KEY, order_id INTEGER NOT NULL, status TEXT NOT NULL, note TEXT DEFAULT '', created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, FOREIGN KEY(order_id) REFERENCES orders(id) ON DELETE CASCADE);
`);

const adminEmail = process.env.ADMIN_EMAIL || 'admin@msdnow.in';
const adminPassword = process.env.ADMIN_PASSWORD || 'ChangeMe-Immediately-123!';
if (!db.prepare('SELECT id FROM users WHERE email=?').get(adminEmail)) {
  db.prepare('INSERT INTO users(name,email,password_hash,role) VALUES(?,?,?,?)').run(process.env.ADMIN_NAME || 'MsdNow Admin', adminEmail, bcrypt.hashSync(adminPassword, 12), 'admin');
}
const productCount = db.prepare('SELECT COUNT(*) n FROM products').get().n;
if (!productCount) {
  const seed = db.prepare('INSERT INTO products(name,category,brand,model,description,specs,selling_price,wholesale_cost) VALUES(?,?,?,?,?,?,?,?)');
  const rows = [
    ['Samsung Galaxy A55 5G','Smartphone','Samsung','A55 5G','Availability and final price confirmed before purchase','8GB RAM • 256GB • 5000mAh',34999,32000],
    ['Redmi Note 13 5G','Smartphone','Redmi','Note 13 5G','Order-based sourcing','8GB RAM • 256GB',24999,22500],
    ['Smart LED TV 43 inch','TV','Various','43 inch','Brand/model confirmed before purchase','Smart TV • 4K-ready',21999,19500],
    ['1.5 Ton Inverter AC','AC','Various','1.5T Inverter','Installation subject to service partner availability','Inverter • 5 Star options',38990,35000],
    ['Double Door Refrigerator','Fridge','Various','300L class','Delivery slot confirmed after supplier check','Frost-free • approx. 300L',28990,26000],
    ['Convection Microwave','Microwave','Various','28L','Order-based sourcing','28L • Convection',12490,11000],
    ['Front Load Washing Machine','Washing Machine','Various','7kg','Delivery and installation confirmed separately','7kg • Fully automatic',31990,28500]
  ];
  const tx = db.transaction(() => rows.forEach(r => seed.run(...r))); tx();
}

const ORDER_STATUSES = ['PLACED','VERIFYING','CONFIRMED','PURCHASING','READY','OUT_FOR_DELIVERY','DELIVERED','CANCELLED','RETURN_REQUESTED','REFUNDED'];
const safeOrder = o => ({ ...o, items: JSON.parse(o.items_json || '[]'), items_json: undefined });
function auth(req,res,next) {
  const token = (req.headers.authorization || '').replace(/^Bearer\s+/i,'');
  try { const payload = jwt.verify(token, JWT_SECRET); req.user = payload; next(); }
  catch { res.status(401).json({ error: 'Authentication required' }); }
}
function adminOnly(req,res,next) { if (req.user?.role !== 'admin') return res.status(403).json({error:'Admin access required'}); next(); }
function cleanText(v, max=500) { return String(v ?? '').trim().slice(0,max); }

app.get('/api/health', (_req,res) => res.json({ ok:true, service:'MsdNow API', time:new Date().toISOString() }));
app.post('/api/auth/login', (req,res) => {
  const email = cleanText(req.body.email,160).toLowerCase(); const password = String(req.body.password || '');
  const user = db.prepare('SELECT * FROM users WHERE email=?').get(email);
  if (!user || !bcrypt.compareSync(password,user.password_hash)) return res.status(401).json({error:'Email or password is incorrect'});
  const token = jwt.sign({id:user.id,email:user.email,role:user.role,name:user.name},JWT_SECRET,{expiresIn:'8h'});
  res.json({token,user:{id:user.id,name:user.name,email:user.email,role:user.role},expiresIn:28800});
});
app.get('/api/products', (req,res) => {
  const {category,search} = req.query; let sql='SELECT id,name,category,brand,model,description,specs,selling_price,active FROM products WHERE active=1'; const args=[];
  if(category){sql+=' AND category=?';args.push(cleanText(category,80));}
  if(search){sql+=' AND (name LIKE ? OR brand LIKE ? OR model LIKE ?)';const q='%'+cleanText(search,100)+'%';args.push(q,q,q);}
  res.json(db.prepare(sql+' ORDER BY id DESC').all(...args));
});
app.get('/api/products/:id', (req,res) => { const p=db.prepare('SELECT id,name,category,brand,model,description,specs,selling_price,active FROM products WHERE id=? AND active=1').get(Number(req.params.id)); if(!p)return res.status(404).json({error:'Product not found'});res.json(p); });
// Public order intake. Price is recalculated from the database; client totals are never trusted.
app.post('/api/orders', (req,res) => {
  const b=req.body||{}; const customer_name=cleanText(b.customer_name,120), phone=cleanText(b.phone,20), address=cleanText(b.address,600), pin=cleanText(b.pin_code,10);
  if(!customer_name||!/^\+?[0-9\s-]{10,16}$/.test(phone)||!address||!/^\d{6}$/.test(pin)||!Array.isArray(b.items)||!b.items.length) return res.status(400).json({error:'Name, valid phone, full address, 6-digit PIN and items are required'});
  const items=[]; let subtotal=0;
  for(const item of b.items){ const p=db.prepare('SELECT id,name,category,selling_price FROM products WHERE id=? AND active=1').get(Number(item.product_id)); const qty=Math.max(1,Math.min(10,Number.parseInt(item.quantity,10)||1)); if(!p)return res.status(400).json({error:'One or more products are unavailable'}); items.push({product_id:p.id,name:p.name,category:p.category,unit_price:p.selling_price,quantity:qty,line_total:p.selling_price*qty}); subtotal+=p.selling_price*qty; }
  const payment=['COD','UPI','CARD'].includes(b.payment_method)?b.payment_method:'COD'; const delivery=Number.isInteger(b.delivery_charge)?Math.max(0,b.delivery_charge):0; const total=subtotal+delivery;
  const code='MSDN'+Date.now().toString().slice(-10);
  const insert=db.prepare(`INSERT INTO orders(order_code,customer_name,phone,address,pin_code,items_json,subtotal,delivery_charge,total,payment_method,status,notes) VALUES(?,?,?,?,?,?,?,?,?,?,?,?)`);
  const result=insert.run(code,customer_name,phone,address,pin,JSON.stringify(items),subtotal,delivery,total,payment,'PLACED',cleanText(b.notes,500));
  db.prepare('INSERT INTO order_events(order_id,status,note) VALUES(?,?,?)').run(result.lastInsertRowid,'PLACED','Order received; availability and delivery date pending verification');
  res.status(201).json({order_code:code,status:'PLACED',subtotal,delivery_charge:delivery,total,payment_method:payment,message:'Order request received. MsdNow will confirm product availability and delivery date.'});
});
app.get('/api/orders/track/:code', (req,res) => { const o=db.prepare('SELECT order_code,status,payment_status,total,created_at,updated_at FROM orders WHERE order_code=?').get(cleanText(req.params.code,40)); if(!o)return res.status(404).json({error:'Order not found'}); const events=db.prepare('SELECT status,note,created_at FROM order_events WHERE order_id=(SELECT id FROM orders WHERE order_code=?) ORDER BY id').all(o.order_code);res.json({...o,events}); });

app.use('/api/admin',auth,adminOnly);
app.get('/api/admin/summary',(_req,res)=>{
  const total=db.prepare('SELECT COUNT(*) n FROM orders').get().n; const pending=db.prepare("SELECT COUNT(*) n FROM orders WHERE status NOT IN ('DELIVERED','CANCELLED','REFUNDED')").get().n; const delivered=db.prepare("SELECT COUNT(*) n FROM orders WHERE status='DELIVERED'").get().n; const revenue=db.prepare("SELECT COALESCE(SUM(total),0) n FROM orders WHERE status='DELIVERED'").get().n;
  res.json({total_orders:total,pending_orders:pending,delivered_orders:delivered,delivered_revenue:revenue,products:db.prepare('SELECT COUNT(*) n FROM products WHERE active=1').get().n,suppliers:db.prepare('SELECT COUNT(*) n FROM suppliers WHERE active=1').get().n,riders:db.prepare('SELECT COUNT(*) n FROM riders WHERE active=1').get().n});
});
app.get('/api/admin/orders',(req,res)=>{const status=cleanText(req.query.status,40);let rows=status?db.prepare('SELECT * FROM orders WHERE status=? ORDER BY id DESC').all(status):db.prepare('SELECT * FROM orders ORDER BY id DESC LIMIT 300').all();res.json(rows.map(safeOrder));});
app.patch('/api/admin/orders/:id',(req,res)=>{
  const id=Number(req.params.id), status=cleanText(req.body.status,40); if(!ORDER_STATUSES.includes(status))return res.status(400).json({error:'Invalid order status'});
  const existing=db.prepare('SELECT id FROM orders WHERE id=?').get(id);if(!existing)return res.status(404).json({error:'Order not found'});
  const supplier_id=req.body.supplier_id?Number(req.body.supplier_id):null, rider_id=req.body.rider_id?Number(req.body.rider_id):null;
  db.prepare('UPDATE orders SET status=?,supplier_id=?,rider_id=?,updated_at=CURRENT_TIMESTAMP WHERE id=?').run(status,supplier_id,rider_id,id);
  db.prepare('INSERT INTO order_events(order_id,status,note) VALUES(?,?,?)').run(id,status,cleanText(req.body.note,300));
  res.json({ok:true});
});
app.get('/api/admin/products',(_req,res)=>res.json(db.prepare('SELECT * FROM products ORDER BY id DESC').all()));
app.post('/api/admin/products',(req,res)=>{const b=req.body||{};const name=cleanText(b.name,160),category=cleanText(b.category,80),price=Number(b.selling_price),cost=b.wholesale_cost===''||b.wholesale_cost==null?null:Number(b.wholesale_cost);if(!name||!category||!Number.isInteger(price)||price<1)return res.status(400).json({error:'Name, category and valid selling price required'});const r=db.prepare('INSERT INTO products(name,category,brand,model,description,specs,selling_price,wholesale_cost) VALUES(?,?,?,?,?,?,?,?)').run(name,category,cleanText(b.brand,80),cleanText(b.model,80),cleanText(b.description,500),cleanText(b.specs,300),price,cost);res.status(201).json({id:r.lastInsertRowid});});
app.patch('/api/admin/products/:id',(req,res)=>{const b=req.body||{},id=Number(req.params.id);const p=db.prepare('SELECT * FROM products WHERE id=?').get(id);if(!p)return res.status(404).json({error:'Product not found'});db.prepare('UPDATE products SET name=?,category=?,brand=?,model=?,description=?,specs=?,selling_price=?,wholesale_cost=?,active=? WHERE id=?').run(cleanText(b.name??p.name,160),cleanText(b.category??p.category,80),cleanText(b.brand??p.brand,80),cleanText(b.model??p.model,80),cleanText(b.description??p.description,500),cleanText(b.specs??p.specs,300),Number(b.selling_price??p.selling_price),b.wholesale_cost===undefined?p.wholesale_cost:(b.wholesale_cost===''?null:Number(b.wholesale_cost)),b.active===undefined?p.active:(b.active?1:0),id);res.json({ok:true});});
app.get('/api/admin/suppliers',(_req,res)=>res.json(db.prepare('SELECT * FROM suppliers ORDER BY name').all()));
app.post('/api/admin/suppliers',(req,res)=>{const b=req.body||{};if(!cleanText(b.name,120))return res.status(400).json({error:'Supplier name required'});const r=db.prepare('INSERT INTO suppliers(name,contact,location,notes) VALUES(?,?,?,?)').run(cleanText(b.name,120),cleanText(b.contact,40),cleanText(b.location,120),cleanText(b.notes,300));res.status(201).json({id:r.lastInsertRowid});});
app.get('/api/admin/riders',(_req,res)=>res.json(db.prepare('SELECT * FROM riders ORDER BY name').all()));
app.post('/api/admin/riders',(req,res)=>{const b=req.body||{};if(!cleanText(b.name,120)||!cleanText(b.phone,20))return res.status(400).json({error:'Rider name and phone required'});const r=db.prepare('INSERT INTO riders(name,phone,vehicle,zone) VALUES(?,?,?,?)').run(cleanText(b.name,120),cleanText(b.phone,20),cleanText(b.vehicle,60),cleanText(b.zone,100));res.status(201).json({id:r.lastInsertRowid});});
app.get('/api/admin/export/orders.csv',(_req,res)=>{const rows=db.prepare('SELECT order_code,customer_name,phone,address,pin_code,total,payment_method,payment_status,status,created_at FROM orders ORDER BY id DESC').all();const esc=v=>'"'+String(v??'').replace(/"/g,'""')+'"';res.type('text/csv').attachment('msdnow-orders.csv').send([Object.keys(rows[0]||{order_code:'',customer_name:'',phone:'',address:'',pin_code:'',total:'',payment_method:'',payment_status:'',status:'',created_at:''}).join(','),...rows.map(r=>Object.values(r).map(esc).join(','))].join('\n'));});
app.get('*',(req,res)=>res.sendFile(path.join(__dirname,'public','index.html')));
app.listen(PORT,()=>console.log(`MsdNow API/Admin running at http://localhost:${PORT}`));
