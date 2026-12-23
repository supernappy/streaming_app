# Build stage
FROM node:18-alpine AS builder

WORKDIR /app

# Copy package files
COPY package*.json ./

# Install dependencies
RUN npm ci --only=production

# Copy source code
COPY . .

# Production stage
FROM node:18-alpine AS production

# Install FFmpeg
RUN apk add --no-cache ffmpeg

# Create app user
RUN addgroup -g 1001 -S nodejs
RUN adduser -S nextjs -u 1001

# Set working directory
WORKDIR /app

# Copy built application
COPY --from=builder --chown=nextjs:nodejs /app ./

# Switch to non-root user
USER nextjs

# Expose port
EXPOSE 3001

# Start the application — production start: the API server workspace
# directly (node src/index.js). The repo root "npm start" resolves to
# start:dev (a dev orchestrator that also launches the React client);
# it is not a production start path. See MIGRATION-LOG.md.
CMD ["node", "server/src/index.js"]
