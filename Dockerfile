# PHASE 2: multi-stage build.

# ---- Stage 1: builder (has the Go toolchain, thrown away afterwards) ----
FROM golang:1.23-alpine AS builder
WORKDIR /src

COPY go.mod ./
RUN go mod download

COPY . .
# CGO_ENABLED=0 -> fully static binary, so it runs on a tiny base image
# -s -w         -> strip debug info, smaller binary
RUN CGO_ENABLED=0 go build -ldflags="-s -w" -o /out/server .

# ---- Stage 2: runtime (only the binary, no compiler) ----
FROM alpine:3.20
ENV APP_VERSION=phase2

# Don't run as root inside the container
RUN adduser -D -u 10001 app
USER app

COPY --from=builder /out/server /server

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=3s \
  CMD wget -qO- http://localhost:8000/health || exit 1

CMD ["/server"]
