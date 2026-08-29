-- Schema initialization for CloudOps Core Database
CREATE TABLE IF NOT EXISTS users (
    id SERIAL PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    role VARCHAR(20) DEFAULT 'user' NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

-- Index for high-performance querying
CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_created_at ON users(created_at DESC);

-- Seed initial production-like sample data
INSERT INTO users (username, email, full_name, role)
VALUES 
    ('admin_devops', 'admin@cloudopscore.io', 'Platform Lead', 'admin'),
    ('sre_engineer', 'sre@cloudopscore.io', 'Site Reliability Engineer', 'operator'),
    ('dev_lead', 'developer@cloudopscore.io', 'Backend Specialist', 'developer'),
    ('sec_analyst', 'security@cloudopscore.io', 'Security Compliance Auditor', 'auditor')
ON CONFLICT (username) DO NOTHING;
