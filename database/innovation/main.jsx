
import React, { useEffect, useState } from "react";
import { createRoot } from "react-dom/client";
import "./style.css";

const API = "http://localhost:4000/api";

// DATABASE TABLES
const TABLES = [
  "category",
  "supplier",
  "customer",
  "employee",
  "product",
  "sale",
  "sale_item",
  "payment"
];

// TABLE FIELDS
const FIELDS = {
  category: ["category_name", "description"],
  supplier: ["supplier_name", "phone", "email"],
  customer: ["full_name", "phone", "email", "city", "registered_date"],
  employee: ["full_name", "role", "hire_date"],
  product: [
    "product_name",
    "category_id",
    "supplier_id",
    "unit_price",
    "stock_qty",
    "status"
  ],
  sale: [
    "receipt_no",
    "customer_id",
    "employee_id",
    "sale_date",
    "status"
  ],
  sale_item: [
    "sale_id",
    "product_id",
    "quantity",
    "unit_price"
  ],
  payment: [
    "sale_id",
    "amount",
    "method",
    "payment_date"
  ]
};

// PRIMARY KEYS
const PRIMARY_KEYS = {
  category: "CATEGORY_ID",
  supplier: "SUPPLIER_ID",
  customer: "CUSTOMER_ID",
  employee: "EMPLOYEE_ID",
  product: "PRODUCT_ID",
  sale: "SALE_ID",
  sale_item: "SALE_ITEM_ID",
  payment: "PAYMENT_ID"
};

// DATE FIELDS
const DATE_FIELDS = [
  "registered_date",
  "hire_date",
  "sale_date",
  "payment_date"
];

// FORMAT DATE
function formatDate(value) {
  if (!value) return "";

  const date = new Date(value);

  if (Number.isNaN(date.getTime())) return "";

  return date.toISOString().slice(0, 10);
}

