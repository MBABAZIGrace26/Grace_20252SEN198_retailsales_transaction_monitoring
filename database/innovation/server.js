
import express from "express";
import cors from "cors";
import dotenv from "dotenv";
import oracledb from "oracledb";
import bcrypt from "bcryptjs";
import cookieParser from "cookie-parser";
import crypto from "crypto";

dotenv.config();

const app = express();
const PORT = process.env.PORT || 4000;

const COOKIE_NAME = "retail_session";
const SESSION_DAYS = 8;

const dbConfig = {
  user: process.env.ORACLE_USER,
  password: process.env.ORACLE_PASSWORD,
  connectString: process.env.ORACLE_CONNECT_STRING
};

oracledb.outFormat = oracledb.OUT_FORMAT_OBJECT;

app.use(cors({
  origin: "http://localhost:5173",
  credentials: true
}));

app.use(express.json());
app.use(cookieParser());

// =====================================================
// 1. DATABASE CONNECTION
// =====================================================

async function getConnection() {
  return await oracledb.getConnection(dbConfig);
}

// =====================================================
// 2. TABLE CONFIGURATION
// Only approved tables and columns are accessible.
// =====================================================

const TABLES = {
  category: {
    table: "CATEGORY",
    pk: "CATEGORY_ID",
    fields: ["CATEGORY_NAME", "DESCRIPTION"]
  },

  supplier: {
    table: "SUPPLIER",
    pk: "SUPPLIER_ID",
    fields: ["SUPPLIER_NAME", "PHONE", "EMAIL"]
  },

  customer: {
    table: "CUSTOMER",
    pk: "CUSTOMER_ID",
    fields: [
      "FULL_NAME",
      "PHONE",
      "EMAIL",
      "CITY",
      "REGISTERED_DATE"
    ],
    dates: ["REGISTERED_DATE"]
  },

  employee: {
    table: "EMPLOYEE",
    pk: "EMPLOYEE_ID",
    fields: ["FULL_NAME", "ROLE", "HIRE_DATE"],
    dates: ["HIRE_DATE"]
  },

  product: {
    table: "PRODUCT",
    pk: "PRODUCT_ID",
    fields: [
      "PRODUCT_NAME",
      "CATEGORY_ID",
      "SUPPLIER_ID",
      "UNIT_PRICE",
      "STOCK_QTY",
      "STATUS"
    ]
  },

  sale: {
    table: "SALE",
    pk: "SALE_ID",
    fields: [
      "RECEIPT_NO",
      "CUSTOMER_ID",
      "EMPLOYEE_ID",
      "SALE_DATE",
      "STATUS"
    ],
    dates: ["SALE_DATE"]
  },

  sale_item: {
    table: "SALE_ITEM",
    pk: "SALE_ITEM_ID",
    fields: [
      "SALE_ID",
      "PRODUCT_ID",
      "QUANTITY",
      "UNIT_PRICE"
    ]
  },

  payment: {
    table: "PAYMENT",
    pk: "PAYMENT_ID",
    fields: [
      "SALE_ID",
      "AMOUNT",
      "METHOD",
      "PAYMENT_DATE"
    ],
    dates: ["PAYMENT_DATE"]
  }
};

// =====================================================
// 3. GENERAL HELPER FUNCTIONS
// =====================================================

function getTable(name) {
  const config = TABLES[name?.toLowerCase()];

  if (!config) {
    const error = new Error("Table not supported.");
    error.status = 400;
    throw error;
  }

  return config;
}

function prepareValues(config, body) {
  const values = {};

  for (const field of config.fields) {
    const key = field.toLowerCase();

    if (Object.prototype.hasOwnProperty.call(body, key)) {
      let value = body[key];

      if (value === "") {
        value = null;
      }

      values[field] = value;
    }
  }

  return values;
}

function sqlValue(config, field) {
  return config.dates?.includes(field)
    ? `TO_DATE(:${field}, 'YYYY-MM-DD')`
    : `:${field}`;
}

function hashToken(token) {
  return crypto
    .createHash("sha256")
    .update(token)
    .digest("hex");
}

function getRecordId(value) {
  const id = Number(value);

  if (!Number.isSafeInteger(id) || id <= 0) {
    const error = new Error("Invalid record ID.");
    error.status = 400;
    throw error;
  }

  return id;
}

// =====================================================
// 4. SECURITY AUDIT HELPER
// =====================================================

async function writeAudit(connection, {
  userId = null,
  username = null,
  action,
  tableName = null,
  recordId = null,
  ipAddress = null,
  details = null
}) {
  await connection.execute(
    `INSERT INTO app_security_audit (
      user_id,
      username,
      action,
      table_name,
      record_id,
      ip_address,
      details
    )
    VALUES (
      :userId,
      :username,
      :action,
      :tableName,
      :recordId,
      :ipAddress,
      :details
    )`,
    {
      userId,
      username,
      action,
      tableName,
      recordId:
        recordId === null ? null : String(recordId),
      ipAddress,
      details
    }
  );
}

