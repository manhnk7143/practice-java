SELECT 'CREATE DATABASE test
    WITH OWNER = postgres
    ENCODING = ''UTF8''
    TEMPLATE = template0'
WHERE NOT EXISTS (
    SELECT FROM pg_database WHERE datname = 'test'
)\gexec
