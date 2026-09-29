/**
 * MariaDB connection management for MCP server
 */
import mariadb from "mariadb";
import { isAlloowedQuery } from "./validators.js";
// Default connection timeout in milliseconds
const DEFAULT_TIMEOUT = 10000;
// Default row limit for query results
// patch: doc tu env MARIADB_ROW_LIMIT (README noi co nhung ban goc hardcode 1000)
const DEFAULT_ROW_LIMIT = parseInt(process.env.MARIADB_ROW_LIMIT || "1000", 10);
let pool = null;
let connection = null;
/**
 * Create a MariaDB connection pool
 */
export function createConnectionPool() {
    console.error("[Setup] Creating MariaDB connection pool");
    const config = getConfigFromEnv();
    if (pool) {
        console.error("[Setup] Connection pool already exists");
        return pool;
    }
    try {
        pool = mariadb.createPool({
            host: config.host,
            port: config.port,
            user: config.user,
            password: config.password,
            database: config.database,
            connectionLimit: 2,
            connectTimeout: DEFAULT_TIMEOUT,
            // --- patch: tranh loi "connection closed" khi server wait_timeout ngat ket noi nhan roi ---
            // Pool tu dong connection nhan roi TRUOC khi server kill (idleTimeout tinh bang GIAY,
            // phai < wait_timeout cua server). Lan query sau se mo connection moi.
            idleTimeout: parseInt(process.env.MARIADB_IDLE_TIMEOUT_S || "30", 10),
            minimumIdle: 0,
            // Kiem tra connection con song truoc khi giao cho query (ms ke tu lan dung cuoi)
            minDelayValidation: 0,
            pingTimeout: 2000,
        });
    }
    catch (error) {
        console.error("[Error] Failed to create connection pool:", error);
        throw error;
    }
    return pool;
}
/**
 * Execute a query with error handling and logging
 */
export async function executeQuery(sql, params = [], database) {
    console.error(`[Query] Executing: ${sql}`);
    // Create connection pool if not already created
    if (!pool) {
        console.error("[Setup] Connection pool not found, creating a new one");
        pool = createConnectionPool();
    }
    try {
        // --- patch: LUON lay connection tu pool cho moi query ---
        // Ban goc cache `connection` o module scope nhung finally release ve pool
        // ma khong set null -> cac lan sau dung lai object da release (bypass pool),
        // khi socket chet thi loi "Cannot execute new commands: connection closed".
        console.error("[Query] Acquiring connection from pool");
        connection = await pool.getConnection();
        // Use specific database if provided
        if (database) {
            console.error(`[Query] Using database: ${database}`);
            await connection.query(`USE \`${database}\``);
        }
        if (!isAlloowedQuery(sql)) {
            throw new Error("Query not allowed");
        }
        // Execute query with timeout
        const [rows, fields] = await connection.query({
            metaAsArray: true,
            namedPlaceholders: true,
            sql,
            ...params,
            timeout: DEFAULT_TIMEOUT,
        });
        // Apply row limit if result is an array
        const limitedRows = Array.isArray(rows) && rows.length > DEFAULT_ROW_LIMIT
            ? rows.slice(0, DEFAULT_ROW_LIMIT)
            : rows;
        // Log result summary
        console.error(`[Query] Success: ${Array.isArray(rows) ? rows.length : 1} rows returned with ${JSON.stringify(params)}`);
        return { rows: limitedRows, fields };
    }
    catch (error) {
        console.error("[Error] Query execution failed:", error);
        throw error;
    }
    finally {
        // Release connection back to pool (chi 1 lan) va bo tham chieu
        if (connection) {
            try { connection.release(); } catch (_) { /* ignore */ }
            connection = null;
            console.error("[Query] Connection released");
        }
    }
}
/**
 * Get MariaDB connection configuration from environment variables
 */
export function getConfigFromEnv() {
    const host = process.env.MARIADB_HOST;
    const portStr = process.env.MARIADB_PORT;
    const user = process.env.MARIADB_USER;
    const password = process.env.MARIADB_PASSWORD;
    const database = process.env.MARIADB_DATABASE;
    const allow_insert = process.env.MARIADB_ALLOW_INSERT === "true";
    const allow_update = process.env.MARIADB_ALLOW_UPDATE === "true";
    const allow_delete = process.env.MARIADB_ALLOW_DELETE === "true";
    if (!host)
        throw new Error("MARIADB_HOST environment variable is required");
    if (!user)
        throw new Error("MARIADB_USER environment variable is required");
    if (!password)
        throw new Error("MARIADB_PASSWORD environment variable is required");
    const port = portStr ? parseInt(portStr, 10) : 3306;
    console.error("[Setup] MariaDB configuration:", {
        host: host,
        port: port,
        user: user,
        database: database || "(default not set)",
    });
    return {
        host,
        port,
        user,
        password,
        database,
        allow_insert,
        allow_update,
        allow_delete,
    };
}
export function endConnection() {
    if (pool) {
        return pool.end();
    }
}
