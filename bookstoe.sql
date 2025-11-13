-- Switch to your database first:
-- CREATE DATABASE bookstore; USE bookstore;

-- 1. Drop existing tables if re-running
SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS audit_order;
DROP TABLE IF EXISTS reviews;
DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS inventory;
DROP TABLE IF EXISTS suppliers;
DROP TABLE IF EXISTS book_authors;
DROP TABLE IF EXISTS books;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS users;
SET FOREIGN_KEY_CHECKS = 1;

-- 2. Core tables

-- Users / Customers
CREATE TABLE users (
  user_id INT AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(50) NOT NULL UNIQUE,
  email VARCHAR(100) NOT NULL UNIQUE,
  full_name VARCHAR(150),
  password_hash VARCHAR(255), -- placeholder
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- Categories
CREATE TABLE categories (
  category_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE,
  description TEXT
) ENGINE=InnoDB;

-- Authors
CREATE TABLE authors (
  author_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(150) NOT NULL,
  bio TEXT
) ENGINE=InnoDB;

-- Books
CREATE TABLE books (
  book_id INT AUTO_INCREMENT PRIMARY KEY,
  isbn VARCHAR(20) UNIQUE,
  title VARCHAR(255) NOT NULL,
  category_id INT,
  price DECIMAL(9,2) NOT NULL,
  published_date DATE,
  pages INT,
  description TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (category_id) REFERENCES categories(category_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- Many-to-many: book_authors
CREATE TABLE book_authors (
  book_id INT,
  author_id INT,
  PRIMARY KEY (book_id, author_id),
  FOREIGN KEY (book_id) REFERENCES books(book_id) ON DELETE CASCADE,
  FOREIGN KEY (author_id) REFERENCES authors(author_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Suppliers
CREATE TABLE suppliers (
  supplier_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(150),
  contact_email VARCHAR(100),
  phone VARCHAR(30),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- Inventory (stock per book from supplier)
CREATE TABLE inventory (
  inventory_id INT AUTO_INCREMENT PRIMARY KEY,
  book_id INT NOT NULL,
  supplier_id INT,
  quantity INT DEFAULT 0,
  cost_price DECIMAL(9,2) DEFAULT 0.00,
  last_restocked TIMESTAMP NULL,
  FOREIGN KEY (book_id) REFERENCES books(book_id) ON DELETE CASCADE,
  FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- Orders
CREATE TABLE orders (
  order_id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  status ENUM('pending','processing','shipped','delivered','cancelled') DEFAULT 'pending',
  shipping_address TEXT,
  total_amount DECIMAL(10,2) DEFAULT 0.00,
  FOREIGN KEY (user_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

-- Order items
CREATE TABLE order_items (
  order_item_id INT AUTO_INCREMENT PRIMARY KEY,
  order_id INT NOT NULL,
  book_id INT NOT NULL,
  quantity INT NOT NULL,
  unit_price DECIMAL(9,2) NOT NULL,
  FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
  FOREIGN KEY (book_id) REFERENCES books(book_id)
) ENGINE=InnoDB;

-- Payments
CREATE TABLE payments (
  payment_id INT AUTO_INCREMENT PRIMARY KEY,
  order_id INT NOT NULL,
  paid_amount DECIMAL(10,2) NOT NULL,
  paid_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  method ENUM('card','paypal','netbanking','cash_on_delivery') DEFAULT 'card',
  status ENUM('completed','failed','refunded') DEFAULT 'completed',
  FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Reviews
CREATE TABLE reviews (
  review_id INT AUTO_INCREMENT PRIMARY KEY,
  book_id INT NOT NULL,
  user_id INT NOT NULL,
  rating TINYINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
  title VARCHAR(255),
  comment TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (book_id) REFERENCES books(book_id) ON DELETE CASCADE,
  FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Audit table to log order status changes
CREATE TABLE audit_order (
  audit_id INT AUTO_INCREMENT PRIMARY KEY,
  order_id INT,
  old_status VARCHAR(50),
  new_status VARCHAR(50),
  changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 3. Sample data (small but varied)
INSERT INTO users(username, email, full_name, password_hash) VALUES
('alice','alice@example.com','Alice Johnson','hash1'),
('bob','bob@example.com','Bob Smith','hash2'),
('charlie','charlie@example.com','Charlie Lee','hash3');

INSERT INTO categories(name, description) VALUES
('Fiction','Fictional books and novels'),
('Programming','Software development and programming'),
('Self-Help','Personal development and self-help');

INSERT INTO authors(name,bio) VALUES
('George Orwell','Author of dystopian novels'),
('Robert C. Martin','Uncle Bob - clean code author'),
('Yuval Noah Harari','Historian and author of Sapiens');

INSERT INTO books(isbn,title,category_id,price,published_date,pages,description) VALUES
('9780141036144','1984',(SELECT category_id FROM categories WHERE name='Fiction'),299.00,'1949-06-08',328,'Dystopian novel'),
('9780132350884','Clean Code',(SELECT category_id FROM categories WHERE name='Programming'),799.00,'2008-08-01',464,'A Handbook of Agile Software Craftsmanship'),
('9780062316097','Sapiens',(SELECT category_id FROM categories WHERE name='Self-Help'),499.00,'2011-01-01',443,'A Brief History of Humankind');

INSERT INTO book_authors(book_id,author_id) VALUES
((SELECT book_id FROM books WHERE title='1984'), (SELECT author_id FROM authors WHERE name='George Orwell')),
((SELECT book_id FROM books WHERE title='Clean Code'), (SELECT author_id FROM authors WHERE name='Robert C. Martin')),
((SELECT book_id FROM books WHERE title='Sapiens'), (SELECT author_id FROM authors WHERE name='Yuval Noah Harari'));

INSERT INTO suppliers(name,contact_email,phone) VALUES
('Global Books Pvt Ltd','sales@globalbooks.com','+91-9999999999'),
('Local Distributors','contact@localdist.com','+91-8888888888');

INSERT INTO inventory(book_id,supplier_id,quantity,cost_price,last_restocked) VALUES
((SELECT book_id FROM books WHERE title='1984'),1,50,150.00,NOW()),
((SELECT book_id FROM books WHERE title='Clean Code'),1,20,400.00,NOW()),
((SELECT book_id FROM books WHERE title='Sapiens'),2,30,250.00,NOW());

-- 4. Example order to work with
START TRANSACTION;
INSERT INTO orders(user_id,shipping_address,status,total_amount) VALUES
(1,'123, Maple Street, City','pending', 0.00);
SET @oid = LAST_INSERT_ID();

INSERT INTO order_items(order_id,book_id,quantity,unit_price) VALUES
(@oid, (SELECT book_id FROM books WHERE title='Clean Code'), 1, (SELECT price FROM books WHERE title='Clean Code')),
(@oid, (SELECT book_id FROM books WHERE title='Sapiens'), 2, (SELECT price FROM books WHERE title='Sapiens'));

-- update order total
UPDATE orders o
SET total_amount = (SELECT COALESCE(SUM(quantity * unit_price),0) FROM order_items WHERE order_id = o.order_id)
WHERE o.order_id = @oid;
COMMIT;

-- Add a payment
INSERT INTO payments(order_id,paid_amount,method,status) VALUES
(@oid, (SELECT total_amount FROM orders WHERE order_id=@oid), 'card', 'completed');

-- Add some reviews
INSERT INTO reviews(book_id,user_id,rating,title,comment) VALUES
((SELECT book_id FROM books WHERE title='Clean Code'), 2, 5, 'Must read','Excellent coding practices.'),
((SELECT book_id FROM books WHERE title='Sapiens'), 1, 4, 'Thought-provoking','Great overview of human history.');

-- 5. Indexes for performance
CREATE INDEX idx_books_title ON books(title);
CREATE INDEX idx_orders_user ON orders(user_id);
CREATE INDEX idx_inventory_book ON inventory(book_id);

-- 6. Views (useful summaries)
CREATE VIEW v_book_summary AS
SELECT b.book_id, b.title, b.isbn, b.price, c.name AS category,
       COALESCE(avg(r.rating),0) AS avg_rating,
       COALESCE(SUM(i.quantity),0) AS total_stock
FROM books b
LEFT JOIN categories c ON b.category_id = c.category_id
LEFT JOIN reviews r ON b.book_id = r.book_id
LEFT JOIN inventory i ON b.book_id = i.book_id
GROUP BY b.book_id, b.title, b.isbn, b.price, c.name;

-- 7. Stored Procedure: place_order (simple example)
DROP PROCEDURE IF EXISTS place_order;
DELIMITER $$
CREATE PROCEDURE place_order (
  IN p_user_id INT,
  IN p_shipping_address TEXT,
  IN p_items JSON  -- JSON array of objects: [{ "book_id":1, "quantity":2 }, ...]
)
BEGIN
  DECLARE new_order INT;
  DECLARE done INT DEFAULT 0;
  DECLARE i INT DEFAULT 0;
  DECLARE item_count INT;
  DECLARE b_id INT;
  DECLARE qty INT;
  DECLARE unit_price DECIMAL(9,2);

  -- create order
  INSERT INTO orders(user_id,shipping_address,status,total_amount) VALUES (p_user_id, p_shipping_address, 'processing', 0.00);
  SET new_order = LAST_INSERT_ID();

  SET item_count = JSON_LENGTH(p_items);
  WHILE i < item_count DO
    SET b_id = JSON_EXTRACT(p_items, CONCAT('$[', i, '].book_id'));
    SET qty  = JSON_EXTRACT(p_items, CONCAT('$[', i, '].quantity'));

    -- get price
    SELECT price INTO unit_price FROM books WHERE book_id = b_id;

    -- insert order item
    INSERT INTO order_items(order_id, book_id, quantity, unit_price) VALUES (new_order, b_id, qty, unit_price);

    -- reduce inventory (try reduce from any supplier)
    UPDATE inventory SET quantity = quantity - qty, last_restocked = last_restocked
      WHERE book_id = b_id ORDER BY quantity DESC LIMIT 1;

    SET i = i + 1;
  END WHILE;

  -- update total
  UPDATE orders o
  SET total_amount = (SELECT COALESCE(SUM(quantity * unit_price),0) FROM order_items WHERE order_id = o.order_id)
  WHERE o.order_id = new_order;

  -- log initial audit
  INSERT INTO audit_order(order_id, old_status, new_status) VALUES (new_order, NULL, 'processing');

  SELECT new_order AS order_id;
END $$
DELIMITER ;

-- 8. Trigger: audit order status changes
DROP TRIGGER IF EXISTS trg_orders_status;
DELIMITER $$
CREATE TRIGGER trg_orders_status
BEFORE UPDATE ON orders
FOR EACH ROW
BEGIN
  IF OLD.status <> NEW.status THEN
    INSERT INTO audit_order(order_id, old_status, new_status) VALUES (OLD.order_id, OLD.status, NEW.status);
  END IF;
END$$
DELIMITER ;

-- 9. Useful example queries

-- a) Best-selling books (by quantity sold)
SELECT b.book_id, b.title, SUM(oi.quantity) AS sold_qty
FROM order_items oi
JOIN books b ON oi.book_id = b.book_id
GROUP BY b.book_id, b.title
ORDER BY sold_qty DESC
LIMIT 10;

-- b) Top rated books (average rating, at least 2 reviews)
SELECT b.book_id, b.title, AVG(r.rating) AS avg_rating, COUNT(r.review_id) AS reviews
FROM reviews r
JOIN books b ON r.book_id = b.book_id
GROUP BY b.book_id, b.title
HAVING COUNT(r.review_id) >= 2
ORDER BY avg_rating DESC;

-- c) Recent orders for a user with totals
SELECT o.order_id, o.order_date, o.status, o.total_amount
FROM orders o
WHERE o.user_id = 1
ORDER BY o.order_date DESC
LIMIT 20;

-- d) Inventory low stock alert
SELECT i.inventory_id, b.title, i.quantity
FROM inventory i JOIN books b ON i.book_id = b.book_id
WHERE i.quantity < 10
ORDER BY i.quantity ASC;

-- e) Sales by month
SELECT DATE_FORMAT(o.order_date, '%Y-%m') AS month, SUM(p.paid_amount) AS revenue
FROM payments p
JOIN orders o ON p.order_id = o.order_id
WHERE p.status = 'completed'
GROUP BY month
ORDER BY month DESC;

-- 10. Example usage of stored procedure (place order) with JSON
-- CALL place_order(2, '45 Oak Avenue', '[{"book_id":1,"quantity":1},{"book_id":3,"quantity":1}]');

-- 11. Simple permission placeholder: create a read-only user (run as admin)
-- CREATE USER 'shop_reader'@'localhost' IDENTIFIED BY 'readerpass';
-- GRANT SELECT ON bookstore.* TO 'shop_reader'@'localhost';
-- FLUSH PRIVILEGES;

-- Done.
