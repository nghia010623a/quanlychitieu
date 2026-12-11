-- Chạy một lần trên database Aiven trước khi triển khai phiên bản backend có role.
-- Tài khoản hiện có được gán USER theo mặc định.
ALTER TABLE users
    ADD COLUMN role VARCHAR(20) NOT NULL DEFAULT 'USER';

-- Thay email bên dưới bằng email tài khoản đã đăng ký cần cấp quyền ADMIN.
-- Chỉ chạy sau khi kiểm tra đúng tài khoản quản trị.
-- UPDATE users SET role = 'ADMIN' WHERE email = 'your-admin-email@example.com';
