FROM node:22-alpine AS build

# Install packages
USER root
RUN apk add --no-cache git

# Create the directory
RUN mkdir -p /tmp && chown -R node:node /tmp
WORKDIR /tmp
USER node

# Define a specific "known-working" version from GitHub
ARG GIT_URL=https://github.com/TicketsBot-cloud/dashboard
ARG GIT_BRANCH=master
ARG COMMIT_HASH=6cecee98a192c284f05cb708359b518117bfa8d2

# Clone the repository to /tmp
RUN git clone -b $GIT_BRANCH $GIT_URL.git /tmp

# Switch to "known-working" commit
RUN git reset --hard $COMMIT_HASH

# Switch directories to the frontend
WORKDIR /tmp/frontend

# Install node_modules (including development/build)
RUN npm ci

# Build the React/Vite frontend (Vite reads VITE_* variables at build time)
ARG VITE_BASE_URL
ARG VITE_API_URL
ARG VITE_WS_URL
ARG VITE_BOT_ID
ARG VITE_DISCORD_AUTHORIZE_URL=https://discord.com/oauth2/authorize
ARG VITE_INVITE_PERMISSIONS=395942816984
ARG VITE_DOCS_URL=https://docs.tickets.bot
ARG VITE_PATREON_URL=https://www.patreon.com/ticketsbot-cloud
ARG VITE_WEBSITE_URL=https://tickets.bot
ARG VITE_KB_DOMAIN=
ARG VITE_POWERED_BY=github.com/ticketsbot-cloud
ARG VITE_ICON_URL=https://tickets.bot/assets/img/logo.png
ARG VITE_SENTRY_DSN=

RUN npm run build


# Production container
FROM node:22-alpine AS prod

RUN npm install -g sirv-cli && mkdir -p /app && chown -R node:node /app
WORKDIR /app
USER node

COPY --from=build --chown=node:node /tmp/frontend/dist /app/dist

ENV NODE_ENV=production
CMD ["sirv", "dist", "-s", "--no-clear", "--host", "0.0.0.0", "--port", "5000"]
