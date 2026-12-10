USE carsserivcedb;
GO

INSERT INTO Customer (name, email, phone_number) VALUES
('Ahmed Hassan',  'ahmed.hassan@example.com',  '01012345678'),
('Sara Mahmoud',  'sara.mahmoud@example.com',  '01123456789'),
('Omar Khaled',   'omar.khaled@example.com',   '01234567890'),
('Mona Adel',     'mona.adel@example.com',     '01509876543'),
('Youssef Ali',   'youssef.ali@example.com',   '01011223344'),
('Nour Ibrahim',  'nour.ibrahim@example.com',  '01122334455'),
('Karim Samir',   'karim.samir@example.com',   '01233445566'),
('Laila Fathy',   'laila.fathy@example.com',   '01544556677');


INSERT INTO Vehicle (brand, model, publish_year, vehicle_number, vehicle_character, customer_id) VALUES
('Toyota',    'Corolla',  2019, 'ABC 1234', 'Sedan',     1),
('Hyundai',   'Elantra',  2021, 'DEF 5678', 'Sedan',     2),
('Kia',       'Sportage', 2020, 'GHI 9012', 'SUV',       3),
('Nissan',    'Sunny',    2018, 'JKL 3456', 'Sedan',     4),
('Chevrolet', 'Optra',    2016, 'MNO 7890', 'Sedan',     5),
('Honda',     'Civic',    2022, 'PQR 1122', 'Sedan',     6),
('BMW',       'X5',       2023, 'STU 3344', 'SUV',       7),
('Fiat',      'Tipo',     2020, 'VWX 5566', 'Hatchback', 1),
('Mercedes',  'C200',     2021, 'YZA 7788', 'Sedan',     2),
('Suzuki',    'Swift',    2019, 'BCD 9900', 'Hatchback', 8);


INSERT INTO Service_Category (Company_name) VALUES
('General Maintenance'),
('Car Wash and Detailing'),
('Tires and Batteries'),
('Body and Paint');


INSERT INTO Service_Provider (service_name, phone_number, service_address, category_id) VALUES
('QuickFix Auto Care',   '0225551111', '12 Tahrir St, Giza',    1),
('Sparkle Car Wash',     '0225552222', '45 Pyramids Rd, Giza',  2),
('TireMax Egypt',        '0225553333', '8 Nasr City Rd, Cairo', 3),
('ProBody Paint Shop',   '0225554444', '23 Corniche St, Maadi', 4),
('AutoPlus Service Hub', '0225555555', '77 Faisal St, Giza',    1);


INSERT INTO Service_Center (center_name, contact_info, locations, provider_id) VALUES
('QuickFix Dokki Branch',  '0225551112', 'Dokki, Giza',      1),
('QuickFix Haram Branch',  '0225551113', 'Haram, Giza',      1),
('Sparkle Maadi Center',   '0225552223', 'Maadi, Cairo',     2),
('TireMax Nasr City',      '0225553334', 'Nasr City, Cairo', 3),
('ProBody Maadi Workshop', '0225554445', 'Maadi, Cairo',     4),
('AutoPlus Faisal Center', '0225555556', 'Faisal, Giza',     5);

INSERT INTO Location (street, unit_number, City, area, center_id) VALUES
('Mossadak St',       12, 'Giza',  'Dokki',     1),
('Pyramids Rd',       45, 'Giza',  'Haram',     2),
('Road 9',             7, 'Cairo', 'Maadi',     3),
('Abbas El Akkad St', 30, 'Cairo', 'Nasr City', 4),
('Corniche El Nile',  23, 'Cairo', 'Maadi',     5),
('Faisal St',         77, 'Giza',  'Faisal',    6);


INSERT INTO Mechanic (mechanic_name, specialization, national_id, mechanic_address, center_id) VALUES
(N'محمد سعيد',    N'Engine Repair',    '29001011234567', '15 Haram St, Giza',   1),
(N'Hassan Ali',   N'Brakes',           '28505021234568', '3 Dokki St, Giza',    1),
(N'Mostafa Adel', N'Electrical',       '29203151234569', '9 Faisal St, Giza',   2),
(N'Tarek Nabil',  N'Car Detailing',    '29507201234570', '21 Maadi St, Cairo',  3),
(N'Wael Fouad',   N'Tires',            '28811111234571', '5 Nasr City, Cairo',  4),
(N'Samir Gamal',  N'Body Work',        '28004041234572', '18 Maadi, Cairo',     5),
(N'Khaled Ezzat', N'Painting',         '29109091234573', '40 Corniche, Cairo',  5),
(N'Ashraf Lotfy', N'Air Conditioning', '29306061234574', '11 Faisal St, Giza',  6);