// =====================================================
// 5. AUTHENTICATION MIDDLEWARE
// Checks whether a user has a valid login session.
// =====================================================

async function requireAuth(req, res, next) {
  let connection;

  try {
    const token = req.cookies?.[COOKIE_NAME];

    if (!token) {
      return res.status(401).json({
        error: "Please log in first."
      });
    }

    connection = await getConnection();

    const result = await connection.execute(
      `SELECT
         u.user_id,
         u.username,
         u.full_name,
         u.role
       FROM app_sessions s
       JOIN app_users u
         ON u.user_id = s.user_id
       WHERE s.token_hash = :tokenHash
         AND s.revoked_at IS NULL
         AND s.expires_at > SYSTIMESTAMP
         AND u.is_active = 'Y'`,
      {
        tokenHash: hashToken(token)
      }
    );

    if (result.rows.length === 0) {
      return res.status(401).json({
        error: "Session expired. Please log in again."
      });
    }

    const user = result.rows[0];

    req.user = {
      USER_ID: user.USER_ID,
      USERNAME: user.USERNAME,
      FULL_NAME: user.FULL_NAME,
      ROLE: user.ROLE
    };

    next();

  } catch (error) {
    console.error("Authentication error:", error);

    res.status(500).json({
      error: "Authentication failed."
    });

  } finally {
    if (connection) {
      await connection.close();
    }
  }
}

// =====================================================
// 6. ROLE AUTHORIZATION MIDDLEWARE
// =====================================================

function requireRole(...allowedRoles) {
  return (req, res, next) => {
    if (!req.user || !allowedRoles.includes(req.user.ROLE)) {
      return res.status(403).json({
        error: "You do not have permission to perform this action."
      });
    }

    next();
  };
}

// =====================================================
// 7. HEALTH CHECK
// =====================================================

app.get("/api/health", async (req, res) => {
  let connection;

  try {
    connection = await getConnection();

    const result = await connection.execute(
      `SELECT
         USER AS USERNAME,
         SYS_CONTEXT('USERENV', 'SERVICE_NAME') AS SERVICE_NAME
       FROM DUAL`
    );

    res.json({
      status: "Connected",
      database: result.rows[0]
    });

  } catch (error) {
    res.status(500).json({
      status: "Disconnected",
      error: error.message
    });

  } finally {
    if (connection) await connection.close();
  }
});

// =====================================================
// 8. LIST AVAILABLE TABLES
// =====================================================

app.get("/api/tables", requireAuth, (req, res) => {
  res.json(
    Object.keys(TABLES).map(name => ({
      name,
      table: TABLES[name].table
    }))
  );
});

// =====================================================
// 9. REGISTER ACCOUNT
// Public registration creates CASHIER accounts only.
// =====================================================

app.post("/api/auth/register", async (req, res) => {
  const username = String(req.body.username || "").trim();
  const fullName = String(req.body.fullName || "").trim();
  const password = String(req.body.password || "");

  if (!username || !fullName || !password) {
    return res.status(400).json({
      message: "All fields are required."
    });
  }

  if (username.length > 50 || fullName.length > 100) {
    return res.status(400).json({
      message: "Username or full name is too long."
    });
  }

  if (password.length < 10) {
    return res.status(400).json({
      message: "Password must contain at least 10 characters."
    });
  }

  let connection;

  try {
    connection = await getConnection();

    const existing = await connection.execute(
      `SELECT user_id
       FROM app_users
       WHERE UPPER(username) = UPPER(:username)`,
      { username }
    );

    if (existing.rows.length > 0) {
      return res.status(409).json({
        message: "This username is already registered."
      });
    }

    const passwordHash = await bcrypt.hash(password, 12);

    await connection.execute(
      `INSERT INTO app_users (
         username,
         password_hash,
         full_name,
         role,
         is_active
       )
       VALUES (
         :username,
         :passwordHash,
         :fullName,
         'CASHIER',
         'Y'
       )`,
      {
        username,
        passwordHash,
        fullName
      }
    );

    await writeAudit(connection, {
      username,
      action: "REGISTER",
      ipAddress: req.ip,
      details: "New cashier account registered"
    });

    await connection.commit();

    res.status(201).json({
      message: "Registration successful. You can now log in."
    });

  } catch (error) {
    if (connection) await connection.rollback();

    console.error("Registration error:", error);

    res.status(500).json({
      message: "Registration failed.",
      error: error.message
    });

  } finally {
    if (connection) await connection.close();
  }
});

// =====================================================
// 10. LOGIN
// =====================================================

