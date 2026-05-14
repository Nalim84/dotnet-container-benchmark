# dotnet-container-benchmark

> Alpine vs Debian — real numbers, real decisions.

This project benchmarks two Docker base images running the same .NET 8 Web API
to answer a common architectural question:

**Does the choice of Linux distro inside a container actually matter?**

---

## What We Measure

| Metric | Why It Matters |
|--------|---------------|
| **Image size** | Pull time, storage cost, attack surface |
| **Startup time** | Critical for auto-scaling and rolling deployments |
| **Throughput (RPS)** | Requests/sec under 100 concurrent users |
| **Latency (p95)** | Tail latency — what your slowest users experience |

---

## Project Structure

```
/
├── src/
│   └── Api/
│       ├── Controllers/
│       │   ├── OrdersController.cs   # GET + POST orders
│       │   └── InfoController.cs     # distro detection
│       ├── Program.cs
│       └── Api.csproj
├── dockerfiles/
│   ├── Dockerfile.alpine             # Alpine runtime (~5MB)
│   ├── Dockerfile.debian             # Debian runtime (~120MB)
│   └── docker-compose.benchmark.yml
├── k6/
│   └── benchmark.js                  # load test (100 users, 120s)
├── scripts/
│   └── benchmark.sh                  # full benchmark runner
├── results/                           # generated reports
└── BenchmarkDocker.sln
```

---

## How to Run

**Prerequisites:** Docker Desktop + WSL2 (Ubuntu)

```bash
# From project root (WSL2 Ubuntu terminal)
chmod +x scripts/benchmark.sh
./scripts/benchmark.sh
```

The script:
1. Builds both images from scratch
2. Measures image sizes
3. Starts containers and measures startup time
4. Runs k6 load test against each (100 users, 120s)
5. Generates markdown report in `/results`
6. Prints summary table

---

## Load Test Profile

```
Ramp up  → 10 users  (15s)
Ramp up  → 50 users  (30s)
Sustain  → 100 users (60s)
Ramp down → 0 users  (15s)
```

Traffic: 70% GET · 30% POST

---

## Architectural Context

| Distro | Base Size | Best For |
|--------|-----------|----------|
| Alpine | ~5MB | Containers, microservices, CI/CD |
| Debian | ~120MB | Critical production, enterprise |

> The distro inside your container is not a preference — it's an architectural decision.

---

## Author

**Alex Nalim** — Senior Backend Software Engineer
[LinkedIn](https://www.linkedin.com/in/alexnalim) · [GitHub](https://github.com/Nalim84)

---

## Related Posts

- [5W2H — The Framework I Use Before Writing a Single Line of Code](https://www.linkedin.com/posts/alex-nalim_dotnet-csharp-backendengineering-share-7453153504317206529-pXOR/?rcm=ACoAAAcL7EABqGljRyS6dggI-2EjctbgMF3Gosk)
- [What Really Happens When You Type docker run](https://www.linkedin.com/posts/alex-nalim_docker-run-ugcPost-7457118825575006208-2Hk2?utm_source=share&utm_medium=member_desktop&rcm=ACoAAAcL7EABqGljRyS6dggI-2EjctbgMF3Gosk)
- [The Docker Lifecycle — From Build to Remove](https://www.linkedin.com/posts/alex-nalim_docker-lifecycle-ugcPost-7458622170316021760-Nya2?utm_source=share&utm_medium=member_desktop&rcm=ACoAAAcL7EABqGljRyS6dggI-2EjctbgMF3Gosk)
- [Why a Container Can Take Down Production](https://www.linkedin.com/posts/alex-nalim_container-limits-testpdf-activity-7460442667999526913-7EHx?utm_source=share&utm_medium=member_desktop&rcm=ACoAAAcL7EABqGljRyS6dggI-2EjctbgMF3Gosk)
- [Alpine vs Debian — Benchmark Results](#) ← this project
