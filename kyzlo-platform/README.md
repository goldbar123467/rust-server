# Kyzlo Platform

Web platform for the Kyzlo Rust server - payments, entitlements, and item delivery.

## Structure

```
kyzlo-platform/
├── web/                # Next.js frontend
│   ├── app/            # App Router pages
│   ├── components/     # React components
│   └── lib/            # Utilities
│
├── api/                # Backend API
│   ├── routes/         # API endpoints
│   ├── services/       # Business logic
│   └── lib/            # Shared utilities
│
├── workers/            # Background jobs
│   ├── delivery/       # Item delivery worker
│   └── events/         # Event scheduler
│
└── prisma/             # Database
    ├── schema.prisma   # Schema definition
    └── migrations/     # Migration history
```

## Tech Stack

- **Frontend**: Next.js 14+, React, Tailwind CSS, shadcn/ui
- **Backend**: Next.js API Routes or separate Express/Hono
- **Database**: PostgreSQL with Prisma ORM
- **Payments**: Stripe
- **Queue**: BullMQ / Redis (for workers)
- **Auth**: NextAuth.js with Steam OAuth

## Getting Started

```bash
# Install dependencies
pnpm install

# Setup database
pnpm db:push

# Start development
pnpm dev
```

## Environment Variables

```bash
# Database
DATABASE_URL="postgresql://..."

# Stripe
STRIPE_SECRET_KEY="sk_..."
STRIPE_WEBHOOK_SECRET="whsec_..."

# Steam Auth
STEAM_API_KEY="..."

# Rust Server RCON
RCON_HOST="..."
RCON_PORT="28016"
RCON_PASSWORD="..."
```

## API Endpoints

### Payments
- `POST /api/checkout` - Create Stripe checkout session
- `POST /api/webhooks/stripe` - Handle Stripe webhooks

### Entitlements
- `GET /api/entitlements` - List user entitlements
- `POST /api/entitlements/redeem` - Redeem an entitlement

### Items
- `GET /api/items` - List available items
- `GET /api/items/:id` - Get item details

## Security

- All payment processing happens server-side
- Item delivery goes through validated RCON commands
- Steam ID verification for all purchases
- Rate limiting on all endpoints
