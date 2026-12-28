FROM node:26-alpine AS base

ENV PNPM_HOME="/pnpm"
ENV PATH="$PNPM_HOME/bin:$PATH"

WORKDIR /app

COPY pnpm-lock.yaml package.json pnpm-workspace.yaml ./

# pnpm の版は package.json の packageManager だけで管理する
# hadolint ignore=DL3016
RUN npm install -g "$(node -p "require('./package.json').packageManager.split('+')[0]")"

FROM base AS prod-deps

RUN --mount=type=cache,id=pnpm,target=/pnpm/store pnpm fetch --prod && \
  pnpm install --prod --frozen-lockfile --offline

FROM base AS builder

RUN --mount=type=cache,id=pnpm,target=/pnpm/store pnpm fetch

COPY tsconfig.json tsconfig.build.json ./
COPY src src

RUN --mount=type=cache,id=pnpm,target=/pnpm/store pnpm install --frozen-lockfile --offline && \
  pnpm run build

FROM node:26-alpine AS runner

# hadolint ignore=DL3018
RUN apk update && \
  apk upgrade && \
  apk add --update --no-cache tzdata && \
  cp /usr/share/zoneinfo/Asia/Tokyo /etc/localtime && \
  echo "Asia/Tokyo" > /etc/timezone && \
  apk del tzdata

WORKDIR /app

COPY package.json ./
COPY --from=prod-deps /app/node_modules ./node_modules
COPY --from=builder /app/dist ./dist
# view.ts は __dirname/../public を読むため、dist/public に置く
COPY src/public ./dist/public

ENV NODE_ENV=production
ENV CONFIG_PATH=/data/config.json
ENV CHECKED_PATH=/data/checked.json
ENV DELIVERY_PATH=/data/delivery.json
ENV PHONES_PATH=/data/phones.tsv
ENV WEB_PUSH_KEY_FILE=/data/web-push-key.json
ENV WEB_PUSH_SUBSCRIPTIONS_PATH=/data/web-push-subscriptions.json
ENV WEB_PUSH_EMAIL=no-reply@example.com
ENV LOG_DIR=/data/logs/
ENV API_PORT=80

COPY entrypoint.sh .
RUN chmod +x entrypoint.sh

VOLUME [ "/data" ]

ENTRYPOINT [ "/app/entrypoint.sh" ]
