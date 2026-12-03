PRAGMA user_version = 10;
BEGIN TRANSACTION;
CREATE TABLE audit_logs (
        id INTEGER PRIMARY KEY,
        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
        actor_user_id INTEGER,
        actor_name TEXT NOT NULL,
        action TEXT NOT NULL,
        target TEXT NOT NULL DEFAULT '',
        details TEXT NOT NULL DEFAULT ''
      );
INSERT INTO "audit_logs" VALUES(1,'2026-12-01 14:51:18',1,'Admin','backup_export','Unencrypted backup','');
CREATE TABLE auth_lockouts (
        scope TEXT NOT NULL,
        subject_id INTEGER NOT NULL,
        failed_attempts INTEGER NOT NULL DEFAULT 0 CHECK (failed_attempts >= 0),
        lock_level INTEGER NOT NULL DEFAULT 0 CHECK (lock_level >= 0),
        lock_until_wall_ms INTEGER NOT NULL DEFAULT 0,
        lock_until_elapsed_ms INTEGER NOT NULL DEFAULT 0,
        lock_duration_ms INTEGER NOT NULL DEFAULT 0,
        boot_id TEXT NOT NULL DEFAULT '',
        PRIMARY KEY (scope, subject_id)
      );
CREATE TABLE categories (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    sort_order INTEGER NOT NULL DEFAULT 0,
    is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
    is_default INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0, 1))
  );
INSERT INTO "categories" VALUES(1,'Engine',0,1,1);
INSERT INTO "categories" VALUES(2,'Transmission and Drive',1,1,1);
INSERT INTO "categories" VALUES(3,'Brakes',2,1,1);
INSERT INTO "categories" VALUES(4,'Tires and Wheels',3,1,1);
INSERT INTO "categories" VALUES(5,'Electrical and Battery',4,1,1);
INSERT INTO "categories" VALUES(6,'Lights and Bulbs',5,1,1);
INSERT INTO "categories" VALUES(7,'Suspension',6,1,1);
INSERT INTO "categories" VALUES(8,'Filters',7,1,1);
INSERT INTO "categories" VALUES(9,'Oils and Lubricants',8,1,1);
INSERT INTO "categories" VALUES(10,'Body and Frame',9,1,1);
INSERT INTO "categories" VALUES(11,'Cables and Controls',10,1,1);
INSERT INTO "categories" VALUES(12,'Accessories',11,1,1);
INSERT INTO "categories" VALUES(13,'Tools',12,1,1);
INSERT INTO "categories" VALUES(14,'Others',13,1,1);
CREATE TABLE category_migration_log (
    id INTEGER PRIMARY KEY,
    from_category TEXT NOT NULL,
    to_category TEXT NOT NULL,
    product_count INTEGER NOT NULL CHECK (product_count >= 0),
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
  );
CREATE TABLE products (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    barcode TEXT NOT NULL UNIQUE,
    category TEXT NOT NULL,
    category_id INTEGER NOT NULL REFERENCES categories(id),
    cost INTEGER NOT NULL CHECK (cost >= 0),
    price INTEGER NOT NULL CHECK (price >= 0),
    stock INTEGER NOT NULL DEFAULT 0 CHECK (stock >= 0),
    low_stock_level INTEGER NOT NULL DEFAULT 0 CHECK (low_stock_level >= 0)
  , archived INTEGER NOT NULL DEFAULT 0 CHECK (archived IN (0, 1)));
