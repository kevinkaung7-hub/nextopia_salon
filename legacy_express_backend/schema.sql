-- Nextopia Salon database (MySQL / MariaDB / TiDB / Aiven MySQL)
-- Run this once in your database (phpMyAdmin, MySQL Workbench, or the
-- SQL console of your cloud provider).

CREATE TABLE users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  fname VARCHAR(100) NOT NULL,
  lname VARCHAR(100) NOT NULL,
  email VARCHAR(150) NOT NULL UNIQUE,
  password VARCHAR(255) NOT NULL,
  phone VARCHAR(20) DEFAULT '',
  role ENUM('customer', 'admin') NOT NULL DEFAULT 'customer'
);

CREATE TABLE stylists (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  specialty VARCHAR(100) NOT NULL,
  bio TEXT,
  avatar VARCHAR(500) DEFAULT '',
  rating DECIMAL(2,1) DEFAULT 5.0,
  experience_years INT DEFAULT 0
);

CREATE TABLE services (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  description TEXT,
  price DECIMAL(10,2) NOT NULL,
  duration_minutes INT NOT NULL
);

CREATE TABLE bookings (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  stylist_id INT NOT NULL,
  service_id INT NOT NULL,
  date DATE NOT NULL,
  time VARCHAR(5) NOT NULL,
  status ENUM('pending', 'confirmed', 'completed', 'cancelled') NOT NULL DEFAULT 'pending',
  note TEXT,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (stylist_id) REFERENCES stylists(id) ON DELETE CASCADE,
  FOREIGN KEY (service_id) REFERENCES services(id) ON DELETE CASCADE
);

-- ---------- Sample data (same as the app's mock data) ----------
INSERT INTO users (fname, lname, email, password, phone, role) VALUES
('Admin', 'Nextopia', 'admin@nextopia.com', 'admin123', '0812345678', 'admin'),
('Mali', 'Srisuk', 'demo@nextopia.com', '123456', '0898765432', 'customer'),
('Krit', 'Wongsa', 'krit@example.com', '123456', '0861112233', 'customer');

INSERT INTO stylists (name, specialty, bio, avatar, rating, experience_years) VALUES
('Ploy Chaiyaporn', 'Color & Balayage', 'Ploy turns inspiration photos into soft, lived-in color. Known for seamless balayage and gentle blondes.', 'https://i.pravatar.cc/400?img=47', 4.9, 8),
('Nat Thanakorn', 'Men''s Cuts & Fades', 'Precise fades, classic scissor cuts and beard shaping. Nat keeps it sharp and low-maintenance.', 'https://i.pravatar.cc/400?img=12', 4.8, 6),
('June Rattana', 'Keratin & Treatments', 'June specialises in smoothing treatments and repairing damaged hair so it feels healthy again.', 'https://i.pravatar.cc/400?img=45', 4.7, 10),
('Ton Phuwadol', 'Styling & Bridal', 'Updos, waves and event styling. Ton has styled hundreds of weddings and graduation days.', 'https://i.pravatar.cc/400?img=33', 4.9, 12),
('Fah Kanokwan', 'Cuts & Layers', 'Face-framing layers, bobs and curtain bangs. Fah designs cuts that are easy to style at home.', 'https://i.pravatar.cc/400?img=44', 4.6, 4);

INSERT INTO services (name, description, price, duration_minutes) VALUES
('Haircut & Style', 'Consultation, wash, precision cut and blow-dry.', 450, 60),
('Men''s Cut', 'Clipper or scissor cut with a hot-towel finish.', 300, 45),
('Hair Coloring', 'Single-process color from roots to ends, includes toner.', 1800, 120),
('Balayage', 'Hand-painted highlights for a natural sun-kissed look.', 3500, 180),
('Keratin Treatment', 'Smoothing treatment that reduces frizz for up to 3 months.', 2500, 150),
('Event Styling', 'Updo or waves for weddings, parties and graduation.', 1200, 75);

INSERT INTO bookings (user_id, stylist_id, service_id, date, time, status, note) VALUES
(2, 1, 4, '2026-12-05', '10:00', 'confirmed', 'Soft caramel tones please'),
(2, 5, 1, '2026-12-18', '14:00', 'pending', ''),
(3, 2, 2, '2026-12-03', '11:00', 'confirmed', 'Low fade'),
(3, 3, 5, '2026-11-20', '13:00', 'completed', '');
