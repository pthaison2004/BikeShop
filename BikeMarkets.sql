use master;
GO
ALTER DATABASE bike_market 
    SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
GO
DROP DATABASE IF EXISTS bike_market;
GO

CREATE DATABASE bike_market
    COLLATE Latin1_General_100_CI_AS_SC_UTF8;   -- Hỗ trợ tiếng Việt + Emoji tốt nhất

GO

USE bike_market;
GO

-- ================================================
-- 1. Tạo các bảng
-- ================================================

-- Bảng người dùng
CREATE TABLE users (
    user_id          BIGINT IDENTITY(1,1) PRIMARY KEY,
    email            NVARCHAR(255) UNIQUE NOT NULL,
    password_hash    NVARCHAR(255) NOT NULL,
    full_name        NVARCHAR(100),
    phone            NVARCHAR(20),
    address          NVARCHAR(MAX),
    role             NVARCHAR(20) NOT NULL 
                     CHECK (role IN ('buyer', 'seller', 'admin', 'inspector')),
    is_verified      BIT DEFAULT 0,
    reputation_score DECIMAL(3,2) DEFAULT 5.00,
    avatar_url       NVARCHAR(500),
    created_at       DATETIME2 DEFAULT GETDATE(),
    updated_at       DATETIME2 DEFAULT GETDATE(),
    
    INDEX idx_role (role),
    INDEX idx_email (email)
);
GO

-- Bảng thương hiệu
CREATE TABLE brands (
    brand_id   INT IDENTITY(1,1) PRIMARY KEY,
    name       NVARCHAR(100) UNIQUE NOT NULL,
    logo_url   NVARCHAR(500),
    created_at DATETIME2 DEFAULT GETDATE()
);
GO

-- Bảng danh mục
CREATE TABLE categories (
    category_id INT IDENTITY(1,1) PRIMARY KEY,
    name        NVARCHAR(100) UNIQUE NOT NULL,
    description NVARCHAR(MAX),
    created_at  DATETIME2 DEFAULT GETDATE()
);
GO

-- Bảng tin đăng xe
CREATE TABLE bike_listings (
    listing_id       BIGINT IDENTITY(1,1) PRIMARY KEY,
    seller_id        BIGINT NOT NULL,
    brand_id         INT NOT NULL,
    category_id      INT NOT NULL,
    title            NVARCHAR(255) NOT NULL,
    frame_size       NVARCHAR(50),
    condition        NVARCHAR(20) NOT NULL 
                     CHECK (condition IN ('new', 'like_new', 'good', 'fair', 'poor')),
    price            DECIMAL(12,2) NOT NULL,
    description      NVARCHAR(MAX),
    usage_history    NVARCHAR(MAX),
    status           NVARCHAR(20) DEFAULT 'active'
                     CHECK (status IN ('active', 'hidden', 'sold', 'deleted')),
    is_inspected     BIT DEFAULT 0,
    created_at       DATETIME2 DEFAULT GETDATE(),
    updated_at       DATETIME2 DEFAULT GETDATE(),
    
    FOREIGN KEY (seller_id)   REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (brand_id)    REFERENCES brands(brand_id),
    FOREIGN KEY (category_id) REFERENCES categories(category_id),
    
    INDEX idx_seller_status (seller_id, status),
    INDEX idx_price (price),
    INDEX idx_condition (condition)
);
GO

-- Bảng media
CREATE TABLE listing_media (
    media_id    BIGINT IDENTITY(1,1) PRIMARY KEY,
    listing_id  BIGINT NOT NULL,
    media_type  NVARCHAR(10) NOT NULL 
                CHECK (media_type IN ('photo', 'video')),
    media_url   NVARCHAR(500) NOT NULL,
    sort_order  INT DEFAULT 0,
    
    FOREIGN KEY (listing_id) REFERENCES bike_listings(listing_id) ON DELETE CASCADE
);
GO

