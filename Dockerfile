ARG PARENT_VERSION=3.0.8-node24.15.0
ARG PORT=3023

FROM defradigital/node:${PARENT_VERSION} AS production
ARG PARENT_VERSION
LABEL uk.gov.defra.ffc.parent-image=defradigital/node:${PARENT_VERSION}

ARG PORT
ENV PORT=${PORT}
EXPOSE ${PORT}

COPY --chown=node:node package*.json ./
RUN npm ci --omit=dev
COPY --chown=node:node app/ ./app/
CMD [ "node", "app" ]
