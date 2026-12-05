# The Node game server (next/server): one bundled file on a distroless Node image.
# Build from this folder: docker build -t kf-server next/server
FROM node:22-alpine AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY tsconfig.json ./
COPY src ./src
RUN npm run build

FROM gcr.io/distroless/nodejs22-debian12
WORKDIR /srv
COPY --from=build /app/dist/server.cjs /srv/server.cjs
EXPOSE 8080
# idle_exit: stops after 10 minutes with nobody connected; Fly starts it on the next connection (a boot takes well under a second).
# --max-old-space-size keeps the heap small so a 256 MB machine is enough.
CMD ["--max-old-space-size=160", "/srv/server.cjs", "port=8080", "idle_exit=10"]
