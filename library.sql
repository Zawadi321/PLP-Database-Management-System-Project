-- Database creation
CREATE DATABASE library_management_system;
USE library_management_system;

-- Tables creation
-- Publishers Table
CREATE TABLE publishers (
    publisher_id INT PRIMARY KEY AUTO_INCREMENT,
    publisher_name VARCHAR(100) NOT NULL UNIQUE,
    address TEXT,
    phone VARCHAR(20),
    email VARCHAR(100),
    website VARCHAR(100),
    established_year YEAR,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- Categories table 
CREATE TABLE categories (
    category_id INT PRIMARY KEY AUTO_INCREMENT,
    category_name VARCHAR(50) NOT NULL UNIQUE,
    description TEXT,
    parent_category_id INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    -- Self-referencing foreign key for hierarchical categories
    CONSTRAINT fk_parent_category 
        FOREIGN KEY (parent_category_id) 
        REFERENCES categories(category_id) 
        ON DELETE SET NULL
);

-- Authors table
CREATE TABLE authors (
    author_id INT PRIMARY KEY AUTO_INCREMENT,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    birth_date DATE,
    death_date DATE,
    nationality VARCHAR(50),
    biography TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    -- Constraint to Ensure birth date is before death date
    CONSTRAINT chk_author_dates 
        CHECK (death_date IS NULL OR birth_date <= death_date)
);

-- Locations table (for physical book placement)
CREATE TABLE locations (
    location_id INT PRIMARY KEY AUTO_INCREMENT,
    section_name VARCHAR(50) NOT NULL,
    floor_number INT NOT NULL,
    shelf_number VARCHAR(10) NOT NULL,
    description TEXT,
    
    -- Composite unique constraint
    CONSTRAINT uk_location 
        UNIQUE (section_name, floor_number, shelf_number)
);

-- Staff table
CREATE TABLE staff (
    staff_id INT PRIMARY KEY AUTO_INCREMENT,
    employee_id VARCHAR(20) NOT NULL UNIQUE,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    position VARCHAR(50) NOT NULL,
    department VARCHAR(50),
    hire_date DATE NOT NULL,
    salary DECIMAL(10, 2),
    phone VARCHAR(20),
    email VARCHAR(100) UNIQUE,
    address TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    -- Ensure salary is positive
    CONSTRAINT chk_salary 
        CHECK (salary > 0)
);

-- Members table
CREATE TABLE members (
    member_id INT PRIMARY KEY AUTO_INCREMENT,
    membership_number VARCHAR(20) NOT NULL UNIQUE,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    date_of_birth DATE,
    gender ENUM('M', 'F', 'Other'),
    phone VARCHAR(20),
    email VARCHAR(100) UNIQUE,
    address TEXT,
    registration_date DATE NOT NULL DEFAULT (CURDATE()),
    membership_expiry DATE NOT NULL,
    membership_type ENUM('Student', 'Faculty', 'Public', 'Premium') NOT NULL DEFAULT 'Public',
    is_active BOOLEAN DEFAULT TRUE,
    fine_amount DECIMAL(8, 2) DEFAULT 0.00,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    -- Ensure membership expiry is after registration
    CONSTRAINT chk_membership_dates 
        CHECK (membership_expiry > registration_date),
    -- Ensure fine amount is non-negative
    CONSTRAINT chk_fine_amount 
        CHECK (fine_amount >= 0)
);

-- Books table 
CREATE TABLE books (
    book_id INT PRIMARY KEY AUTO_INCREMENT,
    isbn VARCHAR(20) NOT NULL UNIQUE,
    title VARCHAR(200) NOT NULL,
    subtitle VARCHAR(200),
    edition VARCHAR(20),
    publication_year YEAR,
    pages INT,
    language VARCHAR(30) DEFAULT 'English',
    description TEXT,
    publisher_id INT,
    category_id INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    -- Foreign key constraints
    CONSTRAINT fk_book_publisher 
        FOREIGN KEY (publisher_id) 
        REFERENCES publishers(publisher_id) 
        ON DELETE SET NULL,
    CONSTRAINT fk_book_category 
        FOREIGN KEY (category_id) 
        REFERENCES categories(category_id) 
        ON DELETE RESTRICT,
    
    -- Ensure pages is positive
    CONSTRAINT chk_pages 
        CHECK (pages > 0),
    -- Ensure publication year is reasonable
    CONSTRAINT chk_publication_year 
        CHECK (publication_year >= 1000 AND publication_year <= 2025)
);

-- Book copies table (physical copies of books)
CREATE TABLE book_copies (
    copy_id INT PRIMARY KEY AUTO_INCREMENT,
    book_id INT NOT NULL,
    barcode VARCHAR(50) NOT NULL UNIQUE,
    location_id INT,
    acquisition_date DATE NOT NULL DEFAULT (CURDATE()),
    acquisition_cost DECIMAL(8, 2),
    condition_status ENUM('New', 'Good', 'Fair', 'Poor', 'Damaged') DEFAULT 'New',
    availability_status ENUM('Available', 'Borrowed', 'Reserved', 'Maintenance', 'Lost') DEFAULT 'Available',
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    -- Foreign key constraints
    CONSTRAINT fk_copy_book 
        FOREIGN KEY (book_id) 
        REFERENCES books(book_id) 
        ON DELETE CASCADE,
    CONSTRAINT fk_copy_location 
        FOREIGN KEY (location_id) 
        REFERENCES locations(location_id) 
        ON DELETE SET NULL,
    
    -- Ensure acquisition cost is positive
    CONSTRAINT chk_acquisition_cost 
        CHECK (acquisition_cost >= 0)
);

-- JUNCTION/RELATIONSHIP TABLES

-- Many-to-Many relationship between books and authors
CREATE TABLE book_authors (
    book_id INT NOT NULL,
    author_id INT NOT NULL,
    author_role ENUM('Primary Author', 'Co-Author', 'Editor', 'Translator', 'Contributor') DEFAULT 'Primary Author',
    author_order INT DEFAULT 1,
    
    -- Composite primary key
    PRIMARY KEY (book_id, author_id),
    
    -- Foreign key constraints
    CONSTRAINT fk_book_authors_book 
        FOREIGN KEY (book_id) 
        REFERENCES books(book_id) 
        ON DELETE CASCADE,
    CONSTRAINT fk_book_authors_author 
        FOREIGN KEY (author_id) 
        REFERENCES authors(author_id) 
        ON DELETE CASCADE,
    
    -- Ensure author order is positive
    CONSTRAINT chk_author_order 
        CHECK (author_order > 0)
);

-- TRANSACTION TABLES

-- One to many relationship - Loan transactions (borrowing history)
CREATE TABLE loan_transactions (
    transaction_id INT PRIMARY KEY AUTO_INCREMENT,
    copy_id INT NOT NULL,
    member_id INT NOT NULL,
    staff_id INT,
    loan_date DATE NOT NULL DEFAULT (CURDATE()),
    due_date DATE NOT NULL,
    return_date DATE,
    renewal_count INT DEFAULT 0,
    fine_amount DECIMAL(8, 2) DEFAULT 0.00,
    transaction_status ENUM('Active', 'Returned', 'Overdue', 'Lost') DEFAULT 'Active',
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    -- Foreign key constraints
    CONSTRAINT fk_loan_copy 
        FOREIGN KEY (copy_id) 
        REFERENCES book_copies(copy_id) 
        ON DELETE RESTRICT,
    CONSTRAINT fk_loan_member 
        FOREIGN KEY (member_id) 
        REFERENCES members(member_id) 
        ON DELETE CASCADE,
    CONSTRAINT fk_loan_staff 
        FOREIGN KEY (staff_id) 
        REFERENCES staff(staff_id) 
        ON DELETE SET NULL,
    
    -- Business rules
    CONSTRAINT chk_loan_dates 
        CHECK (due_date > loan_date),
    CONSTRAINT chk_return_date 
        CHECK (return_date IS NULL OR return_date >= loan_date),
    CONSTRAINT chk_renewal_count 
        CHECK (renewal_count >= 0),
    CONSTRAINT chk_transaction_fine 
        CHECK (fine_amount >= 0)
);

-- Reservations table
CREATE TABLE reservations (
    reservation_id INT PRIMARY KEY AUTO_INCREMENT,
    book_id INT NOT NULL,
    member_id INT NOT NULL,
    staff_id INT,
    reservation_date DATE NOT NULL DEFAULT (CURDATE()),
    expiry_date DATE NOT NULL,
    fulfillment_date DATE,
    reservation_status ENUM('Active', 'Fulfilled', 'Cancelled', 'Expired') DEFAULT 'Active',
    priority_level INT DEFAULT 1,
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    -- Foreign key constraints
    CONSTRAINT fk_reservation_book 
        FOREIGN KEY (book_id) 
        REFERENCES books(book_id) 
        ON DELETE CASCADE,
    CONSTRAINT fk_reservation_member 
        FOREIGN KEY (member_id) 
        REFERENCES members(member_id) 
        ON DELETE CASCADE,
    CONSTRAINT fk_reservation_staff 
        FOREIGN KEY (staff_id) 
        REFERENCES staff(staff_id) 
        ON DELETE SET NULL,
    
    -- Business rules
    CONSTRAINT chk_reservation_dates 
        CHECK (expiry_date > reservation_date),
    CONSTRAINT chk_fulfillment_date 
        CHECK (fulfillment_date IS NULL OR fulfillment_date >= reservation_date),
    CONSTRAINT chk_priority_level 
        CHECK (priority_level BETWEEN 1 AND 10),
    
    -- Unique constraint: one active reservation per member per book
    CONSTRAINT uk_active_reservation 
        UNIQUE (book_id, member_id, reservation_status)
);

-- INDEXES FOR PERFORMANCE OPTIMIZATION
-- Performance indexes on frequently queried columns
CREATE INDEX idx_books_isbn ON books(isbn);
CREATE INDEX idx_books_title ON books(title);
CREATE INDEX idx_books_category ON books(category_id);
CREATE INDEX idx_book_copies_barcode ON book_copies(barcode);
CREATE INDEX idx_book_copies_status ON book_copies(availability_status);
CREATE INDEX idx_members_membership_num ON members(membership_number);
CREATE INDEX idx_members_email ON members(email);
CREATE INDEX idx_members_active ON members(is_active);
CREATE INDEX idx_loan_transactions_member ON loan_transactions(member_id);
CREATE INDEX idx_loan_transactions_status ON loan_transactions(transaction_status);
CREATE INDEX idx_loan_transactions_dates ON loan_transactions(loan_date, due_date);
CREATE INDEX idx_reservations_member ON reservations(member_id);
CREATE INDEX idx_reservations_book ON reservations(book_id);
CREATE INDEX idx_reservations_status ON reservations(reservation_status);
CREATE INDEX idx_authors_name ON authors(last_name, first_name);

