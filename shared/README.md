# Shared Contracts

Type-safe contracts shared between `rust-server` and `kyzlo-platform`.

## Structure

```
shared/
├── item-definitions/     # Item catalog definitions
│   ├── kits.ts           # Kit definitions
│   ├── vip-tiers.ts      # VIP tier definitions
│   └── index.ts          # Exports
│
├── entitlement-types/    # Entitlement type definitions
│   ├── grants.ts         # Grant type definitions
│   └── index.ts          # Exports
│
└── api-contracts/        # API schema definitions
    ├── items.ts          # Item API schemas
    ├── purchases.ts      # Purchase API schemas
    └── index.ts          # Exports
```

## Usage

```typescript
import { KitDefinition, VipTier } from '@kyzlo/shared/item-definitions';
import { GrantType, ItemGrant } from '@kyzlo/shared/entitlement-types';
import { ItemSchema, PurchaseSchema } from '@kyzlo/shared/api-contracts';
```

## Why Shared Contracts?

1. **Type Safety**: Both platform and server use the same types
2. **Validation**: Zod schemas validate data at boundaries
3. **Documentation**: Types serve as living documentation
4. **Consistency**: Single source of truth for item definitions
