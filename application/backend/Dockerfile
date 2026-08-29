# ==========================================
# STAGE 1: Dependency Installation & Build
# ==========================================
FROM node:18-alpine AS dependencies

WORKDIR /app

# Copy package manifests first for optimal Docker layer caching
COPY package*.json ./

# Install ALL dependencies (including devDependencies for testing/build)
RUN npm ci

# ==========================================
# STAGE 2: Production Dependencies Pruning
# ==========================================
FROM node:18-alpine AS builder

WORKDIR /app

COPY package*.json ./
COPY --from=dependencies /app/node_modules ./node_modules
COPY src ./src

# Prune devDependencies to keep final image minimal
RUN npm prune --production

# ==========================================
# STAGE 3: Minimal Production Runtime
# ==========================================
FROM node:18-alpine AS runner

# Metadata labels
LABEL maintainer="CloudOps Architect" \
      service="cloudops-backend" \
      version="1.0.0" \
      description="Production hardened Node.js microservice"

# Install curl for container HEALTHCHECK
RUN apk --no-cache add curl

# Create dedicated non-root user & group (Principle of Least Privilege)
RUN addgroup -g 10001 -S appgroup && \
    adduser -u 10001 -S appuser -G appgroup

WORKDIR /app

# Set production environment variables
ENV NODE_ENV=production \
    PORT=5000 \
    HOST=0.0.0.0

# Copy production artifacts from builder stage with correct ownership
COPY --from=builder --chown=appuser:appgroup /app/node_modules ./node_modules
COPY --from=builder --chown=appuser:appgroup /app/src ./src
COPY --from=builder --chown=appuser:appgroup /app/package.json ./package.json

# Switch to non-root user (Prevents container breakout vulnerabilities)
USER appuser:appgroup

# Expose backend service port
EXPOSE 5000

# Container-level Healthcheck for Docker engine & Compose
HEALTHCHECK --interval=15s --timeout=5s --start-period=10s --retries=3 \
  CMD curl -f http://localhost:5000/health || exit 1

# Node entrypoint
CMD ["node", "src/server.js"]