INSERT INTO "products" VALUES(1,'Spark Plug NGK C7HSA','JRT-0001','Engine',1,8000,13000,3,5,0);
INSERT INTO "products" VALUES(2,'Piston Ring Set 125cc','JRT-0002','Engine',1,26000,39000,18,5,0);
INSERT INTO "products" VALUES(3,'Cylinder Block Kit 150cc','JRT-0003','Engine',1,180000,245000,5,5,0);
INSERT INTO "products" VALUES(4,'Oil Filter HF131','JRT-0004','Filters',8,9000,15000,9,5,0);
INSERT INTO "products" VALUES(5,'Air Filter Element','JRT-0005','Filters',8,14000,22000,7,5,0);
INSERT INTO "products" VALUES(6,'Clutch Plate Set 125cc','JRT-0006','Transmission and Drive',2,42000,65000,12,5,0);
INSERT INTO "products" VALUES(7,'Drive Chain 428H','JRT-0007','Transmission and Drive',2,52000,78000,4,5,0);
INSERT INTO "products" VALUES(8,'Chain Sprocket Kit 428','JRT-0008','Transmission and Drive',2,65000,95000,6,5,0);
INSERT INTO "products" VALUES(9,'Front Brake Pad Set','JRT-0009','Brakes',3,23000,36000,10,5,0);
INSERT INTO "products" VALUES(10,'Rear Brake Shoe Set','JRT-0010','Brakes',3,18000,29000,2,5,0);
INSERT INTO "products" VALUES(11,'Front Tire 2.75-17','JRT-0011','Tires and Wheels',4,95000,132000,14,5,0);
INSERT INTO "products" VALUES(12,'Inner Tube 2.75-17','JRT-0012','Tires and Wheels',4,21000,32000,11,5,0);
INSERT INTO "products" VALUES(13,'Alloy Rim 17 inch','JRT-0013','Tires and Wheels',4,145000,198000,9,5,0);
INSERT INTO "products" VALUES(14,'Battery 12N5','JRT-0014','Electrical and Battery',5,105000,145000,8,5,0);
INSERT INTO "products" VALUES(15,'Rectifier Regulator','JRT-0015','Electrical and Battery',5,54000,79000,3,5,0);
INSERT INTO "products" VALUES(16,'10A Blade Fuse Pack','JRT-0016','Electrical and Battery',5,4500,9000,13,5,0);
INSERT INTO "products" VALUES(17,'Headlight Bulb HS1','JRT-0017','Lights and Bulbs',6,16000,26000,16,5,0);
INSERT INTO "products" VALUES(18,'Tail Light Assembly','JRT-0018','Lights and Bulbs',6,38000,56000,5,5,0);
INSERT INTO "products" VALUES(19,'Front Fork Seal Pair','JRT-0019','Suspension',7,12500,21000,22,5,0);
INSERT INTO "products" VALUES(20,'Rear Shock Absorber Pair','JRT-0020','Suspension',7,128000,175000,18,5,0);
INSERT INTO "products" VALUES(21,'Engine Oil 10W-40 1L','JRT-0021','Oils and Lubricants',9,27000,38000,10,5,0);
INSERT INTO "products" VALUES(22,'Gear Oil 120ml','JRT-0022','Oils and Lubricants',9,8000,13000,7,5,0);
INSERT INTO "products" VALUES(23,'Side Mirror Pair','JRT-0023','Body and Frame',10,34000,52000,6,5,0);
INSERT INTO "products" VALUES(24,'Throttle Cable','JRT-0024','Cables and Controls',11,14500,24000,12,5,0);
INSERT INTO "products" VALUES(25,'Clutch Cable','JRT-0025','Cables and Controls',11,15500,25000,8,5,0);
INSERT INTO "products" VALUES(26,'Handle Grip Pair','JRT-0026','Accessories',12,11000,18000,4,5,0);
INSERT INTO "products" VALUES(27,'Center Stand Spring','JRT-0027','Accessories',12,7000,13000,5,5,0);
INSERT INTO "products" VALUES(28,'Allen Key Set','JRT-0028','Tools',13,12000,20000,19,5,0);
INSERT INTO "products" VALUES(29,'12V Horn','JRT-0029','Electrical and Battery',5,26000,39000,3,5,0);
INSERT INTO "products" VALUES(30,'Footrest Rubber Pair','JRT-0030','Accessories',12,7500,14000,10,5,0);
CREATE TABLE sale_items (
    id INTEGER PRIMARY KEY,
    sale_id INTEGER NOT NULL REFERENCES sales (id),
    product_id INTEGER REFERENCES products (id) ON DELETE SET NULL,
    product_name TEXT NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price INTEGER NOT NULL CHECK (unit_price >= 0),
    unit_cost INTEGER CHECK (unit_cost IS NULL OR unit_cost >= 0),
    is_cost_estimated INTEGER NOT NULL DEFAULT 0 CHECK (is_cost_estimated IN (0, 1))
  );
