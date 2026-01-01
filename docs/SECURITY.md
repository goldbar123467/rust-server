# Security Architecture

Trust boundaries, validation, and security measures for the Kyzlo platform.

## Trust Model

```
┌─────────────────────────────────────────────────────────────────────────┐
│                           INTERNET                                       │
│                              │                                           │
│         ┌────────────────────┼────────────────────┐                     │
│         │                    │                    │                     │
│         ▼                    ▼                    ▼                     │
│   ┌──────────┐        ┌──────────┐        ┌──────────┐                 │
│   │  Player  │        │  Admin   │        │ Attacker │                 │
│   │ (Steam)  │        │ (Auth'd) │        │          │                 │
│   └────┬─────┘        └────┬─────┘        └────┬─────┘                 │
│        │                   │                   │                        │
├────────┼───────────────────┼───────────────────┼────────────────────────┤
│        │    TRUST BOUNDARY │                   │                        │
│        ▼                   ▼                   ▼                        │
│   ┌─────────────────────────────────────────────────┐                  │
│   │              kyzlo-platform                      │                  │
│   │  ┌─────────────────────────────────────────┐    │                  │
│   │  │           Input Validation               │    │                  │
│   │  │  • Steam ID format                       │    │                  │
│   │  │  • Payment verification                  │    │                  │
│   │  │  • Rate limiting                         │    │                  │
│   │  └─────────────────────────────────────────┘    │                  │
│   │                      │                           │                  │
│   │                      ▼                           │                  │
│   │  ┌─────────────────────────────────────────┐    │                  │
│   │  │         Business Logic                   │    │                  │
│   │  │  • Entitlement creation                  │    │                  │
│   │  │  • Command generation                    │    │                  │
│   │  │  • Audit logging                         │    │                  │
│   │  └─────────────────────────────────────────┘    │                  │
│   └─────────────────────────────────────────────────┘                  │
│                          │                                              │
├──────────────────────────┼──────────────────────────────────────────────┤
│                          │    TRUST BOUNDARY                            │
│                          ▼                                              │
│   ┌─────────────────────────────────────────────────┐                  │
│   │              rust-server                         │                  │
│   │  ┌─────────────────────────────────────────┐    │                  │
│   │  │         RCON Validation                  │    │                  │
│   │  │  • Command whitelist                     │    │                  │
│   │  │  • Parameter sanitization                │    │                  │
│   │  │  • Rate limiting                         │    │                  │
│   │  └─────────────────────────────────────────┘    │                  │
│   │                      │                           │                  │
│   │                      ▼                           │                  │
│   │  ┌─────────────────────────────────────────┐    │                  │
│   │  │         Game Server                      │    │                  │
│   │  │  • Oxide/uMod                            │    │                  │
│   │  │  • Player data                           │    │                  │
│   │  └─────────────────────────────────────────┘    │                  │
│   └─────────────────────────────────────────────────┘                  │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## Security Principles

### 1. Separation of Concerns

| Component | Handles | Never Handles |
|-----------|---------|---------------|
| kyzlo-platform | Payments, entitlements | Direct item spawning |
| rust-server | Gameplay, commands | Payment data |
| shared | Type definitions | Business logic |

### 2. Defense in Depth

Multiple layers of validation:

1. **Frontend**: Input sanitization, CSRF protection
2. **API**: Authentication, authorization, rate limiting
3. **Database**: Constraints, audit logging
4. **RCON**: Command whitelist, parameter validation
5. **Game Server**: Oxide permission system

### 3. Least Privilege

- Platform has minimal RCON permissions
- Workers run with limited database access
- Admins have role-based access control

---

## Authentication & Authorization

### Steam Authentication

```typescript
// Steam OpenID flow
1. User clicks "Login with Steam"
2. Redirect to Steam OpenID
3. Steam redirects back with signed assertion
4. Verify signature with Steam
5. Extract Steam ID
6. Create/update user session
```

### Session Management

- JWT tokens with short expiry (1 hour)
- Refresh tokens with longer expiry (7 days)
- Secure, HttpOnly cookies
- CSRF tokens for mutations

### Role-Based Access

| Role | Permissions |
|------|-------------|
| Player | View items, purchase, redeem |
| VIP | + VIP features |
| Moderator | + View logs, manage users |
| Admin | + Full access |

---

## Payment Security

### Stripe Integration

```typescript
// Payment flow
1. Create Stripe Checkout Session (server-side)
2. Redirect to Stripe-hosted checkout
3. Stripe processes payment
4. Webhook notifies our server
5. Verify webhook signature
6. Create entitlement
7. Queue delivery
```

### Webhook Verification

```typescript
async function handleStripeWebhook(req: Request) {
  const sig = req.headers['stripe-signature'];
  const event = stripe.webhooks.constructEvent(
    req.body,
    sig,
    process.env.STRIPE_WEBHOOK_SECRET
  );
  
  // Process verified event
  switch (event.type) {
    case 'checkout.session.completed':
      await handleCheckoutComplete(event.data.object);
      break;
  }
}
```

### Fraud Prevention

- Verify Steam account age (> 30 days)
- Limit purchases per Steam ID per day
- Flag suspicious patterns
- Manual review for high-value purchases

---

## RCON Security

### Command Whitelist

Only these commands are allowed:

```typescript
const ALLOWED_COMMANDS = [
  'inventory.giveto',      // Give items
  'oxide.usergroup',       // Manage groups
  'oxide.grant',           // Grant permissions
  'oxide.revoke',          // Revoke permissions
  'say',                   // Server messages
  'kick',                  // Kick players (admin only)
];
```

### Parameter Sanitization

```typescript
function sanitizeRconCommand(command: string): string {
  // Remove dangerous characters
  const sanitized = command
    .replace(/[;&|`$]/g, '')  // Shell metacharacters
    .replace(/\n/g, ' ')       // Newlines
    .trim();
  
  // Validate against whitelist
  const [cmd] = sanitized.split(' ');
  if (!ALLOWED_COMMANDS.includes(cmd)) {
    throw new Error(`Command not allowed: ${cmd}`);
  }
  
  return sanitized;
}
```

### Rate Limiting

- Max 10 RCON commands per second
- Max 100 commands per minute per user
- Exponential backoff on failures

---

## Data Protection

### Sensitive Data

| Data | Storage | Encryption |
|------|---------|------------|
| Steam IDs | Database | None (public) |
| Email | Database | At rest |
| Payment tokens | Stripe only | N/A |
| RCON password | Environment | In transit |
| Session tokens | Redis | In transit |

### Audit Logging

All sensitive operations are logged:

```typescript
interface AuditLog {
  timestamp: Date;
  action: string;
  userId: string;
  targetId?: string;
  details: Record<string, unknown>;
  ip: string;
  userAgent: string;
}
```

### Data Retention

- Audit logs: 90 days
- Purchase history: Indefinite
- Session data: 7 days
- Failed login attempts: 30 days

---

## Infrastructure Security

### Network

- Firewall restricts SSH/RCON to admin IPs
- HTTPS everywhere (TLS 1.3)
- DDoS protection via Cloudflare

### Server Hardening

- Non-root user for game server
- Automatic security updates
- Fail2ban for SSH
- Regular backups

### Secrets Management

- Environment variables for secrets
- Never commit secrets to git
- Rotate credentials regularly

---

## Incident Response

### Detection

- Monitor for unusual RCON activity
- Alert on payment anomalies
- Track failed authentication attempts

### Response Plan

1. **Identify**: Determine scope of incident
2. **Contain**: Disable affected systems
3. **Eradicate**: Remove threat
4. **Recover**: Restore from backups
5. **Learn**: Post-mortem and improvements

### Contact

- Security issues: security@kyzlo.gg
- Abuse reports: abuse@kyzlo.gg

---

## Compliance

### GDPR Considerations

- Data export on request
- Right to deletion
- Privacy policy
- Cookie consent

### PCI DSS

- No card data stored (Stripe handles)
- Secure transmission
- Access controls
- Audit logging
