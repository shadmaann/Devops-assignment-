# ==========================================
# STAGE 1: Compile React Application
# ==========================================
FROM node:18-alpine AS builder

WORKDIR /app

# Copy dependency manifests
COPY package*.json ./

# Install dependencies using clean install
RUN npm ci

# Copy frontend source code
COPY public ./public
COPY src ./src

# Set build argument for backend API URL if needed during build time
ARG REACT_APP_API_URL=""
ENV REACT_APP_API_URL=$REACT_APP_API_URL

# Build optimized production bundle
RUN npm run build

# ==========================================
# STAGE 2: Lightweight Nginx Production Image
# ==========================================
FROM nginx:1.25-alpine AS runner

LABEL maintainer="CloudOps Architect" \
      service="cloudops-frontend" \
      version="1.0.0" \
      description="Production React static bundle served by Nginx"

# Install curl for container HEALTHCHECK
RUN apk --no-cache add curl

# Remove default Nginx website configuration
RUN rm -rf /etc/nginx/conf.d/default.conf /usr/share/nginx/html/*

# Copy custom enterprise Nginx configuration
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copy compiled React static assets from builder stage
COPY --from=builder /app/build /usr/share/nginx/html

# Expose standard HTTP port
EXPOSE 80

# Health check to ensure Nginx is actively serving traffic
HEALTHCHECK --interval=15s --timeout=3s --start-period=5s --retries=3 \
  CMD curl -f http://localhost/nginx-health || exit 1

# Start Nginx in foreground
CMD ["nginx", "-g", "daemon off;"]