INSERT INTO "sale_items" VALUES(1,1,2,'Piston Ring Set 125cc',2,39000,26000,0);
INSERT INTO "sale_items" VALUES(2,1,9,'Front Brake Pad Set',1,36000,23000,0);
INSERT INTO "sale_items" VALUES(3,1,18,'Tail Light Assembly',1,56000,38000,0);
INSERT INTO "sale_items" VALUES(4,2,9,'Front Brake Pad Set',1,36000,23000,0);
INSERT INTO "sale_items" VALUES(5,2,20,'Rear Shock Absorber Pair',1,175000,128000,0);
INSERT INTO "sale_items" VALUES(6,3,16,'10A Blade Fuse Pack',1,9000,4500,0);
INSERT INTO "sale_items" VALUES(7,3,1,'Spark Plug NGK C7HSA',1,13000,8000,0);
INSERT INTO "sale_items" VALUES(8,4,23,'Side Mirror Pair',2,52000,34000,0);
INSERT INTO "sale_items" VALUES(9,4,12,'Inner Tube 2.75-17',1,32000,21000,0);
INSERT INTO "sale_items" VALUES(10,5,30,'Footrest Rubber Pair',1,14000,7500,0);
INSERT INTO "sale_items" VALUES(11,5,23,'Side Mirror Pair',1,52000,34000,0);
INSERT INTO "sale_items" VALUES(12,6,7,'Drive Chain 428H',1,78000,52000,0);
INSERT INTO "sale_items" VALUES(13,6,4,'Oil Filter HF131',1,15000,9000,0);
INSERT INTO "sale_items" VALUES(14,6,23,'Side Mirror Pair',1,52000,34000,0);
INSERT INTO "sale_items" VALUES(15,7,14,'Battery 12N5',2,145000,105000,0);
INSERT INTO "sale_items" VALUES(16,7,15,'Rectifier Regulator',1,79000,54000,0);
INSERT INTO "sale_items" VALUES(17,8,21,'Engine Oil 10W-40 1L',1,38000,27000,0);
INSERT INTO "sale_items" VALUES(18,8,26,'Handle Grip Pair',1,18000,11000,0);
INSERT INTO "sale_items" VALUES(19,9,28,'Allen Key Set',1,20000,12000,0);
INSERT INTO "sale_items" VALUES(20,9,7,'Drive Chain 428H',1,78000,52000,0);
INSERT INTO "sale_items" VALUES(21,10,5,'Air Filter Element',2,22000,14000,0);
INSERT INTO "sale_items" VALUES(22,10,18,'Tail Light Assembly',1,56000,38000,0);
INSERT INTO "sale_items" VALUES(23,11,12,'Inner Tube 2.75-17',1,32000,21000,0);
INSERT INTO "sale_items" VALUES(24,11,29,'12V Horn',1,39000,26000,0);
INSERT INTO "sale_items" VALUES(25,11,28,'Allen Key Set',1,20000,12000,0);
INSERT INTO "sale_items" VALUES(26,12,19,'Front Fork Seal Pair',1,21000,12500,0);
INSERT INTO "sale_items" VALUES(27,12,10,'Rear Brake Shoe Set',1,29000,18000,0);
INSERT INTO "sale_items" VALUES(28,13,26,'Handle Grip Pair',2,18000,11000,0);
INSERT INTO "sale_items" VALUES(29,13,21,'Engine Oil 10W-40 1L',1,38000,27000,0);
INSERT INTO "sale_items" VALUES(30,14,3,'Cylinder Block Kit 150cc',1,245000,180000,0);
INSERT INTO "sale_items" VALUES(31,14,2,'Piston Ring Set 125cc',1,39000,26000,0);
INSERT INTO "sale_items" VALUES(32,15,10,'Rear Brake Shoe Set',1,29000,18000,0);
INSERT INTO "sale_items" VALUES(33,15,13,'Alloy Rim 17 inch',1,198000,145000,0);
INSERT INTO "sale_items" VALUES(34,16,17,'Headlight Bulb HS1',2,26000,16000,0);
INSERT INTO "sale_items" VALUES(35,16,24,'Throttle Cable',1,24000,14500,0);
INSERT INTO "sale_items" VALUES(36,16,3,'Cylinder Block Kit 150cc',1,245000,180000,0);
INSERT INTO "sale_items" VALUES(37,17,24,'Throttle Cable',1,24000,14500,0);
INSERT INTO "sale_items" VALUES(38,17,5,'Air Filter Element',1,22000,14000,0);
INSERT INTO "sale_items" VALUES(39,18,1,'Spark Plug NGK C7HSA',1,13000,8000,0);
INSERT INTO "sale_items" VALUES(40,18,16,'10A Blade Fuse Pack',1,9000,4500,0);
INSERT INTO "sale_items" VALUES(41,19,8,'Chain Sprocket Kit 428',2,95000,65000,0);
INSERT INTO "sale_items" VALUES(42,19,27,'Center Stand Spring',1,13000,7000,0);
INSERT INTO "sale_items" VALUES(43,20,15,'Rectifier Regulator',1,79000,54000,0);
INSERT INTO "sale_items" VALUES(44,20,8,'Chain Sprocket Kit 428',1,95000,65000,0);
INSERT INTO "sale_items" VALUES(45,21,22,'Gear Oil 120ml',1,13000,8000,0);
INSERT INTO "sale_items" VALUES(46,21,19,'Front Fork Seal Pair',1,21000,12500,0);
INSERT INTO "sale_items" VALUES(47,21,8,'Chain Sprocket Kit 428',1,95000,65000,0);
INSERT INTO "sale_items" VALUES(48,22,29,'12V Horn',2,39000,26000,0);
INSERT INTO "sale_items" VALUES(49,22,30,'Footrest Rubber Pair',1,14000,7500,0);
INSERT INTO "sale_items" VALUES(50,23,6,'Clutch Plate Set 125cc',1,65000,42000,0);
INSERT INTO "sale_items" VALUES(51,23,11,'Front Tire 2.75-17',1,132000,95000,0);
INSERT INTO "sale_items" VALUES(52,24,13,'Alloy Rim 17 inch',1,198000,145000,0);
INSERT INTO "sale_items" VALUES(53,24,22,'Gear Oil 120ml',1,13000,8000,0);
INSERT INTO "sale_items" VALUES(54,25,20,'Rear Shock Absorber Pair',2,175000,128000,0);
INSERT INTO "sale_items" VALUES(55,25,3,'Cylinder Block Kit 150cc',1,245000,180000,0);
INSERT INTO "sale_items" VALUES(56,26,27,'Center Stand Spring',1,13000,7000,0);
INSERT INTO "sale_items" VALUES(57,26,14,'Battery 12N5',1,145000,105000,0);
INSERT INTO "sale_items" VALUES(58,26,13,'Alloy Rim 17 inch',1,198000,145000,0);
INSERT INTO "sale_items" VALUES(59,27,4,'Oil Filter HF131',1,15000,9000,0);
INSERT INTO "sale_items" VALUES(60,27,25,'Clutch Cable',1,25000,15500,0);
INSERT INTO "sale_items" VALUES(61,28,11,'Front Tire 2.75-17',2,132000,95000,0);
INSERT INTO "sale_items" VALUES(62,28,6,'Clutch Plate Set 125cc',1,65000,42000,0);
INSERT INTO "sale_items" VALUES(63,29,18,'Tail Light Assembly',1,56000,38000,0);
INSERT INTO "sale_items" VALUES(64,29,17,'Headlight Bulb HS1',1,26000,16000,0);
INSERT INTO "sale_items" VALUES(65,30,25,'Clutch Cable',1,25000,15500,0);
INSERT INTO "sale_items" VALUES(66,30,28,'Allen Key Set',1,20000,12000,0);
CREATE TABLE sale_reversals (
        sale_id INTEGER PRIMARY KEY REFERENCES sales (id),
        admin_id INTEGER NOT NULL REFERENCES users (id),
        kind TEXT NOT NULL CHECK (kind IN ('voided', 'refunded')),
        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
      );
