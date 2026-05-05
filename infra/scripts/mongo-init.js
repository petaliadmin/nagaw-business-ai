db = db.getSiblingDB('nagaw');

db.createUser({
  user: 'nagaw_app',
  pwd: process.env.MONGO_APP_PASSWORD,
  roles: [
    { role: 'readWrite', db: 'nagaw' }
  ]
});

db.createCollection('users');
db.createCollection('customers');
db.createCollection('products');
db.createCollection('invoices');
db.createCollection('quotes');
db.createCollection('conversations');
db.createCollection('audit_logs');

db.users.createIndex({ email: 1 }, { unique: true, sparse: true });
db.users.createIndex({ phone: 1 }, { unique: true, sparse: true });
db.customers.createIndex({ merchantId: 1, phone: 1 });
db.customers.createIndex({ merchantId: 1, name: 'text' });
db.invoices.createIndex({ merchantId: 1, createdAt: -1 });
db.invoices.createIndex({ merchantId: 1, status: 1 });
db.invoices.createIndex({ number: 1 }, { unique: true });
db.quotes.createIndex({ merchantId: 1, createdAt: -1 });
db.products.createIndex({ merchantId: 1, name: 'text' });
db.audit_logs.createIndex({ merchantId: 1, createdAt: -1 });
db.audit_logs.createIndex({ createdAt: 1 }, { expireAfterSeconds: 7776000 });

print('MongoDB initialized for Nagaw Business AI');
