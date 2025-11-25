FROM node:22-bookworm-slim

# Install Graphviz for diagram layouts
RUN apt-get update && \
    apt-get install -y --no-install-recommends graphviz && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Create non-root user with home directory first
RUN addgroup --system svcgroup && \
    adduser --system --home /home/svcuser --ingroup svcgroup svcuser

# Install LikeC4
ENV NODE_ENV=production
ARG LIKEC4_VER=1.42.0
RUN npm install -g likec4@${LIKEC4_VER} && \
    rm -rf /root/.npm && \
    chown -R svcuser:svcgroup /usr/local/lib/node_modules/likec4

# Set working directory
WORKDIR /workspace

# Copy LikeC4 source files from data directory
COPY data/ ./

# Change ownership to non-root user
RUN chown -R svcuser:svcgroup /workspace

# Switch to non-root user
USER svcuser

# Default command: build the diagrams to /workspace/dist
CMD ["likec4", "build", "-o", "dist", "."]

# Expose default ports for preview/serve mode
EXPOSE 5173 24678