CREATE TABLE sales (
    id INTEGER PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users (id),
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    total INTEGER NOT NULL CHECK (total >= 0),
    discount INTEGER NOT NULL DEFAULT 0 CHECK (discount >= 0),
    cash_received INTEGER NOT NULL CHECK (cash_received >= 0),
    change INTEGER NOT NULL CHECK (change >= 0)
  , receipt_snapshot TEXT);
INSERT INTO "sales" VALUES(1,1,'2026-11-02T01:15:00',161500,8500,165000,3500,'{"id":1,"createdAt":"2026-11-02T09:15:00.000","cashier":"Admin","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Piston Ring Set 125cc","price":39000,"quantity":2},{"name":"Front Brake Pad Set","price":36000,"quantity":1},{"name":"Tail Light Assembly","price":56000,"quantity":1}],"total":161500,"discount":8500,"cash":165000}');
INSERT INTO "sales" VALUES(2,2,'2026-11-03T02:15:00',211000,0,215000,4000,'{"id":2,"createdAt":"2026-11-03T10:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Front Brake Pad Set","price":36000,"quantity":1},{"name":"Rear Shock Absorber Pair","price":175000,"quantity":1}],"total":211000,"discount":0,"cash":215000}');
INSERT INTO "sales" VALUES(3,2,'2026-11-04T03:15:00',22000,0,25000,3000,'{"id":3,"createdAt":"2026-11-04T11:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"10A Blade Fuse Pack","price":9000,"quantity":1},{"name":"Spark Plug NGK C7HSA","price":13000,"quantity":1}],"total":22000,"discount":0,"cash":25000}');
INSERT INTO "sales" VALUES(4,2,'2026-11-05T04:15:00',136000,0,140000,4000,'{"id":4,"createdAt":"2026-11-05T12:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Side Mirror Pair","price":52000,"quantity":2},{"name":"Inner Tube 2.75-17","price":32000,"quantity":1}],"total":136000,"discount":0,"cash":140000}');
INSERT INTO "sales" VALUES(5,1,'2026-11-06T05:15:00',66000,0,70000,4000,'{"id":5,"createdAt":"2026-11-06T13:15:00.000","cashier":"Admin","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Footrest Rubber Pair","price":14000,"quantity":1},{"name":"Side Mirror Pair","price":52000,"quantity":1}],"total":66000,"discount":0,"cash":70000}');
INSERT INTO "sales" VALUES(6,2,'2026-11-07T06:15:00',145000,0,145000,0,'{"id":6,"createdAt":"2026-11-07T14:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Drive Chain 428H","price":78000,"quantity":1},{"name":"Oil Filter HF131","price":15000,"quantity":1},{"name":"Side Mirror Pair","price":52000,"quantity":1}],"total":145000,"discount":0,"cash":145000}');
INSERT INTO "sales" VALUES(7,2,'2026-11-08T07:15:00',369000,0,370000,1000,'{"id":7,"createdAt":"2026-11-08T15:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Battery 12N5","price":145000,"quantity":2},{"name":"Rectifier Regulator","price":79000,"quantity":1}],"total":369000,"discount":0,"cash":370000}');
INSERT INTO "sales" VALUES(8,2,'2026-11-09T08:15:00',53200,2800,55000,1800,'{"id":8,"createdAt":"2026-11-09T16:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Engine Oil 10W-40 1L","price":38000,"quantity":1},{"name":"Handle Grip Pair","price":18000,"quantity":1}],"total":53200,"discount":2800,"cash":55000}');
INSERT INTO "sales" VALUES(9,1,'2026-11-10T09:15:00',98000,0,100000,2000,'{"id":9,"createdAt":"2026-11-10T17:15:00.000","cashier":"Admin","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Allen Key Set","price":20000,"quantity":1},{"name":"Drive Chain 428H","price":78000,"quantity":1}],"total":98000,"discount":0,"cash":100000}');
INSERT INTO "sales" VALUES(10,2,'2026-11-11T01:15:00',100000,0,100000,0,'{"id":10,"createdAt":"2026-11-11T09:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Air Filter Element","price":22000,"quantity":2},{"name":"Tail Light Assembly","price":56000,"quantity":1}],"total":100000,"discount":0,"cash":100000}');
INSERT INTO "sales" VALUES(11,2,'2026-11-12T02:15:00',91000,0,95000,4000,'{"id":11,"createdAt":"2026-11-12T10:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Inner Tube 2.75-17","price":32000,"quantity":1},{"name":"12V Horn","price":39000,"quantity":1},{"name":"Allen Key Set","price":20000,"quantity":1}],"total":91000,"discount":0,"cash":95000}');
INSERT INTO "sales" VALUES(12,2,'2026-11-13T03:15:00',50000,0,50000,0,'{"id":12,"createdAt":"2026-11-13T11:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Front Fork Seal Pair","price":21000,"quantity":1},{"name":"Rear Brake Shoe Set","price":29000,"quantity":1}],"total":50000,"discount":0,"cash":50000}');
INSERT INTO "sales" VALUES(13,1,'2026-11-14T04:15:00',74000,0,75000,1000,'{"id":13,"createdAt":"2026-11-14T12:15:00.000","cashier":"Admin","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Handle Grip Pair","price":18000,"quantity":2},{"name":"Engine Oil 10W-40 1L","price":38000,"quantity":1}],"total":74000,"discount":0,"cash":75000}');
INSERT INTO "sales" VALUES(14,2,'2026-11-15T05:15:00',284000,0,285000,1000,'{"id":14,"createdAt":"2026-11-15T13:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Cylinder Block Kit 150cc","price":245000,"quantity":1},{"name":"Piston Ring Set 125cc","price":39000,"quantity":1}],"total":284000,"discount":0,"cash":285000}');
INSERT INTO "sales" VALUES(15,2,'2026-11-16T06:15:00',215650,11350,220000,4350,'{"id":15,"createdAt":"2026-11-16T14:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Rear Brake Shoe Set","price":29000,"quantity":1},{"name":"Alloy Rim 17 inch","price":198000,"quantity":1}],"total":215650,"discount":11350,"cash":220000}');
INSERT INTO "sales" VALUES(16,2,'2026-11-17T07:15:00',321000,0,325000,4000,'{"id":16,"createdAt":"2026-11-17T15:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Headlight Bulb HS1","price":26000,"quantity":2},{"name":"Throttle Cable","price":24000,"quantity":1},{"name":"Cylinder Block Kit 150cc","price":245000,"quantity":1}],"total":321000,"discount":0,"cash":325000}');
INSERT INTO "sales" VALUES(17,1,'2026-11-18T08:15:00',46000,0,50000,4000,'{"id":17,"createdAt":"2026-11-18T16:15:00.000","cashier":"Admin","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Throttle Cable","price":24000,"quantity":1},{"name":"Air Filter Element","price":22000,"quantity":1}],"total":46000,"discount":0,"cash":50000}');
INSERT INTO "sales" VALUES(18,2,'2026-11-19T09:15:00',22000,0,25000,3000,'{"id":18,"createdAt":"2026-11-19T17:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Spark Plug NGK C7HSA","price":13000,"quantity":1},{"name":"10A Blade Fuse Pack","price":9000,"quantity":1}],"total":22000,"discount":0,"cash":25000}');
INSERT INTO "sales" VALUES(19,2,'2026-11-20T01:15:00',203000,0,205000,2000,'{"id":19,"createdAt":"2026-11-20T09:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Chain Sprocket Kit 428","price":95000,"quantity":2},{"name":"Center Stand Spring","price":13000,"quantity":1}],"total":203000,"discount":0,"cash":205000}');
INSERT INTO "sales" VALUES(20,2,'2026-11-21T02:15:00',174000,0,175000,1000,'{"id":20,"createdAt":"2026-11-21T10:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Rectifier Regulator","price":79000,"quantity":1},{"name":"Chain Sprocket Kit 428","price":95000,"quantity":1}],"total":174000,"discount":0,"cash":175000}');
INSERT INTO "sales" VALUES(21,1,'2026-11-22T03:15:00',129000,0,130000,1000,'{"id":21,"createdAt":"2026-11-22T11:15:00.000","cashier":"Admin","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Gear Oil 120ml","price":13000,"quantity":1},{"name":"Front Fork Seal Pair","price":21000,"quantity":1},{"name":"Chain Sprocket Kit 428","price":95000,"quantity":1}],"total":129000,"discount":0,"cash":130000}');
INSERT INTO "sales" VALUES(22,2,'2026-11-23T04:15:00',87400,4600,90000,2600,'{"id":22,"createdAt":"2026-11-23T12:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"12V Horn","price":39000,"quantity":2},{"name":"Footrest Rubber Pair","price":14000,"quantity":1}],"total":87400,"discount":4600,"cash":90000}');
INSERT INTO "sales" VALUES(23,2,'2026-11-24T05:15:00',197000,0,200000,3000,'{"id":23,"createdAt":"2026-11-24T13:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Clutch Plate Set 125cc","price":65000,"quantity":1},{"name":"Front Tire 2.75-17","price":132000,"quantity":1}],"total":197000,"discount":0,"cash":200000}');
INSERT INTO "sales" VALUES(24,2,'2026-11-25T06:15:00',211000,0,215000,4000,'{"id":24,"createdAt":"2026-11-25T14:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Alloy Rim 17 inch","price":198000,"quantity":1},{"name":"Gear Oil 120ml","price":13000,"quantity":1}],"total":211000,"discount":0,"cash":215000}');
INSERT INTO "sales" VALUES(25,1,'2026-11-26T07:15:00',595000,0,595000,0,'{"id":25,"createdAt":"2026-11-26T15:15:00.000","cashier":"Admin","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Rear Shock Absorber Pair","price":175000,"quantity":2},{"name":"Cylinder Block Kit 150cc","price":245000,"quantity":1}],"total":595000,"discount":0,"cash":595000}');
INSERT INTO "sales" VALUES(26,2,'2026-11-27T08:15:00',356000,0,360000,4000,'{"id":26,"createdAt":"2026-11-27T16:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Center Stand Spring","price":13000,"quantity":1},{"name":"Battery 12N5","price":145000,"quantity":1},{"name":"Alloy Rim 17 inch","price":198000,"quantity":1}],"total":356000,"discount":0,"cash":360000}');
INSERT INTO "sales" VALUES(27,2,'2026-11-28T09:15:00',40000,0,40000,0,'{"id":27,"createdAt":"2026-11-28T17:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Oil Filter HF131","price":15000,"quantity":1},{"name":"Clutch Cable","price":25000,"quantity":1}],"total":40000,"discount":0,"cash":40000}');
INSERT INTO "sales" VALUES(28,2,'2026-11-29T01:15:00',329000,0,330000,1000,'{"id":28,"createdAt":"2026-11-29T09:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Front Tire 2.75-17","price":132000,"quantity":2},{"name":"Clutch Plate Set 125cc","price":65000,"quantity":1}],"total":329000,"discount":0,"cash":330000}');
INSERT INTO "sales" VALUES(29,1,'2026-11-30T02:15:00',77900,4100,80000,2100,'{"id":29,"createdAt":"2026-11-30T10:15:00.000","cashier":"Admin","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Tail Light Assembly","price":56000,"quantity":1},{"name":"Headlight Bulb HS1","price":26000,"quantity":1}],"total":77900,"discount":4100,"cash":80000}');
INSERT INTO "sales" VALUES(30,2,'2026-12-01T03:15:00',45000,0,45000,0,'{"id":30,"createdAt":"2026-12-01T11:15:00.000","cashier":"Sample Cashier","shopName":"JRT Sales Demo","address":"Sample shop · Philippines","footer":"Salamat po! Balik po kayo!","phone":"09170000000","tin":"000-000-000-000","returnPolicy":"Sample items only. Keep your receipt.","customer":null,"vehicle":null,"paymentMethod":"Cash","paperWidth":58,"copies":1,"showCashier":true,"showCustomer":true,"showBarcode":true,"showDisclaimer":false,"items":[{"name":"Clutch Cable","price":25000,"quantity":1},{"name":"Allen Key Set","price":20000,"quantity":1}],"total":45000,"discount":0,"cash":45000}');
CREATE TABLE settings (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    shop_name TEXT NOT NULL,
    address TEXT NOT NULL DEFAULT '',
    receipt_footer TEXT NOT NULL DEFAULT '',
    printer TEXT,
    auto_print INTEGER NOT NULL DEFAULT 0 CHECK (auto_print IN (0, 1))
  , auto_lock_minutes INTEGER NOT NULL DEFAULT 0 CHECK (auto_lock_minutes IN (0, 5, 15, 30)), phone TEXT NOT NULL DEFAULT '', tin TEXT NOT NULL DEFAULT '', return_policy TEXT NOT NULL DEFAULT '', paper_width INTEGER NOT NULL DEFAULT 58, receipt_copies INTEGER NOT NULL DEFAULT 1, show_cashier INTEGER NOT NULL DEFAULT 1, show_customer INTEGER NOT NULL DEFAULT 1, show_barcode INTEGER NOT NULL DEFAULT 1, show_disclaimer INTEGER NOT NULL DEFAULT 0);
