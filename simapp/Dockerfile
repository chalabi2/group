# Reproducible image for the groupd reference chain.
#
# Built against the repo root as the docker context so the parent go.mod
# (github.com/chalabi2/group) and the simapp go.mod can both be resolved
# by the in-tree `replace` directive.

FROM golang:1.22-alpine AS build
RUN apk add --no-cache ca-certificates build-base git linux-headers

WORKDIR /workspace

# Cache Go modules for the root module.
COPY go.mod go.sum ./
RUN go mod download

# Copy the full tree (simapp needs the replace ../).
COPY . .

RUN cd simapp && \
    CGO_ENABLED=0 GOOS=linux go build -ldflags='-s -w -extldflags "-static"' \
      -o /out/groupd ./cmd/groupd

FROM alpine:3.20
RUN apk add --no-cache bash curl jq ca-certificates

COPY --from=build /out/groupd /usr/local/bin/groupd

# Non-root user for the running chain.
RUN adduser -D -u 1000 groupd && mkdir -p /home/groupd/.groupd && chown -R groupd:groupd /home/groupd
USER groupd
WORKDIR /home/groupd

ENV PATH=/usr/local/bin:$PATH
EXPOSE 26656 26657 1317 9090

ENTRYPOINT ["groupd"]
CMD ["start"]
