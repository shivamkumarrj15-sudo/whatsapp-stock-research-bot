FROM node:22-bookworm-slim

# Install Python, curl, dumb-init, and minimal runtime deps
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    dumb-init \
    python3 \
    python3-pip \
    python3-venv \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Use lightweight native Baileys WhatsApp engine (~60MB RAM vs 500MB+ for Chromium)
# so Render's 512MB Free Tier never crashes with 502 Out-Of-Memory.
ENV NODE_ENV=production \
    NODE_OPTIONS="--max-old-space-size=320" \
    ENGINE_TYPE=baileys \
    AUTO_START_SESSIONS=true \
    REDIS_ENABLED=false \
    QUEUE_ENABLED=false \
    CACHE_ENABLED=false \
    RATE_LIMIT_SHORT_LIMIT=1000 \
    RATE_LIMIT_MEDIUM_LIMIT=100000 \
    RATE_LIMIT_LONG_LIMIT=1000000 \
    API_MASTER_KEY=owa_k1_51a2d39a164c4046f38e56e5bb62b535a01bb822c7676bfce6957dbc0b1bf97b

WORKDIR /app

# Setup Python virtual environment & lightweight requirements
RUN python3 -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy all application code (including pre-built OpenWA dist)
COPY . .

# Install OpenWA production dependencies cleanly with --ignore-scripts
WORKDIR /app/OpenWA
RUN npm ci --omit=dev --ignore-scripts && npm cache clean --force

WORKDIR /app
RUN chmod +x start.sh

EXPOSE 2785 10000

ENTRYPOINT ["dumb-init", "--"]
CMD ["./start.sh"]