app.post("/api/auth/login", async (req, res) => {
  const username = String(req.body.username || "")
    .trim()
    .toLowerCase();

  const password = String(req.body.password || "");

  let connection;

  try {
    connection = await getConnection();

    const result = await connection.execute(
      `SELECT
         user_id,
         username,
         full_name,
         password_hash,
         role
       FROM app_users
       WHERE LOWER(username) = :username
         AND is_active = 'Y'`,
      { username }
    );

    const user = result.rows[0];

    if (!user || !(await bcrypt.compare(password, user.PASSWORD_HASH))) {
      await writeAudit(connection, {
        username,
        action: "LOGIN_FAILED",
        ipAddress: req.ip,
        details: "Invalid username or password"
      });

      await connection.commit();

      return res.status(401).json({
        error: "Invalid username or password."
      });
    }

    const token = crypto.randomBytes(32).toString("hex");

    const expiresAt = new Date(
      Date.now() + SESSION_DAYS * 24 * 60 * 60 * 1000
    );

    await connection.execute(
      `INSERT INTO app_sessions (
         user_id,
         token_hash,
         expires_at
       )
       VALUES (
         :userId,
         :tokenHash,
         :expiresAt
       )`,
      {
        userId: user.USER_ID,
        tokenHash: hashToken(token),
        expiresAt
      }
    );

    await writeAudit(connection, {
      userId: user.USER_ID,
      username: user.USERNAME,
      action: "LOGIN_SUCCESS",
      ipAddress: req.ip,
      details: "User logged in"
    });

    await connection.commit();

    res.cookie(COOKIE_NAME, token, {
      httpOnly: true,
      secure: process.env.NODE_ENV === "production",
      sameSite: "strict",
      maxAge: SESSION_DAYS * 24 * 60 * 60 * 1000,
      path: "/"
    });

    res.json({
      message: "Login successful.",
      user: {
        id: user.USER_ID,
        username: user.USERNAME,
        fullName: user.FULL_NAME,
        role: user.ROLE
      }
    });

  } catch (error) {
    if (connection) await connection.rollback();

    console.error("Login error:", error);

    res.status(500).json({
      error: error.message
    });

  } finally {
    if (connection) await connection.close();
  }
});

// =====================================================
// 11. CURRENT LOGGED-IN USER
// =====================================================

app.get("/api/auth/me", requireAuth, (req, res) => {
  res.json({
    user: {
      id: req.user.USER_ID,
      username: req.user.USERNAME,
      fullName: req.user.FULL_NAME,
      role: req.user.ROLE
    }
  });
});

// =====================================================
// 12. LOGOUT
// =====================================================

app.post("/api/auth/logout", requireAuth, async (req, res) => {
  let connection;

  try {
    connection = await getConnection();

    const token = req.cookies[COOKIE_NAME];

    await connection.execute(
      `UPDATE app_sessions
       SET revoked_at = SYSTIMESTAMP
       WHERE token_hash = :tokenHash
         AND revoked_at IS NULL`,
      {
        tokenHash: hashToken(token)
      }
    );

    await writeAudit(connection, {
      userId: req.user.USER_ID,
      username: req.user.USERNAME,
      action: "LOGOUT",
      ipAddress: req.ip,
      details: "User logged out"
    });

    await connection.commit();

    res.clearCookie(COOKIE_NAME, {
      httpOnly: true,
      secure: process.env.NODE_ENV === "production",
      sameSite: "strict",
      path: "/"
    });

    res.json({
      message: "Logout successful."
    });

  } catch (error) {
    if (connection) await connection.rollback();

    res.status(500).json({
      error: error.message
    });

  } finally {
    if (connection) await connection.close();
  }
});

// =====================================================
// 13. SELECT - VIEW RECORDS
// =====================================================

app.get("/api/:table", requireAuth, async (req, res) => {
  let connection;

  try {
    const config = getTable(req.params.table);

    connection = await getConnection();

    const result = await connection.execute(
      `SELECT *
       FROM ${config.table}
       ORDER BY ${config.pk}`
    );

    res.json(result.rows);

  } catch (error) {
    res.status(error.status || 500).json({
      error: error.message
    });

  } finally {
    if (connection) await connection.close();
  }
});

// =====================================================
// 14. INSERT - ADD RECORD
// =====================================================

