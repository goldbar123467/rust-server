# Kyzlo

**Premium Rust Gaming Platform** - Server infrastructure, web platform, and item economy.

## Architecture

```
kyzlo/
├── rust-server/            # Pure Rust server logic
│   ├── infrastructure/     # Terraform/Hetzner deployment
│   ├── oxide/              # Oxide/uMod plugins
│   ├── scripts/            # Server management
│   └── server/             # Server configuration
│
├── kyzlo-platform/         # Website + payments + drops
│   ├── web/                # Next.js frontend
│   ├── api/                # Backend (Stripe, entitlements)
│   ├── workers/            # Delivery / event jobs
│   └── prisma/             # Database schema
│
├── shared/                 # Shared schemas & contracts
│   ├── item-definitions/   # Item catalog (skins, kits, etc.)
│   ├── entitlement-types/  # Purchase/grant types
│   └── api-contracts/      # API schemas
│
└── docs/                   # Platform documentation
    ├── ECONOMY.md          # Item economy design
    ├── EVENTS.md           # Event system design
    └── SECURITY.md         # Security architecture
```

## Why This Structure?

| Benefit | Description |
|---------|-------------|
| **Hard Boundaries** | Money (platform) and gameplay (server) are completely separated |
| **Agent Safety** | AI agents can't accidentally spawn items or bypass payments |
| **Scalability** | Each component can scale independently |
| **CI/CD Ready** | Clear deployment targets for each service |
| **Type Safety** | Shared contracts ensure consistency across services |

---

## Quick Start

### 1. Rust Server (Game Server)

```bash
cd rust-server
make quick-deploy
```

See [rust-server/README.md](rust-server/README.md) for full documentation.

### 2. Kyzlo Platform (Coming Soon)

```bash
cd kyzlo-platform
pnpm install
pnpm dev
```

### 3. Shared Contracts

```bash
cd shared
pnpm install
pnpm build
```

---

## Components

### rust-server/

Pure Rust dedicated server infrastructure:
- **Hetzner Cloud** deployment (CPX41: 8 vCPU, 16GB RAM, ~$25/month)
- **Terraform** or **hcloud CLI** provisioning
- **Oxide/uMod** plugin framework
- **Automated** install, update, backup, wipe scripts

### kyzlo-platform/

Web platform for the Rust server:
- **web/** - Next.js 14+ frontend (App Router)
- **api/** - Backend API (Stripe payments, entitlements)
- **workers/** - Background jobs (item delivery, events)
- **prisma/** - Database schema and migrations

### shared/

Shared type definitions and contracts:
- **item-definitions/** - Item catalog (skins, kits, VIP tiers)
- **entitlement-types/** - Purchase types, grant types
- **api-contracts/** - OpenAPI/Zod schemas

---

## Security Model

```
┌─────────────────────────────────────────────────────────────┐
│                      TRUST BOUNDARY                         │
├─────────────────────────┬───────────────────────────────────┤
│     kyzlo-platform      │          rust-server              │
│                         │                                   │
│  ┌─────────────────┐    │    ┌─────────────────┐           │
│  │  Stripe/Payment │    │    │  Game Server    │           │
│  │  Processing     │    │    │  (Oxide/uMod)   │           │
│  └────────┬────────┘    │    └────────▲────────┘           │
│           │             │             │                     │
│  ┌────────▼────────┐    │    ┌────────┴────────┐           │
│  │  Entitlement    │────┼───▶│  RCON Commands  │           │
│  │  Database       │    │    │  (Validated)    │           │
│  └─────────────────┘    │    └─────────────────┘           │
│                         │                                   │
│  • Handles money        │    • Handles gameplay             │
│  • Stores purchases     │    • Executes commands            │
│  • Validates grants     │    • No direct DB access          │
└─────────────────────────┴───────────────────────────────────┘
```

**Key Principles:**
1. Server NEVER touches payment data
2. Platform NEVER spawns items directly
3. All item grants go through validated RCON
4. Shared contracts define what's possible

---

## Development

### Prerequisites

- Node.js 20+
- pnpm 8+
- Terraform 1.0+ (for server deployment)
- Docker (optional, for local development)

### Setup

```bash
# Clone the repo
git clone git@github.com:goldbar123467/rust-server.git kyzlo
cd kyzlo

# Install dependencies
pnpm install

# Start development
pnpm dev
```

### Workspaces

This is a pnpm workspace monorepo:

```bash
# Run command in specific workspace
pnpm --filter rust-server <command>
pnpm --filter kyzlo-platform <command>
pnpm --filter shared <command>

# Run command in all workspaces
pnpm -r <command>
```

---

## Deployment

### Rust Server

```bash
cd rust-server
make quick-deploy  # Interactive deployment to Hetzner
```

### Platform (Coming Soon)

```bash
cd kyzlo-platform
pnpm build
pnpm deploy
```

---

## Documentation

- [Economy Design](docs/ECONOMY.md) - Item economy and pricing
- [Events System](docs/EVENTS.md) - Scheduled events and drops
- [Security Architecture](docs/SECURITY.md) - Trust boundaries and validation
- [Rust Server Setup](rust-server/README.md) - Server deployment guide

---

## License

MIT
