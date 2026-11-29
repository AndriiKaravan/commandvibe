FROM node:22-slim AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
# Fails the build early when the lockfile lacks the linux-x64 sharp binary.
RUN node -e "require('sharp')"
COPY tsconfig.json tsconfig.build.json ./
COPY src ./src
RUN npx tsc -p tsconfig.build.json && npm prune --omit=dev

FROM node:22-slim
WORKDIR /app
ENV NODE_ENV=production
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/dist ./dist
COPY package.json ./
# The collage's watermark and the final video's captions are SVG text; the slim image has no fonts.
# ffmpeg joins the final video's slides.
RUN apt-get update && apt-get install -y --no-install-recommends fontconfig fonts-dejavu-core ffmpeg \
  && rm -rf /var/lib/apt/lists/*
USER node
CMD ["node", "dist/main.js"]
