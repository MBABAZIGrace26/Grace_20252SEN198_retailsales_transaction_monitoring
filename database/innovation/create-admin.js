
import dotenv from "dotenv";
import oracledb from "oracledb";
import bcrypt from "bcryptjs";
import readline from "node:readline/promises";
import { stdin as input, stdout as output } from "node:process";


app.use(cors({
  origin: "http://localhost:5173",
  credentials: true
}));

app.use(express.json());
app.use(cookieParser());

dotenv.config();


const rl = readline.createInterface({ input, output });

let connection;

const COOKIE_NAME = "retail_session";
const SESSION_DAYS = 8;


const COOKIE_NAME = "retail_session";
const SESSION_DAYS = 8;

function hashToken(token) {
  return crypto.createHash("sha256").update(token).digest("hex");
}

async function writeAudit(connection, data) {
  await connection.execute(
    `INSERT INTO app_security_audit
      (user_id, username, action, table_name,
       record_id, ip_address, details)
     VALUES
      (:userId, :username, :action, :tableName,
       :recordId, :ipAddress, :details)`,
    {
      userId: data.userId ?? null,
      username: data.username ?? null,
      action: data.action,
      tableName: data.tableName ?? null,
      recordId: data.recordId == null ? null : String(data.recordId),
      ipAddress: data.ipAddress ?? null,
      details: data.details ?? null
    }
  );
}

async function requireAuth(req, res, next) {
  let connection;

  try {
    const token = req.cookies?.[COOKIE_NAME];

    if (!token) {
      return res.status(401).json({ error: "Please log in first." });
    }

    connection = await getConnection();

    const result = await connection.execute(
      `SELECT u.user_id, u.username, u.full_name, u.role
       FROM app_sessions s
       JOIN app_users u ON u.user_id = s.user_id
       WHERE s.token_hash = :tokenHash
         AND s.revoked_at IS NULL
         AND s.expires_at > SYSTIMESTAMP
         AND u.is_active = 'Y'`,
      { tokenHash: hashToken(token) }
    );

    if (result.rows.length === 0) {
      return res.status(401).json({ error: "Session expired. Please log in again." });
    }

    req.user = result.rows[0];
    next();
  } catch (error) {
    res.status(500).json({ error: "Authentication failed." });
  } finally {
    if (connection) await connection.close();
  }
}

function requireRole(...roles) {
  return (req, res, next) => {
    if (!roles.includes(req.user.role)) {
      return res.status(403).json({
        error: "You do not have permission for this operation."
      });
    }
    next();
  };
}

   

try {
  const username = (await rl.question("Admin username: "))
    .trim()
    .toLowerCase();

  const fullName = (await rl.question("Admin full name: ")).trim();

  const password = await rl.question("Admin password: ");

  if (!username || !fullName || password.length < 10) {
    throw new Error("Enter all details. Password must have at least 10 characters.");
  }

  const passwordHash = await bcrypt.hash(password, 12);

  connection = await oracledb.getConnection({
    user: process.env.ORACLE_USER,
    password: process.env.ORACLE_PASSWORD,
    connectString: process.env.ORACLE_CONNECT_STRING
  });

  await connection.execute(
    `INSERT INTO app_users
      (username, password_hash, full_name, role, is_active)
     VALUES (:username, :passwordHash, :fullName, 'ADMIN', 'Y')`,
    { username, passwordHash, fullName },
    { autoCommit: true }
  );

  console.log("Administrator account created successfully.");
} catch (error) {
  console.error("Could not create administrator:", error.message);
} finally {
  if (connection) await connection.close();
  rl.close();
}
