FROM node:22-alpine AS base
RUN apk add --no-cache libc6-compat git && \
    corepack enable && \
    corepack prepare pnpm@10.28.0 --activate
WORKDIR /app

FROM base AS source
RUN git clone --depth 1 --single-branch https://github.com/THU-MAIC/OpenMAIC.git /src

FROM base AS deps
RUN apk add --no-cache python3 build-base g++ cairo-dev pango-dev jpeg-dev giflib-dev librsvg-dev
COPY --from=source /src/package.json /src/pnpm-lock.yaml /src/pnpm-workspace.yaml ./
COPY --from=source /src/packages/ ./packages/
COPY --from=source /src/scripts/ ./scripts/
RUN pnpm install --frozen-lockfile --ignore-scripts

FROM base AS builder
ENV NEXT_PUBLIC_ENABLE_PPTX_IMPORT="true"
COPY --from=source /src/ ./
COPY --from=deps /app/node_modules ./node_modules
COPY --from=deps /app/packages ./packages
RUN NODE_OPTIONS=--max-old-space-size=2048 pnpm run build:packages
RUN NODE_OPTIONS=--max-old-space-size=5120 pnpm build

FROM node:22-alpine AS bundle
WORKDIR /bundle
COPY --from=builder /app/public ./public
COPY --from=builder /app/.next/standalone ./
COPY --from=builder /app/.next/static ./.next/static
