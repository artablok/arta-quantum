BINDIR ?= $(CURDIR)/bin
ARTAD    = $(BINDIR)/artad

.PHONY: build test fmt vet lint devnet-up devnet-smoke devnet-down clean

build:
	@mkdir -p $(BINDIR)
	go build -o $(ARTAD) ./cmd/artad

fmt:
	gofmt -l .

vet:
	go vet ./...

lint: fmt vet

test:
	go test ./...

# Disposable 3-validator devnet with synthetic keys (devnet/.artifacts is gitignored)
devnet-up: build
	./devnet/up.sh

devnet-smoke:
	./devnet/smoke.sh

devnet-down:
	./devnet/down.sh

clean:
	rm -rf $(BINDIR) devnet/.artifacts
