import React, { useState, useEffect, useCallback } from 'react';
import './App.css';

// In production / Kubernetes, the frontend communicates via relative API path '/api' routed by Nginx/Ingress
// In local development, it falls back to http://localhost:5000
const API_BASE = process.env.REACT_APP_API_URL || '';

function App() {
  const [health, setHealth] = useState(null);
  const [ready, setReady] = useState(null);
  const [version, setVersion] = useState(null);
  const [users, setUsers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [lastUpdated, setLastUpdated] = useState(new Date());

  // Form State
  const [formData, setFormData] = useState({
    username: '',
    email: '',
    full_name: '',
    role: 'developer'
  });
  const [submitting, setSubmitting] = useState(false);

  // Fetch application health and readiness status
  const fetchSystemStatus = useCallback(async () => {
    try {
      const [healthRes, readyRes, versionRes] = await Promise.allSettled([
        fetch(`${API_BASE}/health`),
        fetch(`${API_BASE}/ready`),
        fetch(`${API_BASE}/version`)
      ]);

      if (healthRes.status === 'fulfilled' && healthRes.value.ok) {
        setHealth(await healthRes.value.json());
      } else {
        setHealth({ status: 'unhealthy', uptimeSeconds: 0 });
      }

      if (readyRes.status === 'fulfilled' && readyRes.value.ok) {
        setReady(await readyRes.value.json());
      } else {
        setReady({ status: 'not_ready', checks: { database: { status: 'DOWN' } } });
      }

      if (versionRes.status === 'fulfilled' && versionRes.value.ok) {
        setVersion(await versionRes.value.json());
      }

      setLastUpdated(new Date());
    } catch (err) {
      console.error('Failed to poll system status:', err);
    }
  }, []);

  // Fetch users from the PostgreSQL database via Express API
  const fetchUsers = useCallback(async () => {
    try {
      setLoading(true);
      const res = await fetch(`${API_BASE}/api/users`);
      if (!res.ok) {
        throw new Error(`API Error: ${res.status} ${res.statusText}`);
      }
      const data = await res.json();
      setUsers(data.data || []);
      setError(null);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  // Polling interval for live observability
  useEffect(() => {
    fetchSystemStatus();
    fetchUsers();

    const interval = setInterval(() => {
      fetchSystemStatus();
    }, 5000);

    return () => clearInterval(interval);
  }, [fetchSystemStatus, fetchUsers]);

  // Handle User Creation
  const handleCreateUser = async (e) => {
    e.preventDefault();
    if (!formData.username || !formData.email || !formData.full_name) {
      alert('Please fill all required fields');
      return;
    }

    try {
      setSubmitting(true);
      const res = await fetch(`${API_BASE}/api/users`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(formData)
      });

      const data = await res.json();
      if (!res.ok) {
        throw new Error(data.message || 'Failed to create user');
      }

      // Reset form and refresh table
      setFormData({ username: '', email: '', full_name: '', role: 'developer' });
      fetchUsers();
      fetchSystemStatus();
    } catch (err) {
      alert(`Error: ${err.message}`);
    } finally {
      setSubmitting(false);
    }
  };

  // Handle User Deletion
  const handleDeleteUser = async (id) => {
    if (!window.confirm(`Are you sure you want to delete user #${id}?`)) return;

    try {
      const res = await fetch(`${API_BASE}/api/users/${id}`, { method: 'DELETE' });
      if (!res.ok) {
        throw new Error('Failed to delete user');
      }
      fetchUsers();
    } catch (err) {
      alert(`Error: ${err.message}`);
    }
  };

  return (
    <div className="app-container">
      {/* Header */}
      <header className="app-header">
        <div className="brand-section">
          <div className="brand-icon">⚡</div>
          <div className="brand-title">
            <h1>CloudOps Core Dashboard</h1>
            <p>Enterprise Microservices Platform &middot; EKS &amp; Multi-AZ RDS</p>
          </div>
        </div>

        <div className="environment-badge">
          <span className="pulse-dot"></span>
          <span>{health?.environment || 'PROD / K8S'}</span>
        </div>
      </header>

      {/* Observability Metrics Grid */}
      <section className="cards-grid">
        <div className="card">
          <div className="card-header">
            <span className="card-title">Backend API Liveness</span>
            <span className={`status-badge ${health?.status === 'healthy' ? 'healthy' : 'error'}`}>
              {health?.status === 'healthy' ? 'HEALTHY (200)' : 'DEGRADED'}
            </span>
          </div>
          <div className="card-value">
            {health?.uptimeSeconds !== undefined ? `${health.uptimeSeconds}s Uptime` : 'Connecting...'}
          </div>
        </div>

        <div className="card">
          <div className="card-header">
            <span className="card-title">Database Readiness</span>
            <span className={`status-badge ${ready?.checks?.database?.status === 'UP' ? 'healthy' : 'error'}`}>
              {ready?.checks?.database?.status === 'UP' ? 'CONNECTED' : 'DISCONNECTED'}
            </span>
          </div>
          <div className="card-value">
            {ready?.checks?.database?.latencyMs !== undefined ? `${ready.checks.database.latencyMs}ms Latency` : 'N/A'}
          </div>
        </div>

        <div className="card">
          <div className="card-header">
            <span className="card-title">Total Active Records</span>
            <span className="status-badge healthy">POSTGRESQL</span>
          </div>
          <div className="card-value">{users.length} Users</div>
        </div>

        <div className="card">
          <div className="card-header">
            <span className="card-title">Prometheus Telemetry</span>
            <span className="status-badge healthy">SCRAPING</span>
          </div>
          <div className="card-value">
            <a href={`${API_BASE}/metrics`} target="_blank" rel="noreferrer" style={{ color: 'var(--accent-cyan)', textDecoration: 'none', fontSize: '1rem' }}>
              View /metrics &rarr;
            </a>
          </div>
        </div>
      </section>

      {/* Main Two-Column Content Layout */}
      <main className="main-layout">
        {/* Left Column: Create User & System Info */}
        <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
          {/* Create User Panel */}
          <div className="panel">
            <div className="panel-header">
              <h2 className="panel-title">Add Database Record</h2>
            </div>
            <form onSubmit={handleCreateUser}>
              <div className="form-group">
                <label>Username</label>
                <input
                  type="text"
                  className="form-input"
                  placeholder="e.g. devops_ninja"
                  value={formData.username}
                  onChange={(e) => setFormData({ ...formData, username: e.target.value })}
                  required
                />
              </div>

              <div className="form-group">
                <label>Email Address</label>
                <input
                  type="email"
                  className="form-input"
                  placeholder="e.g. user@cloudopscore.io"
                  value={formData.email}
                  onChange={(e) => setFormData({ ...formData, email: e.target.value })}
                  required
                />
              </div>

              <div className="form-group">
                <label>Full Name</label>
                <input
                  type="text"
                  className="form-input"
                  placeholder="e.g. Alex Morgan"
                  value={formData.full_name}
                  onChange={(e) => setFormData({ ...formData, full_name: e.target.value })}
                  required
                />
              </div>

              <div className="form-group">
                <label>System Role</label>
                <select
                  className="form-select"
                  value={formData.role}
                  onChange={(e) => setFormData({ ...formData, role: e.target.value })}
                >
                  <option value="admin">Platform Admin</option>
                  <option value="sre">SRE Engineer</option>
                  <option value="developer">Developer</option>
                  <option value="auditor">Security Auditor</option>
                </select>
              </div>

              <button type="submit" className="btn btn-primary" disabled={submitting}>
                {submitting ? 'Committing to DB...' : 'Create User Entry'}
              </button>
            </form>
          </div>

          {/* System & Runtime Metadata Panel */}
          <div className="panel">
            <div className="panel-header">
              <h2 className="panel-title">Platform Runtime Metadata</h2>
            </div>
            <div className="meta-list">
              <div className="meta-item">
                <span className="meta-key">Service Name:</span>
                <span className="meta-val">{version?.service || 'cloudops-backend'}</span>
              </div>
              <div className="meta-item">
                <span className="meta-key">App Version:</span>
                <span className="meta-val">{version?.version || 'v1.0.0'}</span>
              </div>
              <div className="meta-item">
                <span className="meta-key">Git Commit:</span>
                <span className="meta-val">{version?.commitSha || 'main@head'}</span>
              </div>
              <div className="meta-item">
                <span className="meta-key">Node Runtime:</span>
                <span className="meta-val">{version?.nodeVersion || 'v18.x'}</span>
              </div>
              <div className="meta-item">
                <span className="meta-key">Last Sync Time:</span>
                <span className="meta-val">{lastUpdated.toLocaleTimeString()}</span>
              </div>
            </div>
          </div>
        </div>

        {/* Right Column: Database Table */}
        <div className="panel">
          <div className="panel-header">
            <h2 className="panel-title">Live Database Records (PostgreSQL)</h2>
            <button className="btn btn-primary" style={{ width: 'auto', padding: '0.4rem 0.85rem', fontSize: '0.8rem' }} onClick={fetchUsers}>
              Refresh Table
            </button>
          </div>

          {error && (
            <div style={{ padding: '1rem', background: 'rgba(239, 68, 68, 0.1)', border: '1px solid rgba(239, 68, 68, 0.3)', borderRadius: '8px', color: 'var(--accent-red)', marginBottom: '1rem', fontSize: '0.875rem' }}>
              <strong>API Error:</strong> {error}. Make sure the backend server and database are running.
            </div>
          )}

          {loading && users.length === 0 ? (
            <p style={{ color: 'var(--text-secondary)', padding: '2rem', textAlign: 'center' }}>Querying PostgreSQL database...</p>
          ) : users.length === 0 ? (
            <p style={{ color: 'var(--text-secondary)', padding: '2rem', textAlign: 'center' }}>No records found in database.</p>
          ) : (
            <div className="table-container">
              <table>
                <thead>
                  <tr>
                    <th>ID</th>
                    <th>User</th>
                    <th>Email</th>
                    <th>Role</th>
                    <th>Created</th>
                    <th>Action</th>
                  </tr>
                </thead>
                <tbody>
                  {users.map((u) => (
                    <tr key={u.id}>
                      <td style={{ fontFamily: 'var(--font-mono)', color: 'var(--accent-cyan)' }}>#{u.id}</td>
                      <td>
                        <strong>{u.full_name}</strong>
                        <div style={{ color: 'var(--text-secondary)', fontSize: '0.75rem' }}>@{u.username}</div>
                      </td>
                      <td style={{ color: 'var(--text-secondary)' }}>{u.email}</td>
                      <td>
                        <span className="role-badge">{u.role}</span>
                      </td>
                      <td style={{ color: 'var(--text-secondary)', fontSize: '0.8rem' }}>
                        {new Date(u.created_at).toLocaleDateString()}
                      </td>
                      <td>
                        <button className="btn btn-danger" onClick={() => handleDeleteUser(u.id)}>
                          Delete
                        </button>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </div>
      </main>
    </div>
  );
}

export default App;
