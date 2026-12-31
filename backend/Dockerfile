FROM golang:1.27.5-alpine AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY cmd ./cmd
COPY internal ./internal
COPY migrations ./migrations
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/ ./cmd/api ./cmd/seed

FROM alpine:3.22
RUN adduser -D -u 10001 app
COPY --from=build /out/api /out/seed /usr/local/bin/
USER app
ENV HTTP_ADDR=:8000
EXPOSE 8000
HEALTHCHECK --interval=15s --timeout=5s --start-period=20s --retries=5 \
    CMD wget -qO /dev/null http://127.0.0.1:8000/health || exit 1
CMD ["api"]
