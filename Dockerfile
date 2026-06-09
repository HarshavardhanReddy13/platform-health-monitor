# ─────────────────────────────────────────────────────────────────────────────
# Stage 1 — Builder
#   Install dependencies in an isolated layer so the final image
#   only carries what it needs (smaller attack surface, faster pulls).
# ─────────────────────────────────────────────────────────────────────────────
FROM python:3.11-slim AS builder

WORKDIR /app

# Install deps into the user home so we can copy cleanly in stage 2
COPY requirements.txt .
RUN pip install --user --no-cache-dir -r requirements.txt


# ─────────────────────────────────────────────────────────────────────────────
# Stage 2 — Production image
# ─────────────────────────────────────────────────────────────────────────────
FROM python:3.11-slim AS production

# Security: never run as root inside a container
RUN useradd --create-home --shell /bin/bash appuser

WORKDIR /app

# Copy only the installed packages from builder (no build tools in prod)
COPY --from=builder /root/.local /home/appuser/.local

# Copy application source
COPY --chown=appuser:appuser . .

# Switch to non-root user
USER appuser

# Expose application port
EXPOSE 5000

# Make local pip packages available on PATH
ENV PATH=/home/appuser/.local/bin:$PATH
ENV APP_ENV=production

# Health-check so Docker / ECS / Kubernetes know when the container is live
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:5000/health')" || exit 1

CMD ["python", "app.py"]
