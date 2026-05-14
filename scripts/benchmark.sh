#!/bin/bash
# ============================================================
# benchmark.sh — Alpine vs Debian full benchmark runner
#
# Usage (from project root):
#   chmod +x scripts/benchmark.sh
#   ./scripts/benchmark.sh
# ============================================================

set -e

RESULTS_DIR="./results"
COMPOSE_FILE="./dockerfiles/docker-compose.benchmark.yml"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
REPORT_FILE="${RESULTS_DIR}/report_${TIMESTAMP}.md"

GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

mkdir -p "$RESULTS_DIR"

echo -e "${BLUE}"
echo "╔══════════════════════════════════════════════════╗"
echo "║   Docker Benchmark — Alpine vs Debian            ║"
echo "║   .NET 8 Web API · k6 Load Test                 ║"
echo "╚══════════════════════════════════════════════════╝"
echo -e "${NC}"

# ── STEP 1: Build ─────────────────────────────────────────
echo -e "${YELLOW}[1/5] Building images...${NC}"
docker compose -f "$COMPOSE_FILE" build --no-cache
echo -e "${GREEN}✓ Images built${NC}\n"

# ── STEP 2: Image sizes ───────────────────────────────────
echo -e "${YELLOW}[2/5] Measuring image sizes...${NC}"

ALPINE_SIZE=$(docker image inspect benchmark-api:alpine \
  --format='{{.Size}}' 2>/dev/null | \
  awk '{printf "%.1f MB", $1/1024/1024}')

DEBIAN_SIZE=$(docker image inspect benchmark-api:debian \
  --format='{{.Size}}' 2>/dev/null | \
  awk '{printf "%.1f MB", $1/1024/1024}')

echo "  Alpine: $ALPINE_SIZE"
echo "  Debian: $DEBIAN_SIZE"
echo -e "${GREEN}✓ Image sizes captured${NC}\n"

# ── STEP 3: Startup time ──────────────────────────────────
echo -e "${YELLOW}[3/5] Measuring startup time...${NC}"

docker compose -f "$COMPOSE_FILE" up -d api-alpine api-debian

ALPINE_START=$(date +%s%N)
echo "  Waiting for Alpine..."
until curl -sf http://localhost:8081/health > /dev/null 2>&1; do sleep 0.1; done
ALPINE_END=$(date +%s%N)
ALPINE_STARTUP=$(( (ALPINE_END - ALPINE_START) / 1000000 ))

DEBIAN_START=$(date +%s%N)
echo "  Waiting for Debian..."
until curl -sf http://localhost:8082/health > /dev/null 2>&1; do sleep 0.1; done
DEBIAN_END=$(date +%s%N)
DEBIAN_STARTUP=$(( (DEBIAN_END - DEBIAN_START) / 1000000 ))

echo "  Alpine startup: ${ALPINE_STARTUP}ms"
echo "  Debian startup: ${DEBIAN_STARTUP}ms"
echo -e "${GREEN}✓ Startup times captured${NC}\n"

# ── STEP 4: k6 load tests ─────────────────────────────────
echo -e "${YELLOW}[4/5] Running k6 load tests...${NC}"

K6_SCRIPTS=$(pwd)/k6
K6_RESULTS=$(pwd)/results

echo -e "\n  → Testing Alpine..."
docker run --rm \
  --add-host=host.docker.internal:host-gateway \
  -v "${K6_SCRIPTS}:/scripts" \
  -v "${K6_RESULTS}:/results" \
  -e TARGET=alpine \
  grafana/k6:latest run /scripts/benchmark.js \
  2>&1 | tee "${RESULTS_DIR}/alpine-k6.log"

echo -e "\n  → Testing Debian..."
docker run --rm \
  --add-host=host.docker.internal:host-gateway \
  -v "${K6_SCRIPTS}:/scripts" \
  -v "${K6_RESULTS}:/results" \
  -e TARGET=debian \
  grafana/k6:latest run /scripts/benchmark.js \
  2>&1 | tee "${RESULTS_DIR}/debian-k6.log"

echo -e "${GREEN}✓ Load tests complete${NC}\n"

# ── STEP 5: Report ────────────────────────────────────────
echo -e "${YELLOW}[5/5] Generating report...${NC}"

ALPINE_RPS=$(grep "http_reqs" "${RESULTS_DIR}/alpine-k6.log" | grep -oP '\d+\.\d+/s' | head -1)
DEBIAN_RPS=$(grep "http_reqs" "${RESULTS_DIR}/debian-k6.log" | grep -oP '\d+\.\d+/s' | head -1)
ALPINE_P95=$(grep "p(95)" "${RESULTS_DIR}/alpine-k6.log" | grep -oP '\d+\.\d+ms' | head -1)
DEBIAN_P95=$(grep "p(95)" "${RESULTS_DIR}/debian-k6.log" | grep -oP '\d+\.\d+ms' | head -1)

cat > "$REPORT_FILE" << REPORT
# Benchmark Report — Alpine vs Debian
**Date:** $(date)
**App:** Orders API (.NET 8)
**Tool:** k6 — 100 concurrent users, 120s

## Results

| Metric | Alpine | Debian |
|--------|--------|--------|
| Image Size | $ALPINE_SIZE | $DEBIAN_SIZE |
| Startup | ${ALPINE_STARTUP}ms | ${DEBIAN_STARTUP}ms |
| Throughput | $ALPINE_RPS | $DEBIAN_RPS |
| Latency P95 | $ALPINE_P95 | $DEBIAN_P95 |

## Conclusion
> Choosing the right base image is an architectural decision, not a preference.
REPORT

echo -e "${GREEN}✓ Report: $REPORT_FILE${NC}\n"

# ── Cleanup ───────────────────────────────────────────────
docker compose -f "$COMPOSE_FILE" down

# ── Summary ───────────────────────────────────────────────
echo -e "${BLUE}"
echo "╔══════════════════════════════════════════════════╗"
echo "║                  SUMMARY                        ║"
echo "╠══════════════════════════════════════════════════╣"
printf "║  %-20s %-12s %-12s  ║\n" "Metric" "Alpine" "Debian"
echo "╠══════════════════════════════════════════════════╣"
printf "║  %-20s %-12s %-12s  ║\n" "Image Size" "$ALPINE_SIZE" "$DEBIAN_SIZE"
printf "║  %-20s %-12s %-12s  ║\n" "Startup" "${ALPINE_STARTUP}ms" "${DEBIAN_STARTUP}ms"
printf "║  %-20s %-12s %-12s  ║\n" "Throughput" "$ALPINE_RPS" "$DEBIAN_RPS"
printf "║  %-20s %-12s %-12s  ║\n" "Latency P95" "$ALPINE_P95" "$DEBIAN_P95"
echo "╚══════════════════════════════════════════════════╝"
echo -e "${NC}"
echo "Full report: $REPORT_FILE"
