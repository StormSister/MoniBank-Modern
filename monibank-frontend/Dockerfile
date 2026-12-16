FROM node:22-alpine AS build
WORKDIR /build
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
ARG VITE_LEGACY_URL=https://monibank.stormsister.eu/
ENV VITE_LEGACY_URL=$VITE_LEGACY_URL
ENV VITE_API_BASE_URL=
RUN node --test tests/*.test.mjs && npm run build

FROM nginx:stable-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /build/dist /usr/share/nginx/html
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
    CMD wget --quiet --output-document=- http://127.0.0.1/health >/dev/null || exit 1
