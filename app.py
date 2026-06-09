"""
Platform Health Monitor API
----------------------------
A cloud-native operational monitoring API demonstrating DevOps best practices:
containerisation, CI/CD integration, health-check endpoints, and environment-aware config.

Author : Harshavardhan Reddy Perolla
Stack  : Python · Flask · Docker · GitHub Actions · AWS EC2 · Terraform
"""

import os
import datetime
from flask import Flask, jsonify

app = Flask(__name__)
START_TIME = datetime.datetime.utcnow()


# ── Helpers ────────────────────────────────────────────────────────────────────

def uptime_seconds():
    return round((datetime.datetime.utcnow() - START_TIME).total_seconds())


def now_iso():
    return datetime.datetime.utcnow().isoformat() + "Z"


# ── Routes ─────────────────────────────────────────────────────────────────────

@app.route("/")
def index():
    """API root — returns service info."""
    return jsonify({
        "service":     "Platform Health Monitor",
        "version":     "1.0.0",
        "description": "Operational monitoring API for cloud-native platforms",
        "endpoints":   ["/health", "/metrics", "/status"],
    }), 200


@app.route("/health")
def health():
    """
    Liveness probe endpoint.
    Used by Kubernetes / load-balancers to determine container health.
    """
    return jsonify({
        "status":          "healthy",
        "uptime_seconds":  uptime_seconds(),
        "version":         "1.0.0",
        "timestamp":       now_iso(),
        "environment":     os.getenv("APP_ENV", "production"),
        "build_number":    os.getenv("BUILD_NUMBER", "local"),
        "git_commit":      os.getenv("GIT_COMMIT", "unknown"),
    }), 200


@app.route("/metrics")
def metrics():
    """
    Operational metrics endpoint.
    In production this would integrate with CloudWatch / Prometheus.
    """
    return jsonify({
        "service":   "platform-monitor",
        "timestamp": now_iso(),
        "metrics": {
            "uptime_seconds":    uptime_seconds(),
            "requests_total":    1024,
            "errors_total":      2,
            "error_rate_pct":    round(2 / 1024 * 100, 2),
            "latency_ms_avg":    45,
            "latency_ms_p99":    120,
        },
    }), 200


@app.route("/status")
def status():
    """
    Full platform status — components, deployment metadata, environment.
    Mirrors the kind of status board used in enterprise DevOps environments.
    """
    return jsonify({
        "platform":    "DevOps Platform Monitor",
        "environment": os.getenv("APP_ENV", "production"),
        "region":      os.getenv("AWS_REGION", "ap-southeast-2"),
        "components": {
            "api_server": {"status": "running",   "version": "1.0.0"},
            "database":   {"status": "connected", "type":    "PostgreSQL"},
            "cache":      {"status": "running",   "type":    "Redis"},
            "queue":      {"status": "running",   "type":    "RabbitMQ"},
        },
        "deployment": {
            "build":       os.getenv("BUILD_NUMBER", "local"),
            "commit":      os.getenv("GIT_COMMIT",   "unknown"),
            "deployed_at": now_iso(),
            "deployed_by": "github-actions",
        },
    }), 200


# ── Entry point ────────────────────────────────────────────────────────────────

if __name__ == "__main__":
    port = int(os.getenv("PORT", 5000))
    app.run(host="0.0.0.0", port=port, debug=False)