app.post("/api/:table", requireAuth, async (req, res) => {
  let connection;

  try {
    const config = getTable(req.params.table);
    const values = prepareValues(config, req.body);
    const fields = Object.keys(values);

    if (fields.length === 0) {
      return res.status(400).json({
        error: "Enter at least one valid field."
      });
    }

    const columns = fields.join(", ");

    const expressions = fields
      .map(field => sqlValue(config, field))
      .join(", ");

    connection = await getConnection();

    const result = await connection.execute(
      `INSERT INTO ${config.table} (${columns})
       VALUES (${expressions})
       RETURNING ${config.pk} INTO :newId`,
      {
        ...values,
        newId: {
          dir: oracledb.BIND_OUT,
          type: oracledb.NUMBER
        }
      }
    );

    const newId = result.outBinds.newId[0];

    await writeAudit(connection, {
      userId: req.user.USER_ID,
      username: req.user.USERNAME,
      action: "INSERT",
      tableName: config.table,
      recordId: newId,
      ipAddress: req.ip,
      details: "Record inserted"
    });

    await connection.commit();

    res.status(201).json({
      message: "Record inserted successfully.",
      id: newId
    });

  } catch (error) {
    if (connection) await connection.rollback();

    res.status(error.status || 500).json({
      error: error.message
    });

  } finally {
    if (connection) await connection.close();
  }
});

// =====================================================
// 15. UPDATE - EDIT RECORD
// =====================================================

app.put("/api/:table/:id", requireAuth, async (req, res) => {
  let connection;

  try {
    const config = getTable(req.params.table);
    const recordId = getRecordId(req.params.id);

    const values = prepareValues(config, req.body);
    const fields = Object.keys(values);

    if (fields.length === 0) {
      return res.status(400).json({
        error: "No editable fields supplied."
      });
    }

    const assignments = fields
      .map(field => `${field} = ${sqlValue(config, field)}`)
      .join(", ");

    connection = await getConnection();

    const result = await connection.execute(
      `UPDATE ${config.table}
       SET ${assignments}
       WHERE ${config.pk} = :recordId`,
      {
        ...values,
        recordId
      }
    );

    if (result.rowsAffected === 0) {
      return res.status(404).json({
        error: "Record not found."
      });
    }

    await writeAudit(connection, {
      userId: req.user.USER_ID,
      username: req.user.USERNAME,
      action: "UPDATE",
      tableName: config.table,
      recordId,
      ipAddress: req.ip,
      details: "Record updated"
    });

    await connection.commit();

    res.json({
      message: "Record updated successfully."
    });

  } catch (error) {
    if (connection) await connection.rollback();

    res.status(error.status || 500).json({
      error: error.message
    });

  } finally {
    if (connection) await connection.close();
  }
});

// =====================================================
// 16. DELETE - REMOVE RECORD
// Only ADMIN can delete records.
// =====================================================

app.delete(
  "/api/:table/:id",
  requireAuth,
  requireRole("ADMIN"),
  async (req, res) => {
    let connection;

    try {
      const config = getTable(req.params.table);
      const recordId = getRecordId(req.params.id);

      connection = await getConnection();

      const result = await connection.execute(
        `DELETE FROM ${config.table}
         WHERE ${config.pk} = :recordId`,
        { recordId }
      );

      if (result.rowsAffected === 0) {
        return res.status(404).json({
          error: "Record not found."
        });
      }

      await writeAudit(connection, {
        userId: req.user.USER_ID,
        username: req.user.USERNAME,
        action: "DELETE",
        tableName: config.table,
        recordId,
        ipAddress: req.ip,
        details: "Record deleted"
      });

      await connection.commit();

      res.json({
        message: "Record deleted successfully."
      });

    } catch (error) {
      if (connection) await connection.rollback();

      res.status(error.status || 500).json({
        error: error.message,
        explanation:
          "Oracle may prevent deletion because another record depends on this record."
      });

    } finally {
      if (connection) await connection.close();
    }
  }
);

// =====================================================
// 17. ADMIN-ONLY SECURITY AUDIT
// =====================================================

app.get(
  "/api/security-audit",
  requireAuth,
  requireRole("ADMIN"),
  async (req, res) => {
    let connection;

    try {
      connection = await getConnection();

      const result = await connection.execute(
        `SELECT
           audit_id,
           user_id,
           username,
           action,
           table_name,
           record_id,
           ip_address,
           details,
           event_time
         FROM app_security_audit
         ORDER BY event_time DESC
         FETCH FIRST 200 ROWS ONLY`
      );

      res.json(result.rows);

    } catch (error) {
      res.status(500).json({
        error: error.message
      });

    } finally {
      if (connection) await connection.close();
    }
  }
);

// =====================================================
// 18. GENERAL ERROR HANDLER
// =====================================================

app.use((err, req, res, next) => {
  console.error(err);

  res.status(err.status || 500).json({
    error: err.message || "Internal server error."
  });
});

// =====================================================
// 19. START SERVER
// =====================================================

app.listen(PORT, () => {
  console.log("--------------------------------------");
  console.log("RETAIL SALES AND TRANSACTION MANAGER");
  console.log("--------------------------------------");
  console.log(`Server running at http://localhost:${PORT}`);
});