INSERT INTO Service (name, description, price, duration, provider_id, category_id) VALUES
(N'Oil Change',         N'Engine oil and filter replacement',  350.00,   45, 1, 1),
(N'Brake Inspection',   N'Full brake system check',            200.00,   30, 1, 1),
(N'Engine Diagnostic',  N'Computer diagnostic of the engine',  500.00,   90, 5, 1),
(N'AC Service',         N'AC gas refill and filter cleaning',  600.00,   60, 5, 1),
(N'Exterior Wash',      N'Hand wash and dry',                  100.00,   30, 2, 2),
(N'Interior Detailing', N'Deep cleaning of seats and carpets', 450.00,  120, 2, 2),
(N'Tire Replacement',   N'Replace and balance four tires',    1200.00,   60, 3, 3),
(N'Wheel Alignment',    N'Computerized wheel alignment',       300.00,   45, 3, 3),
(N'Dent Repair',        N'Paintless dent removal',            1500.00,  180, 4, 4),
(N'Full Repaint',       N'Complete body repaint',             8000.00, 1440, 4, 4);

INSERT INTO Service_Availability ([date], available_time, provider_id) VALUES
('2026-12-15', '09:00', 1),
('2026-12-15', '11:00', 1),
('2026-12-16', '10:00', 2),
('2026-12-16', '14:00', 2),
('2026-12-17', '09:30', 3),
('2026-12-17', '13:00', 4),
('2026-12-18', '10:00', 5),
('2026-12-18', '15:30', 5);


INSERT INTO Administrator (addmin_name, email) VALUES
('Hossam Farouk', 'hossam.admin@carapp.com'),
('Dina Mansour',  'dina.admin@carapp.com'),
('Amr Salah',     'amr.admin@carapp.com');


INSERT INTO Booking (provider_id, administrator_id) VALUES
(1, 1), (2, 1), (3, 2), (4, 2),
(5, 3), (1, 3), (2, 2), (5, 1);


INSERT INTO Appointment (appointment_date, appointment_time, appointment_status, booking_id) VALUES
('2026-12-15', '09:00', 'Confirmed', 1),
('2026-12-16', '10:00', 'Pending',   2),
('2026-12-17', '09:30', 'Completed', 3),
('2026-12-17', '13:00', 'Cancelled', 4),
('2026-12-18', '10:00', 'Confirmed', 5),
('2026-12-15', '11:00', 'Completed', 6),
('2026-12-16', '14:00', 'Pending',   7),
('2026-12-18', '15:30', 'Confirmed', 8);


INSERT INTO Review (rating, review_date, review_comment, customer_id) VALUES
(5, '2026-11-01', 'Excellent service, very fast.',            1),
(4, '2026-11-03', 'Good work but a bit pricey.',              2),
(3, '2026-11-05', 'Average experience, long waiting time.',   3),
(5, '2026-11-08', 'Professional mechanics, highly recommend.',4),
(2, '2026-11-10', 'Car was not ready on time.',               5),
(4, '2026-11-12', 'Clean place and friendly staff.',          6),
(5, '2026-11-15', 'Perfect paint job.',                       7),
(4, '2026-11-18', 'Will come again.',                         8);


INSERT INTO Complaint (complaint_status, complain_description, customer_id) VALUES
('Open',      N'Waited more than two hours past my appointment time.', 3),
('Resolved',  N'Charged more than the quoted price.',                  5),
('Open',      N'Scratch found on the door after service.',             2),
('In Review', N'Wrong oil type used.',                                 6),
('Resolved',  N'Mechanic was rude.',                                   1);


INSERT INTO Notification (recipient_id, notification_message, notification_status, notification_date, customer_id) VALUES
(1, 'Your appointment is confirmed for 15 Dec at 09:00.', 'Sent',   '2026-12-10 08:00', 1),
(2, 'Your appointment is pending approval.',              'Sent',   '2026-12-10 08:05', 2),
(3, 'Your service has been completed.',                   'Read',   '2026-12-09 17:30', 3),
(4, 'Your appointment was cancelled.',                    'Read',   '2026-12-09 12:00', 4),
(5, 'Reminder: appointment tomorrow at 10:00.',           'Unread', '2026-12-10 09:00', 5),
(6, 'Your service has been completed.',                   'Sent',   '2026-12-08 16:45', 6),
(7, 'New offer: 10% off car wash.',                       'Unread', '2026-12-10 10:00', 7),
(8, 'Your complaint has been received.',                  'Sent',   '2026-12-10 10:15', 8);


INSERT INTO Customer_Contacts_Administrator (administrator_id, customer_id) VALUES
(1, 1), (1, 2), (2, 3), (2, 4), (3, 5), (3, 6);


INSERT INTO Mechanic_Fixes_Vehicle (mechanic_id, vehicle_id) VALUES
(1, 1), (2, 2), (3, 3), (4, 4),
(5, 5), (6, 6), (7, 7), (8, 8),
(1, 8), (2, 9);
GO