-- Bảng kiểm định
CREATE TABLE inspections (
    inspection_id   BIGINT IDENTITY(1,1) PRIMARY KEY,
    listing_id      BIGINT NOT NULL,
    inspector_id    BIGINT NOT NULL,
    status          NVARCHAR(20) NOT NULL 
                    CHECK (status IN ('pending', 'passed', 'failed', 'need_fix')),
    report_text     NVARCHAR(MAX),
    report_url      NVARCHAR(500),
    label           BIT DEFAULT 1,
    created_at      DATETIME2 DEFAULT GETDATE(),
    
    FOREIGN KEY (listing_id)   REFERENCES bike_listings(listing_id) ON DELETE CASCADE,
    FOREIGN KEY (inspector_id) REFERENCES users(user_id),
    CONSTRAINT unique_inspection UNIQUE (listing_id)
);
GO

-- Bảng cuộc trò chuyện
CREATE TABLE conversations (
    conversation_id BIGINT IDENTITY(1,1) PRIMARY KEY,
    buyer_id        BIGINT NOT NULL,
    seller_id       BIGINT NOT NULL,
    listing_id      BIGINT NULL,
    created_at      DATETIME2 DEFAULT GETDATE(),
    
    FOREIGN KEY (buyer_id)  REFERENCES users(user_id),
    FOREIGN KEY (seller_id) REFERENCES users(user_id),
    FOREIGN KEY (listing_id) REFERENCES bike_listings(listing_id),
    INDEX idx_participants (buyer_id, seller_id)
);
GO

-- Bảng tin nhắn
CREATE TABLE messages (
    message_id      BIGINT IDENTITY(1,1) PRIMARY KEY,
    conversation_id BIGINT NOT NULL,
    sender_id       BIGINT NOT NULL,
    content         NVARCHAR(MAX) NOT NULL,
    is_read         BIT DEFAULT 0,
    created_at      DATETIME2 DEFAULT GETDATE(),
    
    FOREIGN KEY (conversation_id) REFERENCES conversations(conversation_id) ON DELETE CASCADE,
    FOREIGN KEY (sender_id) REFERENCES users(user_id)
);
GO

-- Bảng đơn hàng
CREATE TABLE orders (
    order_id         BIGINT IDENTITY(1,1) PRIMARY KEY,
    buyer_id         BIGINT NOT NULL,
    listing_id       BIGINT NOT NULL,
    deposit_amount   DECIMAL(12,2) DEFAULT 0,
    total_price      DECIMAL(12,2) NOT NULL,
    status           NVARCHAR(30) DEFAULT 'pending_deposit'
                     CHECK (status IN ('pending_deposit','deposited','paid','shipped','delivered','cancelled','disputed')),
    payment_method   NVARCHAR(20) DEFAULT 'online'
                     CHECK (payment_method IN ('online','cod','bank_transfer')),
    transaction_id   NVARCHAR(100),
    created_at       DATETIME2 DEFAULT GETDATE(),
    updated_at       DATETIME2 DEFAULT GETDATE(),
    
    FOREIGN KEY (buyer_id)  REFERENCES users(user_id),
    FOREIGN KEY (listing_id) REFERENCES bike_listings(listing_id),
    INDEX idx_buyer_status (buyer_id, status)
);
GO

-- Bảng đánh giá
CREATE TABLE reviews (
    review_id   BIGINT IDENTITY(1,1) PRIMARY KEY,
    order_id    BIGINT NOT NULL,
    buyer_id    BIGINT NOT NULL,
    seller_id   BIGINT NOT NULL,
    rating      TINYINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment     NVARCHAR(MAX),
    created_at  DATETIME2 DEFAULT GETDATE(),
    
    FOREIGN KEY (order_id)  REFERENCES orders(order_id) ON DELETE CASCADE,
    FOREIGN KEY (buyer_id)  REFERENCES users(user_id),
    FOREIGN KEY (seller_id) REFERENCES users(user_id),
    CONSTRAINT unique_review_per_order UNIQUE (order_id)
);
GO

