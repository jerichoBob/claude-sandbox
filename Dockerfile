FROM node:20-slim

# Install Claude Code
RUN npm install -g @anthropic-ai/claude-code

# Create non-root user for security
RUN useradd -m -s /bin/bash analyst
USER analyst
WORKDIR /project

ENTRYPOINT ["claude"]
