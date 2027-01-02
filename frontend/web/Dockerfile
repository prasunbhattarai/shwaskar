FROM node:24-alpine AS build
WORKDIR /src
COPY package.json package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY . .
RUN npm run build

FROM nginx:1.29-alpine
COPY nginx.example.conf /etc/nginx/conf.d/default.conf
RUN sed -i 's#http://127.0.0.1:8000#http://api:8000#g' /etc/nginx/conf.d/default.conf \
    && grep -q 'http://api:8000' /etc/nginx/conf.d/default.conf
COPY --from=build /src/dist /usr/share/nginx/html
EXPOSE 80
HEALTHCHECK --interval=15s --timeout=5s --retries=5 \
    CMD wget -qO /dev/null http://127.0.0.1/ || exit 1
