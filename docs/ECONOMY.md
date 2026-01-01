# Economy Design

Item economy and pricing strategy for the Kyzlo Rust server.

## Philosophy

1. **Pay for Convenience, Not Power** - Items should save time, not create unfair advantages
2. **Transparent Pricing** - Clear value proposition for each tier
3. **No Pay-to-Win** - Combat items available to all through gameplay
4. **Sustainable Revenue** - Pricing that supports server costs + development

---

## Item Categories

### 1. Kits (One-Time Purchase)

| Kit | Price | Contents | Target Player |
|-----|-------|----------|---------------|
| Starter Kit | $4.99 | Basic tools, resources | New players |
| PVP Kit | $9.99 | Full combat loadout | PVP players |
| Builder Kit | $7.99 | Building resources | Base builders |
| Raider Kit | $14.99 | Raid supplies | Raiders |

**Design Principles:**
- Kits are one-time use per wipe
- Contents obtainable through normal gameplay
- Time savings, not exclusive items

### 2. VIP Tiers (Monthly Subscription)

| Tier | Price/Month | Key Benefits |
|------|-------------|--------------|
| Bronze | $4.99 | Queue skip, daily kit, 3 homes |
| Silver | $9.99 | + Reduced TP cooldown, backpack |
| Gold | $19.99 | + No TP cooldown, exclusive skins, gold chat |

**Design Principles:**
- Quality of life improvements
- No combat advantages
- Stackable with kits

### 3. Cosmetics (Permanent)

| Item | Price | Description |
|------|-------|-------------|
| Chat Color | $2.99 | Custom chat name color |
| Skin Pack | $4.99 | Exclusive weapon skins |
| Base Skin | $9.99 | Custom door/sign skins |

**Design Principles:**
- Purely cosmetic
- Permanent (survives wipes)
- No gameplay impact

---

## Pricing Strategy

### Cost Analysis

| Expense | Monthly |
|---------|---------|
| Server (CPX41) | $25 |
| Domain/SSL | $2 |
| Backups | $5 |
| Payment Processing (~3%) | Variable |
| **Total Fixed** | **~$32** |

### Break-Even Analysis

To cover costs with VIP subscriptions alone:
- 7 Bronze VIPs ($4.99 × 7 = $34.93)
- 4 Silver VIPs ($9.99 × 4 = $39.96)
- 2 Gold VIPs ($19.99 × 2 = $39.98)

### Revenue Targets

| Tier | Monthly Target | Annual |
|------|----------------|--------|
| Minimum (costs) | $50 | $600 |
| Sustainable | $200 | $2,400 |
| Growth | $500 | $6,000 |

---

## Anti-Abuse Measures

### Rate Limiting
- Max 1 kit redemption per item per wipe
- VIP benefits tied to Steam ID
- Cooldowns on teleports/commands

### Refund Policy
- Full refund within 24 hours if unused
- No refunds after item delivery
- Chargebacks result in ban

### Fraud Prevention
- Steam account age verification
- Payment method verification
- Suspicious activity monitoring

---

## Seasonal Events

### Wipe Day Sales
- 20% off all kits
- Double daily kit contents for VIPs

### Holiday Events
- Limited edition cosmetics
- Bonus currency with purchases

### Anniversary
- Exclusive items for long-term VIPs
- Loyalty discounts

---

## Future Considerations

### Battle Pass (Potential)
- Seasonal progression system
- Free and premium tracks
- Exclusive rewards

### Clan Features (Potential)
- Clan banks
- Shared teleports
- Clan cosmetics

### Marketplace (Not Planned)
- Player-to-player trading
- Requires significant anti-fraud measures
- High complexity, low priority