INSERT INTO "settings" VALUES(1,'JRT Sales Demo','Sample shop · Philippines','Salamat po! Balik po kayo!',NULL,0,15,'09170000000','000-000-000-000','Sample items only. Keep your receipt.',58,1,1,1,1,0);
CREATE TABLE stock_logs (
    id INTEGER PRIMARY KEY,
    product_id INTEGER REFERENCES products (id) ON DELETE SET NULL,
    product_name TEXT NOT NULL,
    user_id INTEGER NOT NULL REFERENCES users (id),
    previous_stock INTEGER NOT NULL CHECK (previous_stock >= 0),
    new_stock INTEGER NOT NULL CHECK (new_stock >= 0),
    reason TEXT NOT NULL,
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    note TEXT NOT NULL DEFAULT '',
    reversed_log_id INTEGER REFERENCES stock_logs(id),
    previous_cost INTEGER,
    new_cost INTEGER
  );
INSERT INTO "stock_logs" VALUES(1,2,'Piston Ring Set 125cc',1,21,19,'Sale','2026-11-02T01:15:00','Sample receipt #1',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(2,9,'Front Brake Pad Set',1,12,11,'Sale','2026-11-02T01:15:00','Sample receipt #1',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(3,18,'Tail Light Assembly',1,8,7,'Sale','2026-11-02T01:15:00','Sample receipt #1',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(4,9,'Front Brake Pad Set',2,11,10,'Sale','2026-11-03T02:15:00','Sample receipt #2',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(5,20,'Rear Shock Absorber Pair',2,21,20,'Sale','2026-11-03T02:15:00','Sample receipt #2',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(6,16,'10A Blade Fuse Pack',2,15,14,'Sale','2026-11-04T03:15:00','Sample receipt #3',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(7,1,'Spark Plug NGK C7HSA',2,5,4,'Sale','2026-11-04T03:15:00','Sample receipt #3',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(8,23,'Side Mirror Pair',2,10,8,'Sale','2026-11-05T04:15:00','Sample receipt #4',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(9,12,'Inner Tube 2.75-17',2,13,12,'Sale','2026-11-05T04:15:00','Sample receipt #4',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(10,30,'Footrest Rubber Pair',1,12,11,'Sale','2026-11-06T05:15:00','Sample receipt #5',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(11,23,'Side Mirror Pair',1,8,7,'Sale','2026-11-06T05:15:00','Sample receipt #5',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(12,7,'Drive Chain 428H',2,6,5,'Sale','2026-11-07T06:15:00','Sample receipt #6',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(13,4,'Oil Filter HF131',2,11,10,'Sale','2026-11-07T06:15:00','Sample receipt #6',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(14,23,'Side Mirror Pair',2,7,6,'Sale','2026-11-07T06:15:00','Sample receipt #6',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(15,14,'Battery 12N5',2,11,9,'Sale','2026-11-08T07:15:00','Sample receipt #7',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(16,15,'Rectifier Regulator',2,5,4,'Sale','2026-11-08T07:15:00','Sample receipt #7',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(17,21,'Engine Oil 10W-40 1L',2,12,11,'Sale','2026-11-09T08:15:00','Sample receipt #8',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(18,26,'Handle Grip Pair',2,7,6,'Sale','2026-11-09T08:15:00','Sample receipt #8',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(19,28,'Allen Key Set',1,22,21,'Sale','2026-11-10T09:15:00','Sample receipt #9',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(20,7,'Drive Chain 428H',1,5,4,'Sale','2026-11-10T09:15:00','Sample receipt #9',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(21,5,'Air Filter Element',2,10,8,'Sale','2026-11-11T01:15:00','Sample receipt #10',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(22,18,'Tail Light Assembly',2,7,6,'Sale','2026-11-11T01:15:00','Sample receipt #10',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(23,12,'Inner Tube 2.75-17',2,12,11,'Sale','2026-11-12T02:15:00','Sample receipt #11',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(24,29,'12V Horn',2,6,5,'Sale','2026-11-12T02:15:00','Sample receipt #11',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(25,28,'Allen Key Set',2,21,20,'Sale','2026-11-12T02:15:00','Sample receipt #11',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(26,19,'Front Fork Seal Pair',2,24,23,'Sale','2026-11-13T03:15:00','Sample receipt #12',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(27,10,'Rear Brake Shoe Set',2,4,3,'Sale','2026-11-13T03:15:00','Sample receipt #12',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(28,26,'Handle Grip Pair',1,6,4,'Sale','2026-11-14T04:15:00','Sample receipt #13',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(29,21,'Engine Oil 10W-40 1L',1,11,10,'Sale','2026-11-14T04:15:00','Sample receipt #13',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(30,3,'Cylinder Block Kit 150cc',2,8,7,'Sale','2026-11-15T05:15:00','Sample receipt #14',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(31,2,'Piston Ring Set 125cc',2,19,18,'Sale','2026-11-15T05:15:00','Sample receipt #14',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(32,10,'Rear Brake Shoe Set',2,3,2,'Sale','2026-11-16T06:15:00','Sample receipt #15',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(33,13,'Alloy Rim 17 inch',2,12,11,'Sale','2026-11-16T06:15:00','Sample receipt #15',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(34,17,'Headlight Bulb HS1',2,19,17,'Sale','2026-11-17T07:15:00','Sample receipt #16',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(35,24,'Throttle Cable',2,14,13,'Sale','2026-11-17T07:15:00','Sample receipt #16',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(36,3,'Cylinder Block Kit 150cc',2,7,6,'Sale','2026-11-17T07:15:00','Sample receipt #16',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(37,24,'Throttle Cable',1,13,12,'Sale','2026-11-18T08:15:00','Sample receipt #17',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(38,5,'Air Filter Element',1,8,7,'Sale','2026-11-18T08:15:00','Sample receipt #17',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(39,1,'Spark Plug NGK C7HSA',2,4,3,'Sale','2026-11-19T09:15:00','Sample receipt #18',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(40,16,'10A Blade Fuse Pack',2,14,13,'Sale','2026-11-19T09:15:00','Sample receipt #18',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(41,8,'Chain Sprocket Kit 428',2,10,8,'Sale','2026-11-20T01:15:00','Sample receipt #19',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(42,27,'Center Stand Spring',2,7,6,'Sale','2026-11-20T01:15:00','Sample receipt #19',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(43,15,'Rectifier Regulator',2,4,3,'Sale','2026-11-21T02:15:00','Sample receipt #20',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(44,8,'Chain Sprocket Kit 428',2,8,7,'Sale','2026-11-21T02:15:00','Sample receipt #20',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(45,22,'Gear Oil 120ml',1,9,8,'Sale','2026-11-22T03:15:00','Sample receipt #21',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(46,19,'Front Fork Seal Pair',1,23,22,'Sale','2026-11-22T03:15:00','Sample receipt #21',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(47,8,'Chain Sprocket Kit 428',1,7,6,'Sale','2026-11-22T03:15:00','Sample receipt #21',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(48,29,'12V Horn',2,5,3,'Sale','2026-11-23T04:15:00','Sample receipt #22',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(49,30,'Footrest Rubber Pair',2,11,10,'Sale','2026-11-23T04:15:00','Sample receipt #22',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(50,6,'Clutch Plate Set 125cc',2,14,13,'Sale','2026-11-24T05:15:00','Sample receipt #23',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(51,11,'Front Tire 2.75-17',2,17,16,'Sale','2026-11-24T05:15:00','Sample receipt #23',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(52,13,'Alloy Rim 17 inch',2,11,10,'Sale','2026-11-25T06:15:00','Sample receipt #24',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(53,22,'Gear Oil 120ml',2,8,7,'Sale','2026-11-25T06:15:00','Sample receipt #24',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(54,20,'Rear Shock Absorber Pair',1,20,18,'Sale','2026-11-26T07:15:00','Sample receipt #25',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(55,3,'Cylinder Block Kit 150cc',1,6,5,'Sale','2026-11-26T07:15:00','Sample receipt #25',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(56,27,'Center Stand Spring',2,6,5,'Sale','2026-11-27T08:15:00','Sample receipt #26',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(57,14,'Battery 12N5',2,9,8,'Sale','2026-11-27T08:15:00','Sample receipt #26',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(58,13,'Alloy Rim 17 inch',2,10,9,'Sale','2026-11-27T08:15:00','Sample receipt #26',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(59,4,'Oil Filter HF131',2,10,9,'Sale','2026-11-28T09:15:00','Sample receipt #27',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(60,25,'Clutch Cable',2,10,9,'Sale','2026-11-28T09:15:00','Sample receipt #27',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(61,11,'Front Tire 2.75-17',2,16,14,'Sale','2026-11-29T01:15:00','Sample receipt #28',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(62,6,'Clutch Plate Set 125cc',2,13,12,'Sale','2026-11-29T01:15:00','Sample receipt #28',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(63,18,'Tail Light Assembly',1,6,5,'Sale','2026-11-30T02:15:00','Sample receipt #29',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(64,17,'Headlight Bulb HS1',1,17,16,'Sale','2026-11-30T02:15:00','Sample receipt #29',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(65,25,'Clutch Cable',2,9,8,'Sale','2026-12-01T03:15:00','Sample receipt #30',NULL,NULL,NULL);
INSERT INTO "stock_logs" VALUES(66,28,'Allen Key Set',2,20,19,'Sale','2026-12-01T03:15:00','Sample receipt #30',NULL,NULL,NULL);
CREATE TABLE users (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('admin', 'cashier')),
    pin_hash TEXT NOT NULL,
    must_change_pin INTEGER NOT NULL DEFAULT 1 CHECK (must_change_pin IN (0, 1)),
    active INTEGER NOT NULL DEFAULT 1 CHECK (active IN (0, 1))
  , pin_expires_at TEXT, pin_reset_by TEXT, pin_reset_at TEXT, recovery_hash TEXT, recovery_saved INTEGER NOT NULL DEFAULT 0 CHECK (recovery_saved IN (0, 1)), recovery_reminder_used INTEGER NOT NULL DEFAULT 0 CHECK (recovery_reminder_used IN (0, 1)));
INSERT INTO "users" VALUES(1,'Admin','admin','pbkdf2-sha256$150000$6YaLvJNpYhV5dD2EevTb9g==$PyaJDydrFM3I3bv20U1b4gFPhLMWzukNA6xYjtIcXFA=',1,1,NULL,NULL,NULL,NULL,0,0);
INSERT INTO "users" VALUES(2,'Sample Cashier','cashier','pbkdf2-sha256$150000$hAbh/vBf40ibk3NOmorfmg==$uH2ipcBT8Ox+qTA8iTfq5N86BBCRJLINgNQjg0gpMZQ=',0,1,NULL,NULL,NULL,NULL,0,0);
CREATE UNIQUE INDEX categories_name_unique ON categories (lower(trim(name)));
CREATE INDEX products_by_category ON products (category_id);
CREATE UNIQUE INDEX stock_logs_reversal ON stock_logs (reversed_log_id) WHERE reversed_log_id IS NOT NULL;
CREATE INDEX sales_by_date ON sales (created_at);
CREATE INDEX sale_items_by_sale ON sale_items (sale_id);
CREATE INDEX sale_items_by_product_sale ON sale_items (product_id, sale_id);
CREATE INDEX audit_logs_by_time ON audit_logs (created_at DESC, id DESC);
CREATE INDEX audit_logs_by_actor_action ON audit_logs (actor_user_id, action);
CREATE INDEX products_by_name ON products (name);
CREATE INDEX products_by_barcode ON products (barcode);
COMMIT;
