ARG PARENT_VERSION=3.2.8-node24.22.3
ARG PORT=3023
ARG PORT_DEBUG=9291

# Development
FROM defradigital/node-development:${PARENT_VERSION}@sha256:d518571a3cbb23cb5cd74400845bd4a8b830ca68cbaaf35979f11ed749f23bf7 AS development
ARG PARENT_VERSION
LABEL uk.gov.defra.ffc.parent-image=defradigital/node-development:${PARENT_VERSION}
ARG PORT
ARG PORT_DEBUG
ENV PORT=${PORT}
EXPOSE ${PORT} ${PORT_DEBUG}

COPY --chown=node:node package*.json ./
RUN npm ci
COPY --chown=node:node . .
CMD [ "npm", "run", "start:watch" ]

# Production
FROM defradigital/node:${PARENT_VERSION}@sha256:da4a6eccf378283905e57605b95c4b8d4dce82e199b0393a16af58957d0d6222 AS production
ARG PARENT_VERSION
LABEL uk.gov.defra.ffc.parent-image=defradigital/node:${PARENT_VERSION}

ARG PORT
ENV PORT=${PORT}
ENV NODE_ENV=production
EXPOSE ${PORT}

USER root
WORKDIR /app
COPY --from=development /home/node/package*.json ./
COPY --from=development /home/node/app ./app

RUN npm ci --omit=dev --ignore-scripts \
    && chown -R root:root /app \
    && find /app -type d -exec chmod 755 {} + \
    && find /app -type f -exec chmod 644 {} + \
    && rm -rf /usr/local/lib/node_modules/npm /root/.npm /home/node/.npm \
    && rm -f /usr/local/bin/npm /usr/local/bin/npx

USER node
CMD [ "node", "app/index.js" ]