-- Bảng wishlist
CREATE TABLE wishlists (
    wishlist_id BIGINT IDENTITY(1,1) PRIMARY KEY,
    buyer_id    BIGINT NOT NULL,
    listing_id  BIGINT NOT NULL,
    created_at  DATETIME2 DEFAULT GETDATE(),
    
    FOREIGN KEY (buyer_id)  REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (listing_id) REFERENCES bike_listings(listing_id) ON DELETE NO ACTION,  -- ← ĐÃ SỬA Ở ĐÂY
    
    CONSTRAINT unique_wishlist UNIQUE (buyer_id, listing_id)
);
GO

-- Bảng báo cáo vi phạm
CREATE TABLE reports (
    report_id       BIGINT IDENTITY(1,1) PRIMARY KEY,
    reporter_id     BIGINT NOT NULL,
    target_type     NVARCHAR(10) NOT NULL CHECK (target_type IN ('listing','user')),
    target_id       BIGINT NOT NULL,
    reason          NVARCHAR(MAX) NOT NULL,
    status          NVARCHAR(20) DEFAULT 'pending'
                    CHECK (status IN ('pending','resolved','rejected')),
    admin_id        BIGINT NULL,
    resolution_note NVARCHAR(MAX),
    created_at      DATETIME2 DEFAULT GETDATE(),
    
    FOREIGN KEY (reporter_id) REFERENCES users(user_id),
    FOREIGN KEY (admin_id)    REFERENCES users(user_id)
);
GO

-- ================================================
-- 2. Bảng tính năng tùy chọn
-- ================================================

CREATE TABLE payments (
    payment_id       BIGINT IDENTITY(1,1) PRIMARY KEY,
    order_id         BIGINT NOT NULL,
    amount           DECIMAL(12,2) NOT NULL,
    payment_gateway  NVARCHAR(50),
    transaction_code NVARCHAR(100) UNIQUE,
    status           NVARCHAR(20) DEFAULT 'pending'
                     CHECK (status IN ('success','pending','failed')),
    created_at       DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);
GO

CREATE TABLE shipments (
    shipment_id       BIGINT IDENTITY(1,1) PRIMARY KEY,
    order_id          BIGINT NOT NULL,
    tracking_code     NVARCHAR(100) UNIQUE,
    logistics_partner NVARCHAR(50),
    status            NVARCHAR(20) DEFAULT 'preparing'
                      CHECK (status IN ('preparing','picked_up','in_transit','delivered')),
    estimated_delivery DATE,
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);
GO

CREATE TABLE blockchain_contracts (
    contract_id   BIGINT IDENTITY(1,1) PRIMARY KEY,
    order_id      BIGINT NOT NULL,
    contract_hash NVARCHAR(66) NOT NULL,
    contract_url  NVARCHAR(500),
    created_at    DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (order_id) REFERENCES orders(order_id),
    CONSTRAINT unique_contract UNIQUE (order_id)
);
GO

CREATE TABLE ai_evaluations (
    eval_id       BIGINT IDENTITY(1,1) PRIMARY KEY,
    listing_id    BIGINT NOT NULL,
    ai_model      NVARCHAR(50),
    quality_score DECIMAL(3,2),
    ai_notes      NVARCHAR(MAX),
    created_at    DATETIME2 DEFAULT GETDATE(),
    FOREIGN KEY (listing_id) REFERENCES bike_listings(listing_id)
);
GO

-- ================================================
-- 3. View thống kê Admin
-- ================================================

CREATE OR ALTER VIEW admin_stats AS
SELECT 
    (SELECT COUNT(*) FROM users WHERE role = 'seller') AS total_sellers,
    (SELECT COUNT(*) FROM users WHERE role = 'buyer') AS total_buyers,
    (SELECT COUNT(*) FROM bike_listings WHERE status = 'active') AS active_listings,
    (SELECT COUNT(*) FROM orders WHERE status = 'delivered') AS completed_orders,
    (SELECT SUM(total_price) FROM orders WHERE status = 'delivered') AS total_revenue;
GO

-- ================================================
-- 4. Hoàn tất
-- ================================================

PRINT '✅ Database bike_market đã được tạo thành công trên SQL Server!';
SELECT name, create_date FROM sys.databases WHERE name = 'bike_market';
GO