function Dashboard() {

  // =====================================
  // 1. AUTHENTICATION STATES
  // =====================================

  const [user, setUser] = useState(null);

  const [username, setUsername] = useState("");
  const [password, setPassword] = useState("");

  const [loginError, setLoginError] = useState("");
  const [authChecking, setAuthChecking] = useState(true);

  // REGISTRATION STATES
  const [showRegister, setShowRegister] = useState(false);

  const [registerForm, setRegisterForm] = useState({
    username: "",
    fullName: "",
    password: ""
  });

  // =====================================
  // 2. DATABASE STATES
  // =====================================

  const [table, setTable] = useState("category");

  const [records, setRecords] = useState([]);

  const [editingId, setEditingId] = useState(null);

  const [form, setForm] = useState({});

  const fields = FIELDS[table];
  const primaryKey = PRIMARY_KEYS[table];

  // =====================================
  // 3. DASHBOARD STATES
  // =====================================

  const [message, setMessage] = useState("");

  const [health, setHealth] = useState("Checking...");

  const [loading, setLoading] = useState(false);

  // =====================================
  // 4. SECURITY AUDIT STATES
  // =====================================

  const [auditRecords, setAuditRecords] = useState([]);

  const [showAudit, setShowAudit] = useState(false);

  // =====================================
  // 5. CHECK EXISTING LOGIN SESSION
  // =====================================

  useEffect(() => {

    async function checkSession() {

      try {

        const response = await fetch(`${API}/auth/me`, {
          credentials: "include"
        });

        if (!response.ok) {
          setUser(null);
          return;
        }

        const data = await response.json();
        const current = data.user;

        if (!current) {
          setUser(null);
          return;
        }

        setUser({
          id: current.id ?? current.USER_ID,
          username: current.username ?? current.USERNAME,
          fullName: current.fullName ?? current.FULL_NAME,
          role: current.role ?? current.ROLE
        });

      } catch (error) {

        setUser(null);

      } finally {

        setAuthChecking(false);

      }

    }

    checkSession();

  }, []);

  // =====================================
  // 6. REGISTER ACCOUNT
  // =====================================

  async function registerAccount(event) {

    event.preventDefault();

    setLoginError("");

    try {

      const response = await fetch(`${API}/auth/register`, {
        method: "POST",

        headers: {
          "Content-Type": "application/json"
        },

        credentials: "include",

        body: JSON.stringify(registerForm)
      });

      const data = await response.json();

      if (!response.ok) {
        throw new Error(
          data.message || data.error || "Registration failed."
        );
      }

      alert(data.message || "Registration successful.");

      setRegisterForm({
        username: "",
        fullName: "",
        password: ""
      });

      setShowRegister(false);

      setUsername(registerForm.username);
      setPassword("");

    } catch (error) {

      setLoginError(error.message);

    }

  }

  // =====================================
  // 7. LOGIN
  // =====================================

  async function handleLogin(event) {

    event.preventDefault();

    setLoginError("");

    try {

      const response = await fetch(`${API}/auth/login`, {
        method: "POST",

        credentials: "include",

        headers: {
          "Content-Type": "application/json"
        },

        body: JSON.stringify({
          username,
          password
        })
      });

      const data = await response.json();

      if (!response.ok) {
        throw new Error(
          data.message || data.error || "Login failed."
        );
      }

      const current = data.user;

      if (!current) {
        throw new Error("Login response did not contain user information.");
      }

      setUser({
        id: current.id ?? current.USER_ID,
        username: current.username ?? current.USERNAME,
        fullName: current.fullName ?? current.FULL_NAME,
        role: current.role ?? current.ROLE
      });

      setPassword("");
      setLoginError("");
      setMessage("");

    } catch (error) {

      setLoginError(error.message);

    }

  }

  // =====================================
  // 8. LOGOUT
  // =====================================

  async function handleLogout() {

    try {

      const response = await fetch(`${API}/auth/logout`, {
        method: "POST",
        credentials: "include"
      });

      const data = await response.json();

      if (!response.ok) {
        throw new Error(
          data.message || data.error || "Logout failed."
        );
      }

      setUser(null);
      setRecords([]);
      setAuditRecords([]);
      setShowAudit(false);
      setMessage("");
      setHealth("Checking...");
      resetForm();

      setUsername("");
      setPassword("");

    } catch (error) {

      setMessage(error.message);

    }

  }

  // =====================================
  // 9. DATABASE CONNECTION STATUS
  // =====================================

  async function checkHealth() {

    try {

      const response = await fetch(`${API}/health`, {
        credentials: "include"
      });

      const data = await response.json();

      if (!response.ok) {
        throw new Error("Database connection failed.");
      }

      setHealth(
        `Connected: ${data.database?.SERVICE_NAME || "Oracle Database"}`
      );

    } catch (error) {

      setHealth(error.message || "Backend unavailable");

    }

  }

  // =====================================
  // 10. LOAD DATABASE RECORDS
  // =====================================

  async function loadRecords() {

    if (!user) return;

    setLoading(true);
    setMessage("");

    try {

      const response = await fetch(`${API}/${table}`, {
        credentials: "include"
      });

      const data = await response.json();

      if (!response.ok) {
        throw new Error(
          data.message || data.error || "Could not load records."
        );
      }

      setRecords(Array.isArray(data) ? data : []);

    } catch (error) {

      setRecords([]);
      setMessage(error.message);

      if (
        error.message.toLowerCase().includes("session") ||
        error.message.toLowerCase().includes("unauthorized")
      ) {
        setUser(null);
      }

    } finally {

      setLoading(false);

    }

  }

  // =====================================
  // 11. LOAD SECURITY AUDIT
  // =====================================

  async function loadAudit() {

    try {

      const response = await fetch(`${API}/security-audit`, {
        credentials: "include"
      });

      const data = await response.json();

      if (!response.ok) {
        throw new Error(
          data.message || data.error || "Could not load audit history."
        );
      }

      setAuditRecords(Array.isArray(data) ? data : []);

      setShowAudit(true);

    } catch (error) {

      setMessage(error.message);

    }

  }

  // =====================================
  // 12. CHECK DATABASE AFTER LOGIN
  // =====================================

  useEffect(() => {

    if (user) {
      checkHealth();
    }

  }, [user]);

  // =====================================
  // 13. LOAD SELECTED TABLE
  // =====================================

  useEffect(() => {

    if (user) {

      setForm({});
      setEditingId(null);

      loadRecords();

    }

  }, [table, user]);

  // =====================================
  // 14. FORM INPUT
  // =====================================

  function handleChange(event) {

    const { name, value } = event.target;

    setForm(previous => ({
      ...previous,
      [name]: value
    }));

  }

  // =====================================
  // 15. EDIT RECORD
  // =====================================

  function startEdit(record) {

    const id = record[primaryKey];

    setEditingId(id);

    const newForm = {};

    fields.forEach(field => {

      const value =
        record[field.toUpperCase()] ?? record[field];

      newForm[field] = DATE_FIELDS.includes(field)
        ? formatDate(value)
        : value ?? "";

    });

    setForm(newForm);

    window.scrollTo({
      top: 0,
      behavior: "smooth"
    });

  }

  // =====================================
  // 16. CLEAR FORM
  // =====================================

  function resetForm() {

    setForm({});
    setEditingId(null);

  }

  // =====================================
  // 17. INSERT OR UPDATE RECORD
  // =====================================

  async function saveRecord(event) {

    event.preventDefault();

    setMessage("");

    const url = editingId
      ? `${API}/${table}/${editingId}`
      : `${API}/${table}`;

    const method = editingId ? "PUT" : "POST";

    const payload = {};

    fields.forEach(field => {

      const value = form[field];

      if (value !== undefined && value !== "") {
        payload[field] = value;
      }

    });

    try {

      const response = await fetch(url, {

        method,

        credentials: "include",

        headers: {
          "Content-Type": "application/json"
        },

        body: JSON.stringify(payload)

      });

      const data = await response.json();

      if (!response.ok) {
        throw new Error(
          data.message || data.error || "Operation failed."
        );
      }

      setMessage(
        data.message ||
        (editingId
          ? "Record updated successfully."
          : "Record inserted successfully.")
      );

      resetForm();

      await loadRecords();

    } catch (error) {

      setMessage(error.message);

    }

  }

  // =====================================
  // 18. DELETE RECORD
  // =====================================

  async function deleteRecord(id) {

    const confirmed = window.confirm(
      "Are you sure you want to delete this record?"
    );

    if (!confirmed) return;

    try {

      const response = await fetch(
        `${API}/${table}/${id}`,
        {
          method: "DELETE",
          credentials: "include"
        }
      );

      const data = await response.json();

      if (!response.ok) {
        throw new Error(
          data.message || data.error || "Delete failed."
        );
      }

      setMessage(
        data.message || "Record deleted successfully."
      );

      await loadRecords();

    } catch (error) {

      setMessage(error.message);

    }

  }

  // =====================================
  // 19. AUTHENTICATION CHECKING SCREEN
  // =====================================

  if (authChecking) {

    return (
      <div className="login-screen">
        <h2>Checking login...</h2>
      </div>
    );

  }

  // =====================================
  // 20. LOGIN AND REGISTRATION SCREEN
  // =====================================

  if (!user) {

    return (

      <div className="login-screen">

        {showRegister ? (

          // REGISTRATION FORM

          <form
            className="login-card"
            onSubmit={registerAccount}
          >

            <h1>Create Account</h1>

            <p>
              Register to access the Retail Management System.
            </p>

            <label>Full Name</label>

            <input
              type="text"
              value={registerForm.fullName}
              onChange={event =>
                setRegisterForm({
                  ...registerForm,
                  fullName: event.target.value
                })
              }
              placeholder="Enter your full name"
              required
              autoComplete="name"
            />

            <label>Username</label>

            <input
              type="text"
              value={registerForm.username}
              onChange={event =>
                setRegisterForm({
                  ...registerForm,
                  username: event.target.value
                })
              }
              placeholder="Create a username"
              required
              autoComplete="username"
            />

            <label>Password</label>

            <input
              type="password"
              value={registerForm.password}
              onChange={event =>
                setRegisterForm({
                  ...registerForm,
                  password: event.target.value
                })
              }
              placeholder="Minimum 10 characters"
              minLength={10}
              required
              autoComplete="new-password"
            />

            {loginError && (
              <p className="login-error">
                {loginError}
              </p>
            )}

            <button
              className="primary"
              type="submit"
            >
              Register
            </button>

            <p>
              Already have an account?{" "}

              <button
                type="button"
                className="text-button"
                onClick={() => {
                  setShowRegister(false);
                  setLoginError("");
                }}
              >
                Login
              </button>
            </p>

            <p className="role-note">
              New accounts are registered as CASHIER.
            </p>

          </form>

        ) : (

          // LOGIN FORM

          <form
            className="login-card"
            onSubmit={handleLogin}
          >

            <h1>Retail Manager</h1>

            <p>
              Sign in to access the Retail Sales
              and Transaction Manager.
            </p>

            <label>Username</label>

            <input
              type="text"
              value={username}
              onChange={event => setUsername(event.target.value)}
              placeholder="Enter your username"
              required
              autoComplete="username"
            />

            <label>Password</label>

            <input
              type="password"
              value={password}
              onChange={event => setPassword(event.target.value)}
              placeholder="Enter your password"
              required
              autoComplete="current-password"
            />

            {loginError && (
              <p className="login-error">
                {loginError}
              </p>
            )}

            <button
              className="primary"
              type="submit"
            >
              Login
            </button>

            <p>
              Don't have an account?{" "}

              <button
                type="button"
                className="text-button"
                onClick={() => {
                  setShowRegister(true);
                  setLoginError("");
                }}
              >
                Create Account
              </button>
            </p>

          </form>

        )}

      </div>

    );

  }

  // =====================================
  // 21. DASHBOARD TABLE COLUMNS
  // =====================================

  const columns = records.length
    ? Object.keys(records[0])
    : [];

  // =====================================
  // 22. MAIN DASHBOARD
  // =====================================

  return (

    <div className="app">

      {/* SIDEBAR */}

      <aside className="sidebar">

        <h2>Retail Manager</h2>

        <p>Database Dashboard</p>

        <div className="menu">

          {TABLES.map(item => (

            <button
              key={item}
              className={
                table === item && !showAudit
                  ? "active"
                  : ""
              }
              onClick={() => {
                setTable(item);
                setShowAudit(false);
                setMessage("");
              }}
            >
              {item.replace("_", " ").toUpperCase()}
            </button>

          ))}

          {user.role === "ADMIN" && (

            <button
              className={showAudit ? "active" : ""}
              onClick={loadAudit}
            >
              SECURITY AUDIT
            </button>

          )}

        </div>

      </aside>

      {/* MAIN CONTENT */}

      <main className="main">

        {/* HEADER */}

        <header className="topbar">

          <div>

            <h1>Retail Sales and Transaction Manager</h1>

            <p>
              Manage your Oracle database records.
            </p>

          </div>

          <div className="user-info">

            <span>
              Welcome, <strong>{user.fullName}</strong>
            </span>

            <span className="role">
              {user.role}
            </span>

            <button
              className="logout-button"
              onClick={handleLogout}
            >
              Logout
            </button>

          </div>

        </header>

        {/* CONNECTION STATUS */}

        <p
          className={
            health.startsWith("Connected")
              ? "connected"
              : "disconnected"
          }
        >
          {health}
        </p>

        {/* GENERAL MESSAGE */}

        {message && !showAudit && (
          <p className="message">{message}</p>
        )}

        {/* ================================= */}
        {/* SECURITY AUDIT SCREEN */}
        {/* ================================= */}

        {showAudit ? (

          <section className="panel">

            <div className="table-heading">

              <div>

                <h2>Security Audit History</h2>

                <p>
                  Monitor user activities and security events.
                </p>

              </div>

              <button
                className="secondary"
                onClick={loadAudit}
              >
                Refresh Audit
              </button>

            </div>

            <div className="table-wrapper">

              {auditRecords.length === 0 ? (

                <p>No audit records found.</p>

              ) : (

                <table>

                  <thead>

                    <tr>
                      <th>Audit ID</th>
                      <th>Username</th>
                      <th>Action</th>
                      <th>Table</th>
                      <th>Record ID</th>
                      <th>IP Address</th>
                      <th>Date</th>
                      <th>Details</th>
                    </tr>

                  </thead>

                  <tbody>

                    {auditRecords.map((item, index) => (

                      <tr key={item.AUDIT_ID ?? index}>

                        <td>{item.AUDIT_ID}</td>

                        <td>{item.USERNAME || "-"}</td>

                        <td>{item.ACTION}</td>

                        <td>{item.TABLE_NAME || "-"}</td>

                        <td>{item.RECORD_ID || "-"}</td>

                        <td>{item.IP_ADDRESS || "-"}</td>

                        <td>{String(item.EVENT_TIME || "")}</td>

                        <td>{item.DETAILS || "-"}</td>

                      </tr>

                    ))}

                  </tbody>

                </table>

              )}

            </div>

          </section>

        ) : (

          <>

            {/* ================================= */}
            {/* STATISTICS */}
            {/* ================================= */}

            <section className="stats">

              <div className="stat-card">

                <h3>Selected Table</h3>

                <strong>{table.toUpperCase()}</strong>

              </div>

              <div className="stat-card">

                <h3>Total Records</h3>

                <strong>{records.length}</strong>

              </div>

              <div className="stat-card">

                <h3>Operations</h3>

                <strong>CRUD</strong>

              </div>

            </section>

            {/* ================================= */}
            {/* INSERT AND UPDATE FORM */}
            {/* ================================= */}

            <section className="panel">

              <h2>
                {editingId
                  ? "Update Record"
                  : "Insert New Record"}
              </h2>

              <form onSubmit={saveRecord}>

                <div className="form-grid">

                  {fields.map(field => (

                    <label key={field}>

                      {field.replaceAll("_", " ").toUpperCase()}

                      {/* EMPLOYEE ROLE */}

                      {field === "role" ? (

                        <select
                          name={field}
                          value={form[field] ?? "CASHIER"}
                          onChange={handleChange}
                        >

                          <option value="CASHIER">CASHIER</option>

                          <option value="MANAGER">MANAGER</option>

                          <option value="SUPERVISOR">SUPERVISOR</option>

                        </select>

                      ) : field === "status" && table === "product" ? (

                        <select
                          name={field}
                          value={form[field] ?? "ACTIVE"}
                          onChange={handleChange}
                        >

                          <option value="ACTIVE">ACTIVE</option>

                          <option value="DISCONTINUED">
                            DISCONTINUED
                          </option>

                        </select>

                      ) : field === "status" && table === "sale" ? (

                        <select
                          name={field}
                          value={form[field] ?? "COMPLETED"}
                          onChange={handleChange}
                        >

                          <option value="COMPLETED">COMPLETED</option>

                          <option value="REFUNDED">REFUNDED</option>

                          <option value="CANCELLED">CANCELLED</option>

                        </select>

                      ) : field === "method" ? (

                        <select
                          name={field}
                          value={form[field] ?? ""}
                          onChange={handleChange}
                          required
                        >

                          <option value="">
                            Choose payment method
                          </option>

                          <option value="CASH">CASH</option>

                          <option value="CARD">CARD</option>

                          <option value="MOBILE_MONEY">
                            MOBILE_MONEY
                          </option>

                        </select>

                      ) : (

                        <input
                          name={field}
                          type={
                            DATE_FIELDS.includes(field)
                              ? "date"
                              : [
                                  "unit_price",
                                  "stock_qty",
                                  "quantity",
                                  "amount",
                                  "category_id",
                                  "supplier_id",
                                  "customer_id",
                                  "employee_id",
                                  "sale_id",
                                  "product_id"
                                ].includes(field)
                                ? "number"
                                : "text"
                          }
                          step={
                            ["unit_price", "amount"].includes(field)
                              ? "0.01"
                              : "1"
                          }
                          value={form[field] ?? ""}
                          onChange={handleChange}
                          required={[
                            "category_name",
                            "supplier_name",
                            "full_name",
                            "phone",
                            "product_name",
                            "category_id",
                            "receipt_no",
                            "customer_id",
                            "employee_id",
                            "sale_id",
                            "product_id",
                            "quantity",
                            "unit_price",
                            "amount",
                            "method"
                          ].includes(field)}
                        />

                      )}

                    </label>

                  ))}

                </div>

                <div className="form-actions">

                  <button
                    className="primary"
                    type="submit"
                  >
                    {editingId
                      ? "Update Record"
                      : "Insert Record"}
                  </button>

                  <button
                    className="secondary"
                    type="button"
                    onClick={resetForm}
                  >
                    Clear
                  </button>

                </div>

              </form>

            </section>

            {/* ================================= */}
            {/* DATABASE RECORDS TABLE */}
            {/* ================================= */}

            <section className="panel">

              <div className="table-heading">

                <div>

                  <h2>
                    {table.replace("_", " ").toUpperCase()} Records
                  </h2>

                  <p>
                    View, edit and manage database records.
                  </p>

                </div>

                <button
                  className="secondary"
                  onClick={loadRecords}
                >
                  Refresh
                </button>

              </div>

              {loading ? (

                <p>Loading records...</p>

              ) : records.length === 0 ? (

                <p>No records found in this table.</p>

              ) : (

                <div className="table-wrapper">

                  <table>

                    <thead>

                      <tr>

                        {columns.map(column => (

                          <th key={column}>
                            {column}
                          </th>

                        ))}

                        <th>ACTIONS</th>

                      </tr>

                    </thead>

                    <tbody>

                      {records.map((record, index) => {

                        const id = record[primaryKey];

                        return (

                          <tr key={id ?? index}>

                            {columns.map(column => (

                              <td key={column}>

                                {record[column] instanceof Date
                                  ? record[column].toLocaleDateString()
                                  : String(record[column] ?? "")}

                              </td>

                            ))}

                            <td className="actions">

                              <button
                                className="edit"
                                onClick={() => startEdit(record)}
                              >
                                Edit
                              </button>

                              {user.role === "ADMIN" && (

                                <button
                                  className="delete"
                                  onClick={() => deleteRecord(id)}
                                >
                                  Delete
                                </button>

                              )}

                            </td>

                          </tr>

                        );

                      })}

                    </tbody>

                  </table>

                </div>

              )}

            </section>

          </>

        )}

      </main>

    </div>

  );

}

// =====================================
// 23. START REACT APPLICATION
// =====================================

createRoot(document.getElementById("root")).render(
  <Dashboard />
);
